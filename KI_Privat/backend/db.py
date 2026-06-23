from datetime import datetime
from dotenv import load_dotenv
from pymongo import MongoClient
from bson.objectid import ObjectId
import os

from crypt import decrypt_text

load_dotenv()

uri = os.getenv("db_url", "mongodb://localhost:27017")
client = MongoClient(uri)

database = client.get_database("local_ai")
users = database.get_collection("users")
chats = database.get_collection("chats")


def _to_object_id(value):
    if isinstance(value, ObjectId):
        return value
    return ObjectId(value)


def serialize_message(message: dict, data_key: bytes):
    text = message.get("text")
    if isinstance(text, dict) and message.get("encrypted"):
        try:
            text = decrypt_text(text, data_key)
        except Exception:
            text = "[decryption error]"

    return {
        "role": message.get("role"),
        "text": text,
        "timestamp": message.get("timestamp"),
    }


def serialize_chat(chat: dict, data_key: bytes):
    if not chat:
        return None

    return {
        "chat_id": str(chat.get("_id")),
        "created_at": chat.get("created_at"),
        "user_id": str(chat.get("user_id")),
        "messages": [serialize_message(m, data_key) for m in chat.get("messages", [])],
    }


def create_user(username: str, password_hash: str, password_salt: str, encrypted_data_key: dict) -> dict:
    result = users.insert_one(
        {
            "username": username,
            "password_hash": password_hash,
            "password_salt": password_salt,
            "encrypted_data_key": encrypted_data_key,
            "created_at": datetime.utcnow(),
        }
    )
    return users.find_one({"_id": result.inserted_id})


def get_user(user_id: str):
    return users.find_one({"_id": _to_object_id(user_id)})


def get_user_by_username(username: str):
    return users.find_one({"username": username})


def create_chat(user_id: str, message_payload: dict | None = None) -> str:
    chat = {
        "user_id": _to_object_id(user_id),
        "messages": [message_payload] if message_payload else [],
        "created_at": datetime.utcnow(),
    }
    result = chats.insert_one(chat)
    return str(result.inserted_id)


def get_chat(chat_id: str, user_id: str, data_key: bytes):
    chat = chats.find_one({"_id": _to_object_id(
        chat_id), "user_id": _to_object_id(user_id)})
    return serialize_chat(chat, data_key)


def update_chat(chat_id: str, user_id: str, message_payload: dict) -> bool:
    result = chats.update_one(
        {"_id": _to_object_id(chat_id), "user_id": _to_object_id(user_id)},
        {"$push": {"messages": message_payload}},
    )
    return result.modified_count == 1


def delete_chat(chat_id: str, user_id: str) -> bool:
    result = chats.delete_one({"_id": _to_object_id(
        chat_id), "user_id": _to_object_id(user_id)})
    return result.deleted_count == 1


def list_chats(user_id: str, data_key: bytes, limit: int = 50):
    cursor = chats.find({"user_id": _to_object_id(user_id)}
                        ).sort("created_at", -1).limit(limit)
    return [serialize_chat(chat, data_key) for chat in cursor]
