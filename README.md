# RentHub Ethiopia

**A smart house rental platform connecting tenants and landlords across Ethiopia.**

RentHub Ethiopia simplifies the house rental process by providing a digital platform where tenants can discover rental opportunities and landlords can manage their properties.

---

## Project Overview

RentHub Ethiopia consists of two main applications:

- **Mobile Application:** Flutter-based application for tenants, landlords, and administrators.
- **Backend API:** Node.js and TypeScript REST API responsible for authentication, user management, and application services.

## Technology Stack

| Component | Technologies |
|---|---|
| Mobile | Flutter, Dart |
| Backend | Node.js, Express.js, TypeScript |
| Database | MongoDB, Mongoose |
| Authentication | JWT |
| API Communication | REST API |

## Project Structure

```text
renthub-ethiopia/
├── mobile/
│   ├── lib/
│   │   ├── core/
│   │   │   ├── services/
│   │   │   ├── theme/
│   │   │   ├── storage/
│   │   │   └── utils/
│   │   ├── features/
│   │   │   └── auth/
│   │   └── main.dart
│   ├── test/
│   └── pubspec.yaml
│
├── backend/
│   ├── src/
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── middleware/
│   │   ├── models/
│   │   ├── routes/
│   │   ├── services/
│   │   ├── utils/
│   │   └── server.ts
│   ├── .env.example
│   └── package.json
│
├── .gitignore
└── README.md
```

## Getting Started

### Prerequisites

Install the following tools before starting:

- [Node.js](https://nodejs.org/)
- [MongoDB](https://www.mongodb.com/)
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Git](https://git-scm.com/)

### 1. Clone the Repository

```bash
git clone <YOUR_REPOSITORY_URL>
cd renthub-ethiopia
```

### 2. Backend Setup

Navigate to the backend directory:

```bash
cd backend
npm install
```

Configure your environment variables using `.env.example`.

Create a `.env` file and configure your MongoDB connection and authentication secrets.

Example:

```env
PORT=5000
MONGODB_URI=mongodb://localhost:27017/renthub_ethiopia
JWT_SECRET=your_secure_secret
```

Start the development server:

```bash
npm run dev
```

For production:

```bash
npm run build
npm start
```

**Backend URL:** `http://localhost:5000`

**Database:** MongoDB

### 3. Mobile Application Setup

Open another terminal:

```bash
cd mobile
flutter pub get
flutter run
```

Make sure the mobile application's API base URL points to your running backend.

For Android Emulator, use `http://10.0.2.2:5000` instead of `localhost`.

For a physical device, use your computer's local network IP address during development.

---

## Module 1: Authentication & User Management

The authentication module provides secure account management for tenants, landlords, and administrators.

### Features

- User registration and login.
- JWT-based authentication.
- Password reset.
- Session management and logout.
- User profile management.
- Password changes.
- Role-based dashboards.
- Tenant and landlord account types.

### API Documentation

Base URL: `http://localhost:5000`

| Method | Endpoint | Access | Description |
|---|---|---|---|
| POST | `/api/auth/register` | Public | Register a new user |
| POST | `/api/auth/login` | Public | Authenticate user |
| POST | `/api/auth/forgot-password` | Public | Request password reset |
| POST | `/api/auth/logout` | Authenticated | End user session |
| GET | `/api/auth/me` | Authenticated | Get current user |
| PUT | `/api/auth/profile` | Authenticated | Update user profile |
| PUT | `/api/auth/change-password` | Authenticated | Change password |
| GET | `/api/health` | Public | Check API health |

### Mobile Application Screens

| Screen | Description |
|---|---|
| Splash | Application introduction and session restoration |
| Login | Email and password authentication |
| Register | Account creation with role selection |
| Forgot Password | Password recovery |
| Profile | User information and account settings |
| Edit Profile | Update personal information |
| Change Password | Update account password |
| Dashboard | Role-specific user dashboard |

---

## User Roles

- **Tenant:** Accesses the platform to find rental properties.
- **Landlord:** Manages rental properties and tenant inquiries.
- **Admin:** Manages and oversees platform operations.

## Testing

### Backend

```bash
cd backend
npm test
```

### Mobile

```bash
cd mobile
flutter analyze
flutter test
```

## Security

- Password hashing.
- JWT authentication.
- Role-based access control.
- Environment-based configuration.
- Input validation.
- Protected API endpoints.

Never commit `.env` files, private keys, database credentials, or other sensitive configuration to GitHub.

## Contributing

Contributions are welcome.

1. Fork the repository.
2. Create a feature branch.
3. Commit your changes.
4. Push your branch.
5. Open a pull request.

## License

This project is currently maintained as a project repository. Add an appropriate open-source license before permitting reuse and redistribution.

---

**RentHub Ethiopia**  
*Making house rental easier across Ethiopia.*