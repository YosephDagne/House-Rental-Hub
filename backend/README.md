# RentHub Ethiopia - Backend API

Production-ready REST API backend for **RentHub Ethiopia** built with **Node.js, Express, and TypeScript**.

## Architecture

```text
backend/
├── src/
│   ├── config/
│   │   ├── database.ts        # Seed accounts & persistence
│   │   └── env.ts             # Environment variable loader
│   ├── controllers/
│   │   └── auth.controller.ts # Handlers for login, register, profile, passwords
│   ├── middleware/
│   │   ├── auth.middleware.ts # JWT Bearer verification & role guards
│   │   ├── error.middleware.ts# Global error handling
│   │   └── validate.middleware.ts # Phone & input validators
│   ├── models/
│   │   └── user.model.ts      # User interfaces & role types
│   ├── routes/
│   │   ├── auth.routes.ts     # /api/auth/* endpoint definitions
│   │   └── index.ts           # Central router
│   ├── services/
│   │   └── auth.service.ts    # Authentication business logic & password hashing
│   ├── utils/
│   │   ├── jwt.ts             # JWT signing and verification
│   │   └── password.ts        # Bcryptjs hashing & comparison
│   ├── app.ts                 # Express application setup
│   └── server.ts              # Server bootstrapper
├── .env                       # Environment configuration
├── package.json
└── tsconfig.json
```

## Quick Start

### 1. Install Dependencies
```bash
cd backend
npm install
```

### 2. Run in Development Mode
```bash
npm run dev
```

### 3. Build & Run in Production
```bash
npm run build
npm start
```

The server runs at `http://localhost:5000` (and `http://10.0.2.2:5000` for Android emulators).

---

## Seed Accounts (Pre-configured for testing)

| Role | Email | Password | Description |
|---|---|---|---|
| **Tenant** | `tenant@renthub.et` | `password123` | Searches & rents homes |
| **Landlord** | `landlord@renthub.et` | `password123` | Lists & manages properties |
| **Admin** | `admin@renthub.et` | `admin1234` | Platform manager |

---

## API Endpoints

### Public Endpoints
* `POST /api/auth/register` — Register a new Tenant or Landlord
* `POST /api/auth/login` — Log in and obtain JWT Bearer token
* `POST /api/auth/forgot-password` — Request password reset
* `GET  /api/health` — Service health check

### Protected Endpoints (Requires `Authorization: Bearer <token>`)
* `GET  /api/auth/me` — Get authenticated user profile
* `PUT  /api/auth/profile` — Update name & phone number
* `PUT  /api/auth/change-password` — Change password
* `POST /api/auth/logout` — Invalidate user session
