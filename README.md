# Portfolio — Yasin

Eine Sammlung meiner Softwareprojekte, die verschiedene Bereiche der modernen Entwicklung abdecken: KI-Integration, Full-Stack-Webentwicklung, mobile Apps und Sicherheitskonzepte.

---

## Projekte

### 1. Interstellar AI — Desktop-KI-Assistent
**[→ Zum Projekt](./KI_IO_Market)**

Ein plattformübergreifender Desktop-KI-Assistent, der mehrere KI-Anbieter in einer einheitlichen Oberfläche vereint.

- Unterstützt **Ollama (lokal), Mistral AI, OpenAI, Anthropic Claude und Google Gemini** — wechselbar ohne Neustart
- **Spracheingabe** per Mikrofon (lokale Transkription via OpenAI Whisper)
- **Text-to-Speech** für gesprochene Antworten
- Wetter-Integration und persistente Chat-Historie
- Vollständig **offline-fähig** mit lokalen Modellen

**Stack:** Electron · Next.js 14 · React · TypeScript · Tailwind CSS · Python · Flask · Ollama

---

### 2. local\_AI — Private KI-Chat-App mit Ende-zu-Ende-Verschlüsselung
**[→ Zum Projekt](./KI_Privat)**

Eine Full-Stack-Webanwendung für private KI-Gespräche. Alle Nachrichten werden mit **AES-256-GCM** pro Nutzer verschlüsselt gespeichert — nicht einmal der Serverbetreiber kann den Chatverlauf lesen.

- **PBKDF2-HMAC-SHA256** mit 150 000 Iterationen für Passwort-Hashing
- Streaming-Antworten via **WebSocket** (Token für Token)
- Vollständig lokal betrieben — kein Datenaustausch mit externen Servern

**Stack:** Angular 21 · TypeScript · Python · FastAPI · MongoDB · Ollama · PyCryptodome

---

### 3. Open/Close — SaaS-Plattform für Öffnungsstatus
**[→ Zum Projekt](./Open_Close)**

Eine Webplattform, über die Geschäfte ihren Öffnungs- bzw. Schliessungsstatus verwalten und als einbettbares **iFrame-Widget** auf jeder Website publizieren können.

- Echtzeit-Status mit sofortiger Wirkung
- **Stripe Checkout** für die Aktivierung des iFrame-Produkts
- Mehrsprachige Oberfläche mit automatischer Browser-Spracherkennung
- JWT-Authentifizierung, HTTPS-Erzwingung und bcrypt-Passwort-Hashing

**Stack:** Node.js · Express.js · Handlebars · MongoDB · Mongoose · Stripe · JWT

---

### 4. Open/Close Mobile (IPA) — Flutter-App
**[→ Zum Projekt](./Probe_IPA)**

Die mobile Ergänzung zur Open/Close-Plattform, entwickelt als **IPA (Individuelle Praktische Arbeit)** — das individuelle Abschlussprojekt der Schweizer IT-Lehre.

- Öffnungs- und Schliessungsstatus direkt vom Smartphone verwalten
- Automatische Statusabfrage alle 30 Sekunden
- Oberfläche in **5 Sprachen** (DE, EN, FR, IT, ES)
- Sichere JWT-Speicherung via flutter_secure_storage
- Läuft auf Android, iOS und Web aus einer einzigen Codebase

**Stack:** Flutter · Dart · HTTP · flutter_secure_storage

---

## Technologien im Überblick

| Bereich         | Technologien                                                   |
|-----------------|----------------------------------------------------------------|
| Frontend        | React, Next.js, Angular, Tailwind CSS, Handlebars, Flutter     |
| Backend         | Node.js, Express, Python, FastAPI, Flask                       |
| Datenbanken     | MongoDB, Mongoose                                              |
| KI / ML         | Ollama, OpenAI, Mistral AI, Anthropic, Google Gemini, Whisper  |
| Sicherheit      | AES-256-GCM, PBKDF2, JWT, bcrypt, HTTPS                       |
| Mobile          | Flutter / Dart (Android, iOS, Web)                             |
| Payments        | Stripe Checkout                                                |
| Desktop         | Electron                                                       |
