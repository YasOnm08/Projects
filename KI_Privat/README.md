# local_AI — Private AI Chat with End-to-End Encryption

A full-stack chat application that lets users have private conversations with a locally running LLM. All messages are encrypted at rest using AES-GCM with per-user keys, so not even the server operator can read chat history.

## Features

- **Private by design** — messages are encrypted with a unique AES-256-GCM key per user before being stored in the database
- **User authentication** — registration and login with PBKDF2-hashed passwords and custom-signed JWTs (no third-party auth library)
- **Streaming responses** — the AI reply appears token by token via WebSocket
- **Chat history** — multiple conversations per user, persisted in MongoDB
- **Markdown rendering** — assistant responses support code blocks, bold, lists, etc.
- **Local LLM** — no data leaves the machine; powered by [Ollama](https://ollama.com)

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│  Browser (Angular 21)                                        │
│  ┌──────────────┐   ┌──────────────┐   ┌─────────────────┐  │
│  │ LoginComponent│   │SidebarComponent│  │  ChatComponent  │  │
│  └──────────────┘   └──────────────┘   └────────┬────────┘  │
│         │                  │                     │ WebSocket  │
└─────────┼──────────────────┼─────────────────────┼──────────┘
          │ REST (HTTP/JSON)  │                     │
          ▼                  ▼                     ▼
┌─────────────────────────────────────────────────────────────┐
│  FastAPI Backend                                             │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌────────────┐  │
│  │  auth.py │  │  crypt.py│  │   db.py  │  │  chat.py   │  │
│  │ JWT/PBKDF│  │ AES-GCM  │  │ MongoDB  │  │   Ollama   │  │
│  └──────────┘  └──────────┘  └──────────┘  └────────────┘  │
└─────────────────────────────────────────────────────────────┘
          │                                        │
          ▼                                        ▼
     MongoDB                                  Ollama (phi4-mini)
  (encrypted at rest)                       (runs locally)
```

## Tech Stack

| Layer     | Technology                         |
|-----------|------------------------------------|
| Frontend  | Angular 21, TypeScript, RxJS       |
| Backend   | Python, FastAPI, Uvicorn           |
| Database  | MongoDB (via PyMongo)              |
| AI        | Ollama (`phi4-mini` by default)    |
| Crypto    | AES-256-GCM (PyCryptodome)         |
| Auth      | PBKDF2-HMAC-SHA256, custom JWT     |

## Security Design

| Concern              | Approach                                                                                        |
|----------------------|-------------------------------------------------------------------------------------------------|
| Password storage     | PBKDF2-HMAC-SHA256 with 150 000 iterations and a random 128-bit salt per user                  |
| Session tokens       | Custom HS256 JWTs signed with a server-side secret; no third-party library                     |
| Message encryption   | Each user gets a random 256-bit data key. Messages are encrypted with AES-256-GCM (random nonce per message). The data key itself is wrapped (encrypted) with a master key derived from `ENCRYPTION_KEY`. |
| Transport            | CORS is locked to configured origins; WebSocket auth via query-param token                     |

## Getting Started

### Prerequisites

- Python 3.12+
- Node.js 20+ and npm
- [MongoDB](https://www.mongodb.com/try/download/community) running locally
- [Ollama](https://ollama.com) with `phi4-mini` pulled: `ollama pull phi4-mini`

### Backend

```bash
cd backend
python -m venv .venv
# Windows:
.venv\Scripts\activate
# macOS/Linux:
source .venv/bin/activate

pip install -r ../requirements.txt

# copy and fill in the environment variables
cp ../.env.example .env

python main.py
```

The API is now available at `http://localhost:8000`. Interactive docs: `http://localhost:8000/docs`.

### Frontend

```bash
cd frontend/local_ai_client
npm install
npm start
```

Open `http://localhost:4200` in your browser.

## API Overview

| Method    | Path              | Auth     | Description                             |
|-----------|-------------------|----------|-----------------------------------------|
| `POST`    | `/register`       | —        | Create a new account                    |
| `POST`    | `/login`          | —        | Returns a JWT                           |
| `POST`    | `/newchat`        | Bearer   | Create a new chat session               |
| `GET`     | `/histories`      | Bearer   | List all chats for the current user     |
| `GET`     | `/chat/{id}`      | Bearer   | Load a single chat with decrypted messages |
| `DELETE`  | `/chat/{id}`      | Bearer   | Delete a chat                           |
| `WS`      | `/chat/{id}`      | ?token=  | Stream AI responses via WebSocket       |

## Project Structure

```
local_AI/
├── backend/
│   ├── main.py      # FastAPI routes and WebSocket handler
│   ├── auth.py      # Password hashing, JWT creation & verification
│   ├── crypt.py     # AES-GCM key wrapping and message encryption
│   ├── db.py        # MongoDB CRUD helpers (serialize + decrypt on read)
│   └── chat.py      # Ollama streaming client
├── frontend/
│   └── local_ai_client/
│       └── src/app/
│           ├── components/
│           │   ├── chat/       # WebSocket chat view with streaming display
│           │   ├── sidebar/    # Chat history list with create/delete
│           │   ├── login/      # Login form
│           │   └── register/   # Registration form
│           ├── services/
│           │   ├── auth.service.ts   # Token storage, login/register/logout
│           │   └── chat.service.ts   # REST calls for chat management
│           ├── pipes/
│           │   └── markdown.pipe.ts  # Renders markdown in templates
│           └── auth.guard.ts         # Redirects unauthenticated users
├── requirements.txt
├── .env.example
└── .gitignore
```

## Configuration

Copy `.env.example` to `backend/.env` and set strong random values for `ENCRYPTION_KEY` and `JWT_SECRET` before deploying.

```
ENCRYPTION_KEY=<32+ random characters>
JWT_SECRET=<32+ random characters>
db_url=mongodb://localhost:27017
```
