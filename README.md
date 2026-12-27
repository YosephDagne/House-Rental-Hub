# RentHub Ethiopia

A smart house rental platform connecting tenants and landlords across Ethiopia.

## Project Structure

```
renthub-ethiopia/
├── mobile/          # Flutter mobile app (Android & iOS)
│   ├── lib/
│   │   ├── core/          # Shared services, theme, storage, utils
│   │   └── features/
│   │       └── auth/      # Module 1: Auth & User Management
│   ├── test/
│   └── pubspec.yaml
│
└── backend/         # Node.js + TypeScript REST API
    ├── src/
    │   ├── config/        # DB & environment setup
    │   ├── controllers/   # Request handlers
    │   ├── middleware/    # Auth, validation, error handling
    │   ├── models/        # TypeScript interfaces
    │   ├── routes/        # Express route definitions
    │   ├── services/      # Business logic
    │   └── utils/         # JWT & password helpers
    ├── .env
    └── package.json
```

## Getting Started

### 1. Backend (Node.js + TypeScript)

```bash
cd backend
npm install
npm run dev          # Development (hot-reload)
# OR
npm run build && npm start   # Production
```

- Server: `http://localhost:5000`
- Database: MongoDB (`mongodb://localhost:27017/renthub_ethiopia`)

### 2. Mobile App (Flutter)

```bash
cd mobile
flutter pub get
flutter run
```

## Seed Accounts

| Role | Email | Password |
|------|-------|----------|
| Tenant | `tenant@renthub.et` | `password123` |
| Landlord | `landlord@renthub.et` | `password123` |
| Admin | `admin@renthub.et` | `admin1234` |

## Module 1: Auth & User Management

### API Endpoints

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | `/api/auth/register` | Public | Register Tenant or Landlord |
| POST | `/api/auth/login` | Public | Login and receive JWT token |
| POST | `/api/auth/forgot-password` | Public | Request password reset |
| POST | `/api/auth/logout` | Bearer | Invalidate session |
| GET | `/api/auth/me` | Bearer | Fetch current user profile |
| PUT | `/api/auth/profile` | Bearer | Update name and phone |
| PUT | `/api/auth/change-password` | Bearer | Change account password |
| GET | `/api/health` | Public | API health check |

### Flutter Screens

- **Splash** — Brand intro + session restore
- **Login** — Email, password, remember me, demo quick-fill
- **Register** — Full name, email, Ethiopian phone, role selection (Tenant/Landlord), T&C
- **Forgot Password** — Email input + success state
- **Profile** — User info, role badge, theme toggle, logout
- **Edit Profile** — Update name and phone
- **Change Password** — Current + new password
- **Dashboard** — Role-specific landing (Tenant / Landlord / Admin)
