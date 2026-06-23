import base64
import hashlib
import hmac
from Crypto.Cipher import AES
from Crypto.Random import get_random_bytes


def derive_user_key(username: str, master_secret: bytes) -> bytes:
    return hmac.new(master_secret, username.encode('utf-8'), hashlib.sha256).digest()


def generate_data_key() -> bytes:
    return get_random_bytes(32)


def wrap_key(key: bytes, master_secret: bytes) -> dict:
    nonce = get_random_bytes(12)
    cipher = AES.new(master_secret, AES.MODE_GCM, nonce=nonce)
    ciphertext, tag = cipher.encrypt_and_digest(key)
    return {
        'ciphertext': base64.b64encode(ciphertext).decode('utf-8'),
        'nonce': base64.b64encode(nonce).decode('utf-8'),
        'tag': base64.b64encode(tag).decode('utf-8'),
    }


def unwrap_key(payload: dict, master_secret: bytes) -> bytes:
    ciphertext = base64.b64decode(payload['ciphertext'])
    nonce = base64.b64decode(payload['nonce'])
    tag = base64.b64decode(payload['tag'])

    cipher = AES.new(master_secret, AES.MODE_GCM, nonce=nonce)
    return cipher.decrypt_and_verify(ciphertext, tag)


def encrypt_text(plaintext: str, key: bytes) -> dict:
    if isinstance(plaintext, str):
        plaintext = plaintext.encode('utf-8')

    nonce = get_random_bytes(12)
    cipher = AES.new(key, AES.MODE_GCM, nonce=nonce)
    ciphertext, tag = cipher.encrypt_and_digest(plaintext)

    return {
        'ciphertext': base64.b64encode(ciphertext).decode('utf-8'),
        'nonce': base64.b64encode(nonce).decode('utf-8'),
        'tag': base64.b64encode(tag).decode('utf-8'),
    }


def decrypt_text(payload: dict, key: bytes) -> str:
    ciphertext = base64.b64decode(payload['ciphertext'])
    nonce = base64.b64decode(payload['nonce'])
    tag = base64.b64decode(payload['tag'])

    cipher = AES.new(key, AES.MODE_GCM, nonce=nonce)
    plaintext = cipher.decrypt_and_verify(ciphertext, tag)
    return plaintext.decode('utf-8')
