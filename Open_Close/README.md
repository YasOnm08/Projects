# Open/Close

A SaaS web platform that lets businesses publish their opening hours and current open/closed status via an embeddable iFrame widget. Shop owners log in, manage their status in real time, and embed the widget on any website with a single line of HTML.

## Features

- **Live open/closed status** — update your status instantly; the iFrame reflects it in real time
- **Embeddable iFrame widget** — one snippet, any website; no coding required for the end customer
- **Custom opening hours** — configure schedules per weekday with override support
- **Multi-language UI** — interface available in multiple languages with automatic browser-language detection
- **Stripe integration** — subscription checkout for the iFrame product, fully managed via Stripe Checkout
- **JWT authentication** — stateless session management with secure cookie-based tokens
- **Admin panel** — manage users and configuration settings
- **HTTPS enforcement** — automatic HTTP → HTTPS redirect in production

## Architecture

```
Browser
  │
  ▼
Express (Node.js)
  ├── Handlebars templates  →  server-rendered HTML pages
  ├── REST API (/api/v1)    →  JSON endpoints for auth, config, iFrame data
  └── Static assets (CSS, JS, images)
        │
        ├── MongoDB  →  users, shop configs, purchase history
        └── Stripe   →  checkout sessions, payment verification
```

## Tech Stack

| Layer      | Technology                          |
|------------|-------------------------------------|
| Runtime    | Node.js                             |
| Framework  | Express.js                          |
| Templating | Handlebars (express-handlebars)     |
| Database   | MongoDB (Mongoose)                  |
| Auth       | JWT (jsonwebtoken), bcryptjs        |
| Payments   | Stripe Checkout                     |
| i18n       | Custom language middleware          |
| Security   | express-sslify, cookie-parser       |

## Getting Started

### Prerequisites

- Node.js 18+
- MongoDB running locally or a connection string
- A [Stripe](https://stripe.com) account with a product named `iFrame` created

### Setup

```bash
npm install
cp config.sample-env config.env
```

Edit `config.env` and fill in:

```
PORT=5500
ENVIROMENT=local
MONGODB_SERVER=mongodb://localhost:27017/openclose
JWT_KEY=<strong-random-secret>
STRIPE_KEY=<your-stripe-secret-key>
```

### Run

```bash
node app.js
```

Open [http://localhost:5500](http://localhost:5500).

## API Overview

| Method | Path                        | Auth   | Description                        |
|--------|-----------------------------|--------|------------------------------------|
| `POST` | `/api/v1/login`             | —      | Login, returns JWT cookie          |
| `POST` | `/api/v1/register`          | —      | Register a new business account    |
| `GET`  | `/api/v1/config`            | Bearer | Get shop configuration             |
| `POST` | `/api/v1/config`            | Bearer | Update shop configuration          |
| `GET`  | `/:lang/iframe/:userId`     | —      | Public iFrame HTML for a shop      |
| `POST` | `/api/v1/payment/checkout`  | Bearer | Create a Stripe checkout session   |

## Project Structure

```
open_close/
├── app.js                    # Express app entry point
├── controllers/
│   ├── homeController.js     # Landing page (JWT-aware)
│   ├── iframeController.js   # iFrame HTML generation
│   ├── loginController.js    # Auth logic
│   ├── settingsController.js # Shop config management
│   └── langRedirectController.js  # Language detection & redirect
├── models/
│   ├── userModel.js          # User schema (bcrypt password hashing)
│   ├── iFrameModel.js        # Shop config schema
│   └── shopHistoryModel.js   # Purchase history schema
├── routes/
│   ├── api/                  # JSON API routes
│   └── *.js                  # Page routes (per language)
├── views/                    # Handlebars HTML templates
├── utils/
│   ├── stripe.js             # Stripe checkout helper
│   └── language.js           # i18n strings
└── public/                   # Static assets
```
