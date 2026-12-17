# Friday app

My personal app (Android and iOS) for [Friday](https://github.com/kelepin13/friday), my AI assistant: chat and voice messages, a Today overview of my day (schedule, inbox, reminders), and push notifications for the morning briefing, reminders and replies from companies. It has a job hunt tracker built in, with AI that scores how well a job fits me and drafts cover letters.

| | |
|---|---|
| **Mobile** | Flutter · GetX · Dio · flutter_secure_storage |
| **Backend** | NestJS · TypeORM · PostgreSQL (SQLite for local dev) · JWT · Swagger |
| **AI** | Google Gemini (REST), with an offline fallback |
| **Assistant** | Friday's app API · Firebase Cloud Messaging · record / audioplayers |

## Features

- **Pipeline tracking:** wishlist → applied → screening → interview → offer, plus rejected, ghosted and withdrawn.
- **Automatic follow-ups:** marking a job as *Applied* sets the applied date and a follow-up reminder 7 days later. Closing a job clears it.
- **Timeline:** every status change, note and AI action is logged per application.
- **Dashboard:** response rate, interview rate, follow-ups due, applications with no news for 21+ days, pipeline, applications per week and per country.
- **AI job analyzer:** paste a job post to get a match score against your profile, missing skills, requirements, red flags and whether it offers visa sponsorship. One tap saves it as an application.
- **AI cover letters:** drafts in a professional, friendly or concise tone, using only facts from your profile.
- **Search, status filters and sorting.**
- **Friday (optional):** a *Today* tab (weather, schedule, unread email, reminders, follow-ups due, and company replies found in Gmail with a one-tap "mark as rejected / interview" button), a *Friday* chat tab with voice messages and yes/no confirmations, and a notification inbox. Needs a running Friday with `APP_JWT_SECRET` set to this backend's `JWT_SECRET`.

## Project structure

```
friday-app/
├── backend/     NestJS API (src/auth, src/users, src/applications, src/ai)
└── mobile/      Flutter app (lib/modules/<screen>, lib/data, lib/services)
```

## Run the backend

Requires Node.js 20+.

```bash
cd backend
npm install
cp .env.example .env        # optional: add GEMINI_API_KEY and JWT_SECRET
npm run seed                # optional: demo@jobhunt.dev / demo-password with sample data
npm run start:dev
```

- API: http://localhost:3000/api
- Interactive docs (Swagger): http://localhost:3000/docs
- Without `GEMINI_API_KEY`, the AI endpoints use a built-in offline provider (keyword rules), so everything still works.
- Get a free Gemini key at https://aistudio.google.com/apikey. Keep it in `.env`, never in the app or in Git.

Tests (10 end-to-end tests against an in-memory database, plus unit tests):

```bash
npm test && npm run test:e2e
```

Production-like run with PostgreSQL:

```bash
JWT_SECRET=$(openssl rand -hex 32) docker compose up --build
```

## Run the mobile app

Requires Flutter 3.27+ with Android Studio (Android) and/or Xcode (iOS, macOS only).

```bash
cd mobile
./setup.sh        # first time only: creates android/ and ios/, allows HTTP to the local API, runs pub get
flutter run       # pick an emulator, simulator or connected phone
```

The app talks to `http://10.0.2.2:3000/api` on the Android emulator and `http://localhost:3000/api` on the iOS simulator.
On a real phone, use your computer's local IP address:

```bash
flutter run --dart-define=API_URL=http://192.168.1.10:3000/api
```

(For a real iPhone over plain HTTP you also need an App Transport Security exception in `ios/Runner/Info.plist`, or deploy the API with HTTPS.)

Friday's app API is expected on port 8080 of the same computer (`--dart-define=FRIDAY_URL=http://192.168.1.10:8080/friday` on a real phone; start Friday with `APP_BIND=0.0.0.0`).

On a server with HTTPS (both APIs behind one address, see [Friday's deploy guide](https://github.com/kelepin13/friday/blob/main/docs/deploy-oracle.md)), one setting is enough:

```bash
flutter build apk --release --dart-define=SERVER_URL=https://kelvin-friday.duckdns.org
```

Push notifications need a Firebase project: see Friday's `docs/push-notifications.md` (`flutterfire configure --platforms=android`). Without it the app works and notifications collect in the in-app inbox.

## API overview

| Method | Path | |
|---|---|---|
| POST | `/api/auth/register`, `/api/auth/login` | Returns a JWT |
| GET / PATCH | `/api/me` | Profile used by the AI |
| GET / POST | `/api/applications` | List (`?status=applied,interview&q=…&sort=…`) / create |
| GET / PATCH / DELETE | `/api/applications/:id` | |
| POST | `/api/applications/:id/status` | Change status (+ optional note) |
| POST / GET | `/api/applications/:id/notes`, `/timeline` | |
| GET | `/api/applications/stats` | Dashboard numbers |
| POST | `/api/ai/analyze-job` | Match score and summary of a pasted job post |
| POST | `/api/ai/cover-letter` | Draft a cover letter for an application |

## Security notes

- Passwords are hashed with bcrypt; tokens are stored in the Keychain / Android Keystore.
- Every query is scoped to the signed-in user; the e2e tests check that users cannot see each other's data.
- Login and AI endpoints are rate-limited.
- Job posts are treated as untrusted data in the AI prompts, and AI output is validated before it is stored.
- `ALLOWED_EMAILS` closes sign-ups to everyone else on a public server.

## Ideas for next steps

- Import from LinkedIn job links.
- Kanban board view of the pipeline.
