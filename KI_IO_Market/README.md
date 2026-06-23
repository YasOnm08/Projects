# Interstellar AI

A cross-platform desktop AI assistant that brings together multiple AI providers — local and cloud-based — in a single, unified interface. Built with Electron, Next.js, and a Python backend, it runs natively on Windows, macOS, and Linux.

## Features

- **Multi-provider AI** — switch between local models (Ollama), Mistral AI, OpenAI, Anthropic Claude, and Google Gemini without leaving the app
- **Voice input** — speak your prompts; transcription is handled locally via OpenAI Whisper (faster-whisper)
- **Text-to-speech** — have responses read aloud via pyttsx3
- **Weather integration** — ask about current weather directly in the chat
- **Chat history** — conversations are persisted and browsable across sessions
- **Markdown rendering** — code blocks, tables, and formatting are rendered properly in responses
- **Privacy-first** — local models (Ollama) keep all data on-device; no data is sent anywhere unless you choose a cloud provider

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│  Electron Shell                                          │
│  ┌───────────────────────────────────────────────────┐  │
│  │  Next.js Frontend (React + TypeScript + Tailwind) │  │
│  │  Header · AI Chat · History · Models · Settings   │  │
│  └───────────────────────────────────────────────────┘  │
└──────────────────────────┬──────────────────────────────┘
                           │ HTTP (localhost)
                           ▼
┌─────────────────────────────────────────────────────────┐
│  Flask Backend (Python)                                  │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌───────────┐  │
│  │  ai.py   │ │ voice.py │ │  tts.py  │ │weather.py │  │
│  │ Provider │ │ Whisper  │ │ pyttsx3  │ │   API     │  │
│  │ Routing  │ │ (local)  │ │          │ │           │  │
│  └──────────┘ └──────────┘ └──────────┘ └───────────┘  │
└─────────────────────────────────────────────────────────┘
```

## Tech Stack

| Layer      | Technology                                              |
|------------|---------------------------------------------------------|
| Shell      | Electron                                                |
| Frontend   | Next.js 14, React 18, TypeScript, Tailwind CSS          |
| Backend    | Python, Flask, Flask-CORS                               |
| AI (local) | Ollama                                                  |
| AI (cloud) | Mistral AI, OpenAI, Anthropic Claude, Google Gemini     |
| Voice      | faster-whisper (Whisper `base` model, CPU/int8)         |
| TTS        | pyttsx3                                                 |
| Audio      | ffmpeg, pydub                                           |

## Getting Started

### Prerequisites

- [Node.js](https://nodejs.org) 18+
- [Python](https://www.python.org/downloads/) 3.10+
- [Ollama](https://ollama.com/download) (for local models)
- [ffmpeg](https://ffmpeg.org/download.html) (for voice input)

### Installation

```bash
# Install Node dependencies
npm install

# Install Python dependencies
cd py
pip install -r requirements.txt
```

On Linux, a convenience script sets up a virtual environment automatically:

```bash
sh py/install.sh
```

### Running the app

Open **two** terminal windows:

**Terminal 1 — Python backend:**
```bash
cd py
python3 api.py
```

**Terminal 2 — Electron + Next.js:**
```bash
npm run build
npm start
npx electron .
```

## AI Providers

| Provider        | Requires               | Notes                             |
|-----------------|------------------------|-----------------------------------|
| Ollama (local)  | Ollama running locally | No API key needed, fully private  |
| Mistral AI      | Mistral API key        | Cloud                             |
| OpenAI          | OpenAI API key         | Cloud                             |
| Anthropic       | Anthropic API key      | Cloud                             |
| Google Gemini   | Gemini API key         | Cloud                             |

API keys are entered in the settings panel and are stored locally.

## Project Structure

```
interstellar_ai/
├── app/
│   ├── components/        # React components (AI, Chat, History, Models, Settings…)
│   ├── hooks/             # Custom React hooks
│   ├── page.tsx           # App entry point
│   └── layout.tsx
├── py/
│   ├── api.py             # Flask API — routes and session management
│   ├── ai.py              # AI provider abstraction (Ollama, OpenAI, Mistral…)
│   ├── voice.py           # Whisper-based voice recognition
│   ├── tts.py             # Text-to-speech output
│   ├── weather.py         # Weather data integration
│   └── db.py              # Local chat history persistence
├── main.js                # Electron main process
├── next.config.mjs
└── package.json
```
