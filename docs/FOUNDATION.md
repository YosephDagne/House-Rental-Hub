# BETORA Foundation

## Repository and Branching

BETORA remains a monorepo so mobile, API, and admin changes can be reviewed and released together:

```text
mobile/       Flutter Android/iOS client
backend/      Express + TypeScript API and MongoDB models
admin/        Next.js + TypeScript admin console
docs/         Architecture and operational documentation
```

Use `main` for reviewed, releasable changes. Create short-lived `feature/<topic>` or `fix/<topic>` branches, open a pull request with CI passing, and tag production releases. Use GitHub Environments for staging and production secrets/approvals. Avoid a permanent develop branch until parallel release needs justify it.

## Environments

| Environment | Backend                                                           | Mobile                                                           | Data and credentials                                                       |
| ----------- | ----------------------------------------------------------------- | ---------------------------------------------------------------- | -------------------------------------------------------------------------- |
| Development | `NODE_ENV=development`; local MongoDB; local `.env`               | Default API discovery or `--dart-define=API_BASE_URL=http://...` | Local-only test accounts and dev OTP; never copy production data           |
| Staging     | `NODE_ENV=production` with staging secrets and managed MongoDB    | `--dart-define=API_BASE_URL=https://<staging-api-origin>`        | Separate database, SMS sender/configuration, and Cloudinary folder/account |
| Production  | `NODE_ENV=production` with production secrets and managed MongoDB | `--dart-define=API_BASE_URL=https://<production-api-origin>`     | Production-only credentials, backups, alerts, and least-privilege access   |

The repository does not provision hosting, databases, DNS, secrets, or backups. `backend/.env.example` documents variable names only. Put real values in an ignored local `.env` or the hosting provider's secret manager. Do not commit credentials. Release Flutter builds must always define `API_BASE_URL`; local discovery addresses are for development only.

## API Contract

The canonical API base path is `/api/v1`. The old `/api` path remains mounted temporarily for installed clients and existing integrations. New clients and integrations should use `/api/v1`; remove the compatibility mount only after consumers have migrated.

The API is organized by route module (`auth`, `properties`, `favorites`, `inquiries`, `notifications`, `locations`, `admin`, and `upload`), with controllers handling HTTP and services owning business logic. Responses use JSON. Error responses include a stable message and, for operational/unexpected errors, a request ID. Every request receives an `X-Request-Id`; production logs are structured JSON and should not include credentials or request bodies.

## Data Model

MongoDB/Mongoose models are the source of truth. This is the current relationship and index inventory, not a separate migration system:

| Collection               | Relationships and role                                                       | Important indexes/constraints                                                                                                                                                    |
| ------------------------ | ---------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `users`                  | Account, role, verification state, profile, OTP hashes, refresh-token hashes | Unique phone; sparse unique email; role and active-state indexes                                                                                                                 |
| `properties`             | Listing owned by a `User`; price, location, and image records are embedded   | Owner/status, status/availability/city, city/type/listing type, price, bedrooms, created date, and view/favorite counts; text index declared for title/description/specific area |
| `favorites`              | User-to-property join                                                        | Unique `(user, property)`; indexes on both references                                                                                                                            |
| `inquiries`              | Property plus sender and receiver `User` references; status and reply data   | Sender/date, receiver/status, and property/sender indexes                                                                                                                        |
| `reports`                | Reporter and reported property references; admin review state                | Unique `(reporter, property)`; indexes on reporter, property, and status                                                                                                         |
| `notifications`          | User-owned event; optional string reference to another entity                | User/read/date compound index                                                                                                                                                    |
| `pendingotps`            | Phone-keyed pending registration code with expiry                            | Unique phone and TTL expiry                                                                                                                                                      |
| `locations`, `amenities` | Reference data used to describe listing locations/features                   | Type/active/order and city/type; amenity name unique                                                                                                                             |

Before a production migration, validate actual MongoDB indexes against a staging database. Index creation and changes must be reviewed for existing data and deployment load.

## Mobile Foundation

The Flutter app owns navigation, theme, secure token storage, API transport, and feature modules. Shared visible labels should be added to `mobile/lib/l10n/app_en.arb` and `app_am.arb`; feature code should use generated `AppLocalizations` accessors rather than adding new inline user-facing strings. Localization is initialized in the app root and English/Amharic are supported.

## Continuous Integration

The GitHub Actions workflow runs backend type/build checks and database-backed API tests against an ephemeral MongoDB service, runs Flutter analysis and tests, and builds the admin web app. Workflows must never use developer or production database credentials.
