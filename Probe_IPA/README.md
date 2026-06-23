# Open/Close — Mobile App (IPA)

The mobile companion to the [Open/Close](../Open_Close) platform. Built with Flutter, it allows shop owners to manage their open/closed status directly from their smartphone — no browser required.

This app was developed as an **IPA (Individuelle Praktische Arbeit)**, the individual practical exam project of a Swiss IT apprenticeship.

## Features

- **Live status view** — see whether your shop is currently open or closed, updated every 30 seconds
- **Open / Close controls** — toggle your shop status with one tap; optionally set a closing time and reason
- **Emergency close** — immediately mark the shop as closed with a reason, visible to customers via the iFrame widget
- **Multi-language** — UI available in German, English, French, Italian, and Spanish
- **Secure login** — JWT-based authentication with encrypted token storage (flutter_secure_storage)
- **Cross-platform** — runs on Android, iOS, and the web from a single codebase

## Architecture

```
Flutter App
  ├── LoginScreen    →  authenticates via REST, stores JWT securely
  └── HomeScreen     →  polls shop status every 30s, sends open/close commands
        │
        ▼
  DataService (HTTP)  →  Open/Close Backend API
  AuthService         →  JWT storage & user ID extraction
```

## Tech Stack

| Layer        | Technology                        |
|--------------|-----------------------------------|
| Framework    | Flutter / Dart                    |
| HTTP         | `http` package                    |
| Auth storage | `flutter_secure_storage`          |
| HTML parsing | `html` package                    |
| Backend      | Open/Close (Node.js/Express)      |

## Getting Started

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) (Dart SDK ^3.9)
- A running instance of the [Open/Close backend](../Open_Close)

### Run

```bash
cd oc_app
flutter pub get
flutter run
```

To run on a specific platform:

```bash
flutter run -d android
flutter run -d chrome
```

## How It Works

1. The user logs in with their Open/Close account credentials.
2. The app fetches the current shop status by parsing the shop's public iFrame HTML.
3. Status is polled automatically every 30 seconds in the background.
4. The user can tap **OPEN** or **CLOSE** to send a status update to the backend, optionally providing a closing time and reason in any of the five supported languages.

## Project Structure

```
oc_app/
├── lib/
│   ├── main.dart              # App entry point
│   ├── screens/
│   │   ├── login_screen.dart  # Login form
│   │   └── home_screen.dart   # Status view + open/close controls
│   ├── services/
│   │   ├── api_client.dart    # Base HTTP client
│   │   ├── auth_service.dart  # JWT storage and user ID extraction
│   │   └── data_service.dart  # Shop status fetch and HTML parsing
│   └── models/
│       └── shop_status.dart   # Data model for open/closed state
├── pubspec.yaml
└── test/
```

## Documentation

Full project documentation (IPA report, wireframes, UCD) is available in the [`IPA_docs/`](IPA_docs/) and [`Wireframes/`](Wireframes/) directories.
