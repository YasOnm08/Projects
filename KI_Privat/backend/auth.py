import base64
import hashlib
import hmac
import json
import os
import time
from typing import Any, Dict

from db import get_user
from crypt import unwrap_key

JWT_SECRET = hashlib.sha256(os.getenv(
    "JWT_SECRET", "replace-this-secret-in-prod").encode("utf-8")).digest()
JWT_EXP_SECONDS = int(os.getenv("JWT_EXPIRE_SECONDS", "3600"))
ENCRYPTION_KEY = os.getenv(
    "ENCRYPTION_KEY", "replace-this-secret-in-prod").encode("utf-8")


def _b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("utf-8")


def _b64url_decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode(data + padding)


def hash_password(password: str, salt: bytes | None = None) -> tuple[str, str]:
    if salt is None:
        salt = os.urandom(16)
    digest = hashlib.pbkdf2_hmac(
        "sha256", password.encode("utf-8"), salt, 150_000, dklen=32)
    return base64.b64encode(digest).decode("utf-8"), base64.b64encode(salt).decode("utf-8")


def verify_password(password: str, salt_b64: str, password_hash: str) -> bool:
    salt = base64.b64decode(salt_b64.encode("utf-8"))
    digest = hashlib.pbkdf2_hmac(
        "sha256", password.encode("utf-8"), salt, 150_000, dklen=32)
    return hmac.compare_digest(base64.b64encode(digest).decode("utf-8"), password_hash)


def create_access_token(username: str, user_id: str, expires_in: int = JWT_EXP_SECONDS) -> str:
    header = {"alg": "HS256", "typ": "JWT"}
    payload = {
        "sub": user_id,
        "username": username,
        "exp": int(time.time()) + expires_in,
    }
    header_segment = _b64url(json.dumps(
        header, separators=(",", ":")).encode("utf-8"))
    payload_segment = _b64url(json.dumps(
        payload, separators=(",", ":")).encode("utf-8"))
    signing_input = f"{header_segment}.{payload_segment}".encode("utf-8")
    signature = hmac.new(JWT_SECRET, signing_input, hashlib.sha256).digest()
    return f"{header_segment}.{payload_segment}.{_b64url(signature)}"


def decode_access_token(token: str) -> Dict[str, Any]:
    try:
        header_b64, payload_b64, signature_b64 = token.split(".")
    except ValueError:
        raise ValueError("Invalid token format")

    signing_input = f"{header_b64}.{payload_b64}".encode("utf-8")
    expected_sig = hmac.new(JWT_SECRET, signing_input, hashlib.sha256).digest()
    if not hmac.compare_digest(_b64url(expected_sig), signature_b64):
        raise ValueError("Invalid token signature")

    payload = json.loads(_b64url_decode(payload_b64).decode("utf-8"))
    if payload.get("exp", 0) < int(time.time()):
        raise ValueError("Token expired")

    return payload


def get_user_from_token(token: str) -> Dict[str, Any]:
    payload = decode_access_token(token)
    user = get_user(payload["sub"])
    if not user:
        raise ValueError("User not found")

    user["data_key"] = unwrap_key(user["encrypted_data_key"], ENCRYPTION_KEY)
    user["username"] = payload.get("username")
    return user
