# StudyMate AI

An AI study companion for students, built with **Flutter** and **Supabase**, using **Google Gemini** for its AI features.

## Features

| Module | What a student can do |
|---|---|
| Sign in | Continue with Google (one tap), Continue with GitHub, email + password, 6-digit email code (no password), or "Skip for now" as a guest. A guest can later link Google or an email and keep all data. |
| Profile | Photo upload, name, bio, college, course, semester, daily and weekly study goals, change password |
| App lock | Optional fingerprint / PIN lock when the app opens |
| Subjects | Create, edit and delete subjects, each with a colour and icon. Each subject has Notes / Tasks / Exams tabs. |
| Tasks | Create, edit, delete and complete tasks with a subject, priority, due date and reminder. Filter by Today / Upcoming / Overdue / Completed. |
| Exams | Add exam dates and see a countdown on Home |
| Notes | Write notes or upload PDFs (text is read from the PDF) |
| AI Summary | One tap gives a summary and exam-ready key points |
| Ask AI (RAG) | Chat with a note. Answers come only from that note (pgvector similarity search). |
| Flashcards | AI builds a deck from a note. Cards can also be added by hand. Reviews are scheduled with the SM-2 spaced-repetition algorithm. |
| Focus | Pomodoro timer (15/25/45/60 min) that saves each study session |
| AI Planner | Gemini makes a daily or weekly plan from your subjects, tasks and exams. Save it and tick off blocks. |
| Stats | Weekly bar chart, time per subject, streak, tasks done |
| Look | "Ocean Glass" glassmorphism design in light, dark or automatic theme, with an animated startup screen |

## Tech stack

- **App:** Flutter, Riverpod 3 (state), go_router (navigation), fl_chart, google_sign_in, local_auth, Urbanist font (bundled)
- **Backend:** Supabase Auth (email, Google, GitHub, anonymous), PostgreSQL with Row Level Security, Storage, pgvector
- **AI:** Supabase Edge Functions (Deno), which call Gemini. The API key stays on the server.

## Project structure

```
lib/
├── main.dart              starts Supabase, notifications, and the app
├── core/
│   ├── config.dart        Supabase URL, key and Google client id
│   ├── auth_service.dart  every sign-in method (Google, GitHub, email code, guest)
│   ├── app_lock.dart      fingerprint / PIN lock
│   ├── splash.dart        animated startup screen
│   ├── glass.dart         glass cards, gradient buttons, background
│   ├── supabase.dart      client, signed-in user id, friendly error messages
│   ├── theme.dart         colours, light/dark theme, theme-mode setting
│   ├── router.dart        all routes and the sign-in redirect
│   ├── widgets.dart       shared UI (cards, empty states, buttons, sheets)
│   ├── ai_service.dart    calls the AI Edge Functions
│   ├── study_logic.dart   SM-2, streak, and weekly totals (pure Dart, unit-tested)
│   └── notifications.dart local reminders
├── models/models.dart     data classes for each database table
└── features/<feature>/
    ├── <feature>_data.dart     Riverpod notifier: load, add, edit, and delete in Supabase
    └── <feature>_screen.dart   UI
supabase/
├── migrations/            database schema, RLS policies, storage
└── functions/             summarize-document, document-question-answering,
                           generate-flashcards, generate-study-plan
```

### How data flows
Screen → `ref.watch(xProvider)` → `XNotifier` (an `AsyncNotifier`) → Supabase.
Each write waits for the database, then updates the list on screen. If a write fails, the student sees an error message, so nothing fails silently. Every provider watches `userIdProvider`, so all data reloads when the account changes.

## Database tables used

`profiles`, `subjects`, `tasks`, `exams`, `documents`, `document_chunks` (vector embeddings), `document_summaries`, `flashcard_decks`, `flashcards`, `flashcard_reviews`, `study_sessions`, `study_plans`, `study_plan_items`

Every table has Row Level Security, so a student can only read and write their own rows.

## Run

```powershell
flutter pub get
flutter run
flutter test        # unit tests for SM-2, streak, weekly totals
flutter build apk --release
```

Deploy the backend (only needed after changing it):

```powershell
npx supabase db push
npx supabase functions deploy
npx supabase secrets set GEMINI_API_KEY=...
```

Login providers (Google, GitHub, guest, email code, SMTP) are set up in the dashboards: see [docs/LOGIN_SETUP.md](docs/LOGIN_SETUP.md).

## Download

Get the latest APK from [Releases](https://github.com/mohsinmomin440/studymate-ai/releases/latest). Most phones need the `arm64` file (smaller); the universal APK works on every phone.
