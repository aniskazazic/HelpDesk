# HelpDesk

A ticket management system with a .NET REST API, Flutter desktop and mobile clients, SQL Server storage, and asynchronous email notifications.

Administrators manage users, categories, and tickets. Agents work on tickets assigned to them, while users create tickets, follow their progress, and communicate with support through comments and attachments.

The backend services can be started together with Docker Compose. The Flutter clients can then connect to the API for local development.

## Contents

- [What the system includes](#what-the-system-includes)
- [Roles and main features](#roles-and-main-features)
- [Architecture](#architecture)
- [Repository structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Start the backend](#start-the-backend)
- [Run the Flutter clients](#run-the-flutter-clients)
- [Configuration reference](#configuration-reference)
- [Seed data and test accounts](#seed-data-and-test-accounts)
- [Email notifications](#email-notifications)
- [Password reset flow](#password-reset-flow)
- [API overview](#api-overview)
- [Troubleshooting](#troubleshooting)

## What the system includes

| Component | Purpose |
| --- | --- |
| HelpDesk API | REST endpoints, authentication, authorization, ticket workflows, and database access |
| Flutter desktop app | Desktop interface for users, agents, and administrators |
| Flutter mobile app | Mobile interface for users, agents, and administrators |
| HelpDesk.MailService | Background worker that delivers queued email notifications |
| SQL Server 2022 | Persistent storage for accounts, tickets, comments, and related data |
| RabbitMQ | Durable queue between the API and the mail worker |
| Mailpit | Local SMTP inbox for viewing development emails |

## Roles and main features

| Role | Main capabilities |
| --- | --- |
| User | Create tickets, view their own tickets, add comments and attachments, and follow ticket history |
| Agent | View tickets assigned to them, update ticket status, and collaborate through comments |
| Admin | Manage users, roles, categories, and all tickets; assign tickets and view statistics |

The API enforces access rules by role and ticket ownership. A client cannot grant itself a role by sending a different role during registration.

## Architecture

The API handles client requests and stores application data in SQL Server through Entity Framework Core. Email delivery is handled separately so that the API does not need to connect directly to an SMTP provider.

```mermaid
flowchart LR
    Clients["Flutter desktop and mobile"] -->|"HTTP + JWT"| API["HelpDesk.API"]
    API -->|"Entity Framework Core"| DB[("SQL Server 2022")]
    API -->|"Mail request"| MQ["RabbitMQ<br/>helpdesk.mail"]
    MQ --> Worker["HelpDesk.MailService"]
    Worker -->|"SMTP"| Mailpit["Mailpit<br/>development inbox"]
    Worker -.->|"Optional SMTP"| SMTP["External SMTP provider"]
    Worker -.->|"Temporary failure"| Retry["Retry queues"]
    Retry -.-> MQ
    Worker -.->|"Invalid or exhausted"| Dead["Dead-letter queue"]
```

### Email delivery and retries

The API publishes a mail request to RabbitMQ. `HelpDesk.MailService` consumes the request, renders an HTML and plain-text message, and sends it through SMTP. It does not need database access because the queued message contains the data required by its template.

- Mail requests and queues are durable. Messages can wait in RabbitMQ if the worker is temporarily offline.
- The worker retries temporary SMTP failures after 30 seconds, 2 minutes, and 10 minutes.
- Invalid messages and messages that exhaust their retries are moved to `helpdesk.mail.dead`.
- If RabbitMQ is unavailable when the API tries to enqueue a message, the error is logged and the main API action continues. That message was not queued and will not be sent later.
- Mailpit is the default development SMTP server. It captures messages locally instead of delivering them to real email addresses.

### Code layers

- `HelpDesk.API` — controllers, JWT authentication, authorization, and exception handling.
- `HelpDesk.Services` — business logic, Entity Framework Core context and migrations, validation, and database seeding.
- `HelpDesk.Model` — request/response models, search objects, and role constants.
- `HelpDesk.Common.Services` — shared services, including password hashing.
- `HelpDesk.Messaging` — shared RabbitMQ mail request, template, and publisher code.
- `HelpDesk.MailService` — background consumer, email templates, and SMTP delivery.

API exceptions are handled centrally and returned as JSON, for example `{ "message": "...", "errors": { ... } }`.

## Repository structure

```text
HelpDesk/                              # Repository root
├── README.md
└── HelpDesk/                          # Application source
    ├── HelpDesk.slnx
    ├── docker-compose.yml
    ├── .env.example
    ├── HelpDesk.API/
    ├── HelpDesk.Common.Services/
    ├── HelpDesk.MailService/
    ├── HelpDesk.Messaging/
    ├── HelpDesk.Model/
    ├── HelpDesk.Services/
    └── helpdesk_frontend/
        ├── helpdesk_core/             # Shared Flutter client code
        ├── helpdesk_desktop/
        └── helpdesk_mobile/
```

## Prerequisites

For the backend:

- Docker Desktop or Docker Engine with Docker Compose.
- No local .NET SDK or SQL Server installation is required when running the backend in Docker.

For the Flutter clients:

- Flutter SDK compatible with Dart `^3.11.1`.
- A Windows desktop toolchain for the Windows desktop app.
- An Android emulator or device for the mobile app.

## Start the backend

Run the following commands from the `HelpDesk` application directory, the folder containing `docker-compose.yml`:

### 1. Create your local configuration

Copy `.env.example` to `.env`:

```powershell
Copy-Item .env.example .env
```

Open `.env` and replace all `CHANGE_ME` values. At minimum, set:

- `MSSQL_SA_PASSWORD` — SQL Server `sa` password. Use at least 8 characters, including uppercase and lowercase letters and numbers.
- `JWT_SECRET_KEY` — a random signing key. Use at least 32 characters outside the Development environment.
- `SEED_DEFAULT_PASSWORD` — the password assigned to all seeded accounts.
- `RABBITMQ_PASSWORD` — the RabbitMQ password.

Avoid `$`, `;`, `"`, `'`, `#`, and spaces in passwords because the values are passed through Docker Compose into connection settings. Do not wrap `.env` values in quotes.

You can generate a random JWT key in PowerShell:

```powershell
[Convert]::ToBase64String([System.Security.Cryptography.RandomNumberGenerator]::GetBytes(48))
```

The `.env` file is local configuration and must not be committed. `.env.example` contains safe defaults and placeholders only; it must never contain real passwords, tokens, or personal SMTP credentials.

### 2. Build and start the services

```powershell
docker compose up --build
```

Compose starts SQL Server, RabbitMQ, Mailpit, the API, and the mail worker. On startup, the API applies Entity Framework Core migrations when `DB_AUTO_MIGRATE=true` and seeds sample data when seeding is enabled and a default password is configured.

### 3. Open the local services

| Service | Local address | Notes |
| --- | --- | --- |
| API Swagger UI | <http://localhost:5253/swagger> | Available in the Development environment |
| Mailpit inbox | <http://localhost:8025> | View development emails |
| RabbitMQ Management UI | <http://localhost:15672> | Sign in with `RABBITMQ_USER` and `RABBITMQ_PASSWORD` |
| SQL Server | `localhost,1434` | Container port is `1433`; login is `sa` |
| RabbitMQ AMQP | `localhost:5672` | Used by the API and mail worker |
| Mailpit SMTP | `localhost:1025` | Used by the mail worker by default |

The host ports can be changed through `.env`.

To try an authenticated endpoint in Swagger, call `POST /Access/Login` with a seeded username and the `SEED_DEFAULT_PASSWORD` value. Copy the returned `accessToken`, choose **Authorize**, and enter the token.

### Useful Docker Compose commands

Run services in the background:

```powershell
docker compose up -d --build
```

View API and mail worker logs:

```powershell
docker compose logs -f api mailservice
```

Stop containers while preserving data:

```powershell
docker compose down
```

Start with empty database, RabbitMQ, and attachment storage:

```powershell
docker compose down -v
docker compose up --build
```

> **Warning:** `docker compose down -v` permanently removes the SQL Server, RabbitMQ, and uploaded-attachment volumes.

## Run the Flutter clients

Start the backend first. The client API base URL can be supplied with the `API_BASE_URL` Dart define. Defaults:

- Desktop: `http://localhost:5253`
- Android emulator: `http://10.0.2.2:5253` (`10.0.2.2` routes to the host computer)

### Windows desktop

```powershell
cd helpdesk_frontend\helpdesk_desktop
flutter pub get
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:5253
```

### Android

Start an Android emulator, then run:

```powershell
cd helpdesk_frontend\helpdesk_mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5253
```

For a physical Android device, use an API address reachable from that device instead of `10.0.2.2`. The same `--dart-define=API_BASE_URL=...` option can be supplied when building the clients.

## Configuration reference

All configuration is read from `.env` by Docker Compose.

| Variable | Default | Description |
| --- | --- | --- |
| `MSSQL_SA_PASSWORD` | Required | SQL Server `sa` password |
| `DB_NAME` | `HelpDesk` | Database name |
| `SQL_PORT` | `1434` | SQL Server host port; container port remains `1433` |
| `API_PORT` | `5253` | API host port; container port remains `8080` |
| `ASPNETCORE_ENVIRONMENT` | `Development` | ASP.NET Core environment |
| `JWT_SECRET_KEY` | Required | JWT signing key |
| `DB_AUTO_MIGRATE` | `true` | Apply EF Core migrations when the API starts |
| `SEED_ENABLED` | `true` | Add sample data when seeding is enabled |
| `SEED_DEFAULT_PASSWORD` | Empty | Password assigned to seeded users; an empty value skips seeding with a warning |
| `RABBITMQ_USER` | `helpdesk` | RabbitMQ username |
| `RABBITMQ_PASSWORD` | Required | RabbitMQ password |
| `RABBITMQ_PORT` | `5672` | RabbitMQ AMQP host port |
| `RABBITMQ_UI_PORT` | `15672` | RabbitMQ Management UI host port |
| `MAILPIT_UI_PORT` | `8025` | Mailpit web UI host port |
| `MAILPIT_SMTP_PORT` | `1025` | Mailpit SMTP host port |
| `SMTP_HOST` | `mailpit` | SMTP host used by the mail worker |
| `SMTP_PORT` | `1025` | SMTP port |
| `SMTP_SECURITY` | `None` | SMTP security mode: `None`, `StartTls`, or `Ssl` |
| `SMTP_USERNAME` | Empty | SMTP username; not required for Mailpit |
| `SMTP_PASSWORD` | Empty | SMTP password; for Gmail, use an app password |
| `SMTP_FROM_ADDRESS` | `no-reply@helpdesk.local` | Sender email address |
| `SMTP_FROM_NAME` | `HelpDesk` | Sender display name |

### Send email through Gmail

By default, messages are delivered to Mailpit. To deliver messages to real recipients, configure an SMTP provider. For Gmail, enable 2-Step Verification and create an **app password**; do not use the account's regular password.

Uncomment and update these values in `.env`:

```env
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_SECURITY=StartTls
SMTP_USERNAME=your.account@gmail.com
SMTP_PASSWORD=your-app-password
SMTP_FROM_ADDRESS=your.account@gmail.com
SMTP_FROM_NAME=HelpDesk
```

Recreate the mail worker so that it loads the new settings:

```powershell
docker compose up -d mailservice
```

Seed users use `@helpdesk.local` addresses, which are not real inboxes. Use an account with an accessible email address to test live delivery.

## Seed data and test accounts

Seeding runs on API startup when `SEED_ENABLED=true` and `SEED_DEFAULT_PASSWORD` is set. Roles, categories, and users are added when missing. Sample tickets are added only when the ticket table is empty.

The default roles are:

| Role ID | Role |
| --- | --- |
| 1 | User |
| 2 | Admin |
| 3 | Agent |

Seeded accounts all use the password configured as `SEED_DEFAULT_PASSWORD`:

| Username | Name | Email | Role |
| --- | --- | --- | --- |
| `admin` | Admir Hadžić | `admin@helpdesk.local` | Admin |
| `agent1` | Emir Kovač | `agent1@helpdesk.local` | Agent |
| `agent2` | Lejla Begić | `agent2@helpdesk.local` | Agent |
| `user1` | Marko Ivić | `user1@helpdesk.local` | User |
| `user2` | Sara Delić | `user2@helpdesk.local` | User |
| `user3` | Tarik Mujić | `user3@helpdesk.local` | User |

The sample data also includes seven ticket categories and fourteen tickets with different statuses and priorities, along with comments and change history. Ticket numbers follow the `HD-GGGG-NNNNNN` format.

Passwords are never stored as plain text in the database; the application stores salted PBKDF2 hashes. Changing `SEED_DEFAULT_PASSWORD` does not update accounts already in the database. To reseed with a different password, perform a clean start with `docker compose down -v`.

Ticket status IDs are `1` Open, `2` InProgress, `3` Resolved, and `4` Closed. Priority IDs are `1` Low, `2` Normal, `3` High, and `4` Urgent.

## Email notifications

The API and mail worker currently support these templates:

| Template | Trigger | Recipient |
| --- | --- | --- |
| `Welcome` | User registration or user creation by an Admin | New user |
| `TicketAssigned` | An Admin assigns a ticket to an agent | Assigned agent; not sent when an agent assigns a ticket to themselves |
| `TicketStatusChanged` | Ticket status changes | Ticket creator; not sent when the creator changes the status |
| `PasswordResetCode` | A password reset is requested | Account owner |
| `PasswordChanged` | A password is changed or reset successfully | Account owner |

To inspect development emails, open Mailpit at <http://localhost:8025>. The SMTP sender is configured with `SMTP_*`; the recipient is taken from the HelpDesk user account.

## Password reset flow

1. The client sends `POST /Access/ForgotPassword` with an email address.
2. The API stores a salted hash of a randomly generated six-digit code and queues a `PasswordResetCode` email.
3. The user submits the email, code, and new password to `POST /Access/ResetPassword`.
4. If the code is valid, the API updates the password, deletes the user's refresh tokens, and queues a `PasswordChanged` email.

Reset code rules:

- Codes expire after **15 minutes** and are stored as hashes, not plaintext.
- A code allows up to **5 incorrect attempts**.
- Requests are limited to one every **60 seconds** and **5 codes per hour** per account.
- Requesting a new code invalidates earlier unused codes.
- The forgot-password endpoint returns the same response whether or not an account exists. Codes are sent only for active accounts.
- A successful reset signs the user out of other sessions by deleting their refresh tokens.
- The new password must be at least 6 characters; the reset code must contain exactly 6 digits.

## API overview

All endpoints except the `Access` endpoints require a JWT in the `Authorization: Bearer <accessToken>` header. Access tokens last 5 minutes and refresh tokens last 7 days. Use `POST /Access/LoginWithRefreshToken` to exchange a refresh token for new tokens.

List endpoints support pagination and search parameters: `Page` (default `1`), `PageSize` (default `10`), `IncludeTotalCount`, `SortBy` (for example `CreatedAt desc`), and `FTS` (full-text search).

### Access (no authentication)

| Method | Route | Description |
| --- | --- | --- |
| POST | `/Access/Login` | Sign in with username and password; returns access and refresh tokens |
| POST | `/Access/LoginWithRefreshToken` | Issue new tokens using a refresh token |
| POST | `/Access/Register` | Register a User account; submitted role IDs are ignored |
| POST | `/Access/ForgotPassword` | Request a password-reset code |
| POST | `/Access/ResetPassword` | Reset a password using the emailed code |

### Tickets

| Method | Route | Access | Description |
| --- | --- | --- | --- |
| GET | `/Ticket` | Authenticated | List tickets. Admins see all; Agents see tickets assigned to them; Users see their own. Filters include `TicketNumber`, `Title`, `Status`, `Priority`, `CategoryId`, `CreatedById`, `AssignedToId`, `UnassignedOnly`, `CreatedFrom`, and `CreatedTo`. |
| GET | `/Ticket/{id}` | Creator, assigned Agent, or Admin | Get ticket details |
| POST | `/Ticket` | Authenticated | Create a ticket; creator comes from the token and status starts as `Open` |
| PUT | `/Ticket/{id}/assign` | Admin | Assign or unassign an agent |
| PUT | `/Ticket/{id}/status` | Admin or assigned Agent | Change status; a `Closed` ticket cannot be reopened |
| GET | `/Ticket/statistics` | Admin | Ticket totals and counts by status and priority |
| PUT | `/Ticket/{id}` | Admin | Update a ticket |
| DELETE | `/Ticket/{id}` | Admin | Soft-delete a ticket |

### Comments, attachments, and history

| Resource | Method and route | Access | Description |
| --- | --- | --- | --- |
| Comments | `GET /TicketComment` | Ticket access | List comments; `TicketId` is required except for Admins |
| Comments | `GET /TicketComment/{id}` | Ticket access | Get a comment |
| Comments | `POST /TicketComment` | Ticket access | Add a comment; author comes from the token |
| Comments | `PUT /TicketComment/{id}` | Author or Admin | Edit a comment |
| Comments | `DELETE /TicketComment/{id}` | Author or Admin | Delete a comment |
| Attachments | `POST /TicketAttachment/upload` | Ticket access | Upload a file using `multipart/form-data` fields `ticketId` and `file` (maximum 10 MB) |
| Attachments | `GET /TicketAttachment/ticket/{ticketId}` | Ticket access | List ticket attachments |
| Attachments | `GET /TicketAttachment/{id}/download` | Ticket access | Download an attachment |
| Attachments | `DELETE /TicketAttachment/{id}` | Ticket access | Delete an attachment |
| History | `GET /TicketHistory/ticket/{ticketId}` | Ticket access | View ticket events such as creation, assignment, and status changes |

Attachments are stored in `/app/Uploads` inside the API container and persisted using the `uploads_data` Docker volume.

### Users, categories, and roles

| Resource | Method and route | Access | Description |
| --- | --- | --- | --- |
| Users | `GET /User` | Admin | List users |
| Users | `GET /User/{id}` | Account owner or Admin | Get a user's details |
| Users | `GET /User/me` | Authenticated | Get the current user's profile |
| Users | `GET /User/by-username/{username}` | Admin | Find a user without exposing password hashes or salts |
| Users | `POST /User` | Admin | Create a user and assign roles |
| Users | `PUT /User/{id}` | Account owner or Admin | Update a user; only Admins can change roles, active state, or password without the current password |
| Users | `DELETE /User/{id}` | Admin | Deactivate a user |
| Users | `POST /User/change-password` | Authenticated | Change the current user's password using the old password |
| Categories | `/Category` CRUD | Authenticated for GET; Admin for writes | List, create, update, and delete categories |
| Roles | `/Role` CRUD | Authenticated for GET; Admin for writes | List, create, update, and delete roles |

See Swagger for request and response schemas.

## Troubleshooting

### Compose reports a missing required environment variable

Make sure `.env` exists beside `docker-compose.yml` and that `MSSQL_SA_PASSWORD`, `RABBITMQ_PASSWORD`, and `JWT_SECRET_KEY` have values.

### RabbitMQ is unhealthy

- Check `docker compose logs rabbitmq`.
- RabbitMQ's health check allows about 2.5 minutes for startup; retry on slower machines.
- Check that host ports `5672` and `15672` are free, or change `RABBITMQ_PORT` and `RABBITMQ_UI_PORT`.
- Avoid `$`, `;`, `"`, `'`, `#`, and spaces in the RabbitMQ password.
- RabbitMQ credentials are initialized in its data volume. If you change them after first startup, use `docker compose down -v` to recreate that volume.

### SQL Server is unhealthy or the API cannot connect

- Ensure the SQL password is at least 8 characters and has uppercase and lowercase letters and numbers.
- Connect from the host using port `1434` by default, not `1433`.
- The API retries a database connection up to 10 times, at 5-second intervals.
- SQL Server credentials are initialized in its data volume. If you change the password after first startup, recreate the volume with `docker compose down -v`.

### The API will not start because the JWT key is missing or too short

Set `JWT_SECRET_KEY` in `.env`. Outside Development, it must be at least 32 characters.

### Seed accounts cannot sign in

Check that `SEED_ENABLED=true` and `SEED_DEFAULT_PASSWORD` is not empty. Seed accounts keep the password that was set when they were created. To apply a different seed password, recreate the database with `docker compose down -v`.

### An email does not arrive

1. For the default setup, open Mailpit at <http://localhost:8025>; messages are captured there rather than sent externally.
2. Check the worker logs with `docker compose logs -f mailservice`.
3. In RabbitMQ Management UI, inspect `helpdesk.mail`, `helpdesk.mail.retry.*`, and `helpdesk.mail.dead`.
4. Check API logs for errors publishing to RabbitMQ. If publishing fails, that message is not queued.
5. Password-reset requests are intentionally indistinguishable for unknown or inactive accounts, and are rate-limited to one request per minute and five per hour.
6. Seed account addresses end in `@helpdesk.local`; use a real address to test SMTP delivery.

### Gmail SMTP authentication fails

Use a Gmail app password (with 2-Step Verification enabled), set `SMTP_PORT=587` and `SMTP_SECURITY=StartTls`, and make `SMTP_USERNAME` and `SMTP_FROM_ADDRESS` the same Gmail address. After changing `.env`, recreate the worker with `docker compose up -d mailservice`.

Messages that fail SMTP delivery are retried after 30 seconds, 2 minutes, and 10 minutes. After the final failure, they remain in `helpdesk.mail.dead` and are not sent automatically again.

### Attachments are missing or unavailable

Attachments live in the `uploads_data` volume. `docker compose down -v` removes that volume along with the database and RabbitMQ data. The maximum upload size is 10 MB.

### A port is already in use

Change the relevant host port in `.env` (`API_PORT`, `SQL_PORT`, `RABBITMQ_PORT`, `RABBITMQ_UI_PORT`, `MAILPIT_UI_PORT`, or `MAILPIT_SMTP_PORT`), then restart with `docker compose up --build`.
