# BETORA Production Deployment Guide

This guide covers deploying the **BETORA** Node.js/Express/MongoDB backend and Flutter mobile application cleanly and securely in production.

---

## 1. Backend Environment Variables (`backend/.env`)

Create a production `.env` (or configure secrets in Render, Railway, Fly.io, AWS ECS, or Kubernetes) matching [backend/.env.example](file:///c:/Users/hp/Desktop/renthub_ethiopia/backend/.env.example):

```env
PORT=5000
NODE_ENV=production
MONGODB_URI=mongodb+srv://<user>:<password>@<cluster>.mongodb.net/betora?retryWrites=true&w=majority

JWT_SECRET=<min-32-byte-random-hex>
JWT_ACCESS_EXPIRES_IN=15m
JWT_REFRESH_SECRET=<min-32-byte-different-random-hex>
JWT_REFRESH_EXPIRES_IN=30d

CORS_ORIGIN=https://betora.et,https://www.betora.et

CLOUDINARY_CLOUD_NAME=<your-cloud-name>
CLOUDINARY_API_KEY=<your-api-key>
CLOUDINARY_API_SECRET=<your-api-secret>

SMS_PROVIDER=afromessage
AFROMESSAGE_API_TOKEN=<your-afromessage-token>
AFROMESSAGE_SENDER=BETORA
AFROMESSAGE_IDENTIFIER_ID=<your-identifier-id>
```

> The server refuses to start in `NODE_ENV=production` if `JWT_SECRET` is weak (`< 32` characters or default placeholder) or `MONGODB_URI` points to `localhost`.

---

## 2. Backend Build, Verification & Container Startup

Run the TypeScript compiler and E2E security suite against your test database:

```bash
cd backend
npm ci
npm run build
npm test
npm start
```

Or build and run with Docker ([backend/Dockerfile](file:///c:/Users/hp/Desktop/renthub_ethiopia/backend/Dockerfile)):

```bash
cd backend
docker build -t betora-api:latest .
docker run -d -p 5000:5000 --env-file .env --name betora-api betora-api:latest
```

Health check endpoint: `GET /api/health` -> `200 { "status": "online", "app": "BETORA API" }`.

---

## 3. Domain, HTTPS & Reverse Proxy (Nginx Example)

Terminate TLS/HTTPS via Cloudflare, AWS ALB, Render/Railway managed TLS, or Nginx + Let's Encrypt:

```nginx
server {
    listen 443 ssl http2;
    server_name api.betora.et;

    ssl_certificate /etc/letsencrypt/live/api.betora.et/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.betora.et/privkey.pem;

    client_max_body_size 105M;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Express is configured with `app.set('trust proxy', 1)` so rate limiting works accurately behind the proxy.

---

## 4. Database Backup & Recovery Strategy

- **MongoDB Atlas (Recommended):** Enable Continuous Cloud Backup / Daily Automated Snapshots with Point-in-Time Restore enabled.
- **Self-Hosted `mongodump` Cron:** Schedule encrypted daily snapshots to off-site object storage (S3/R2):

```bash
mongodump --uri="$MONGODB_URI" --archive=/backups/betora_$(date +%F).gz --gzip
# Restore from archive:
mongorestore --uri="$MONGODB_URI" --archive=/backups/betora_YYYY-MM-DD.gz --gzip --drop
```

---

## 5. Production Flutter Build (Android & iOS)

1. Generate an upload keystore (`keytool -genkey -v -keystore ~/betora-release.jks ...`) and wire `android/key.properties` in [mobile/android/app/build.gradle.kts](file:///c:/Users/hp/Desktop/renthub_ethiopia/mobile/android/app/build.gradle.kts).
2. Release builds set `usesCleartextTraffic="false"` (HTTPS enforced), `isMinifyEnabled = true`, and package ID `et.betora.app`.
3. Pass your production API origin via `--dart-define`:

```bash
cd mobile
flutter pub get
flutter analyze --no-pub
flutter test --no-pub
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.betora.et
# iOS:
flutter build ipa --release --dart-define=API_BASE_URL=https://api.betora.et
```
