import hashlib
import os
from datetime import datetime

from fastapi import Depends, FastAPI, HTTPException, WebSocket, WebSocketDisconnect, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import BaseModel
import uvicorn
from chat import stream_chat
from crypt import encrypt_text, generate_data_key, wrap_key, unwrap_key
from db import (
    create_chat as db_create_chat,
    create_user,
    delete_chat as db_delete_chat,
    get_chat as db_get_chat,
    get_user,
    get_user_by_username,
    list_chats as db_list_chats,
    update_chat as db_update_chat,
)
from auth import (
    create_access_token,
    decode_access_token,
    hash_password,
    verify_password,
)

app = FastAPI()

origins_env = os.getenv(
    "CORS_ORIGINS", "http://localhost:4200,http://127.0.0.1:4200")
allow_origins = [origin.strip()
                 for origin in origins_env.split(",") if origin.strip()]

app.add_middleware(
    CORSMiddleware,
    allow_origins=allow_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

security = HTTPBearer()
MASTER_SECRET = hashlib.sha256(os.getenv(
    "ENCRYPTION_KEY", "replace-this-secret-in-prod").encode("utf-8")).digest()


def get_current_user(credentials: HTTPAuthorizationCredentials = Depends(security)):
    if credentials.scheme.lower() != "bearer":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED,
                            detail="Invalid authentication scheme")

    try:
        payload = decode_access_token(credentials.credentials)
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail=str(exc))

    user = get_user(payload["sub"])
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")

    try:
        user["data_key"] = unwrap_key(user["encrypted_data_key"], MASTER_SECRET) if isinstance(
            user["encrypted_data_key"], dict) else b""
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail="Unable to decrypt user key")

    user["user_id"] = str(user["_id"])
    return user


def get_user_by_token(token: str):
    try:
        payload = decode_access_token(token)
    except ValueError as exc:
        raise ValueError(str(exc))

    user = get_user(payload["sub"])
    if not user:
        raise ValueError("User not found")

    try:
        user["data_key"] = unwrap_key(user["encrypted_data_key"], MASTER_SECRET) if isinstance(
            user["encrypted_data_key"], dict) else b""
    except Exception:
        raise ValueError("Unable to decrypt user key")

    user["user_id"] = str(user["_id"])
    return user


class Credentials(BaseModel):
    username: str
    password: str


@app.post("/register")
def register_user(credentials: Credentials):
    if get_user_by_username(credentials.username):
        raise HTTPException(status_code=status.HTTP_409_CONFLICT,
                            detail="Username already exists")

    password_hash, password_salt = hash_password(credentials.password)
    data_key = generate_data_key()
    encrypted_data_key = wrap_key(data_key, MASTER_SECRET)
    user = create_user(credentials.username, password_hash,
                       password_salt, encrypted_data_key)
    access_token = create_access_token(credentials.username, str(user["_id"]))
    return {
        "access_token": access_token,
        "user_id": str(user["_id"]),
        "username": credentials.username,
    }


@app.post("/login")
def login_user(credentials: Credentials):
    user = get_user_by_username(credentials.username)
    if not user or not verify_password(credentials.password, user["password_salt"], user["password_hash"]):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED,
                            detail="Incorrect username or password")

    access_token = create_access_token(credentials.username, str(user["_id"]))
    return {
        "access_token": access_token,
        "user_id": str(user["_id"]),
        "username": credentials.username,
    }


@app.post("/newchat")
def create_chat_endpoint(body: dict, current_user=Depends(get_current_user)):
    initial_text = body.get("message", "")
    message_payload = None
    if initial_text:
        message_payload = {
            "role": "user",
            "encrypted": True,
            "text": encrypt_text(initial_text, current_user["data_key"]),
            "timestamp": datetime.utcnow(),
        }

    chat_id = db_create_chat(current_user["user_id"], message_payload)
    return {"chat_id": chat_id}


@app.get("/histories")
def get_chat_history(current_user=Depends(get_current_user)):
    chats = db_list_chats(current_user["user_id"], current_user["data_key"])
    return {"chats": chats}


@app.get("/chat/{chat_id}")
def get_single_chat(chat_id: str, current_user=Depends(get_current_user)):
    chat = db_get_chat(
        chat_id, current_user["user_id"], current_user["data_key"])
    if not chat:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Chat not found")
    return chat


@app.delete("/chat/{chat_id}")
def delete_chat_endpoint(chat_id: str, current_user=Depends(get_current_user)):
    success = db_delete_chat(chat_id, current_user["user_id"])
    if success:
        return {"message": "chat has been deleted"}
    raise HTTPException(status_code=status.HTTP_404_NOT_FOUND,
                        detail="Chat not found")


@app.websocket("/chat/{chat_id}")
async def websocket_response(websocket: WebSocket, chat_id: str):
    token = websocket.query_params.get("token")
    try:
        user = get_user_by_token(token or "")
    except ValueError:
        await websocket.close(code=1008)
        return

    await websocket.accept()
    try:
        while True:
            data = await websocket.receive_json()
            prompt = data.get("message")
            if not prompt:
                await websocket.send_json({"type": "error", "message": "prompt missing"})
                continue

            chat_data = db_get_chat(chat_id, user["user_id"], user["data_key"])
            history = chat_data.get("messages", []) if chat_data else []

            user_payload = {
                "role": "user",
                "encrypted": True,
                "text": encrypt_text(prompt, user["data_key"]),
                "timestamp": datetime.utcnow(),
            }
            db_update_chat(chat_id, user["user_id"], user_payload)

            await websocket.send_json({"type": "started", "prompt": prompt})

            response_text = ""
            async for chunk in stream_chat(prompt, history=history):
                text = chunk["message"]["content"]
                if text:
                    response_text += text
                    await websocket.send_json({"type": "chunk", "text": text})

            if response_text:
                assistant_payload = {
                    "role": "assistant",
                    "encrypted": True,
                    "text": encrypt_text(response_text, user["data_key"]),
                    "timestamp": datetime.utcnow(),
                }
                db_update_chat(chat_id, user["user_id"], assistant_payload)

            await websocket.send_json({"type": "complete"})
    except WebSocketDisconnect:
        pass
    except Exception:
        await websocket.close(code=1011)


if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
