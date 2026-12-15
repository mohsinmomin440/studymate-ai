<div align="center">

<img src="docs/screenshots/banner.png" alt="StudyMate AI – your AI study partner" width="100%">

# StudyMate AI

**An AI study partner for students: summarise notes, ask questions about your PDFs, make flashcards and get a study plan, all in one beautiful app.**

[![Download APK](https://img.shields.io/github/v/release/mohsinmomin440/studymate-ai?label=Download%20APK&logo=android&logoColor=white&color=3FA6D6&style=for-the-badge)](https://github.com/mohsinmomin440/studymate-ai/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/mohsinmomin440/studymate-ai/total?color=B4FB95&labelColor=1C2B42&style=for-the-badge)](https://github.com/mohsinmomin440/studymate-ai/releases)
[![Stars](https://img.shields.io/github/stars/mohsinmomin440/studymate-ai?color=F5A524&labelColor=1C2B42&style=for-the-badge)](https://github.com/mohsinmomin440/studymate-ai/stargazers)

![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3-0175C2?logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-Postgres%20%2B%20Auth-3ECF8E?logo=supabase&logoColor=white)
![Gemini](https://img.shields.io/badge/Google%20Gemini-AI-8E75B2?logo=googlegemini&logoColor=white)
![Riverpod](https://img.shields.io/badge/State-Riverpod%203-00B0FF)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)

[**⬇️ Download**](#️-download) · [**✨ Features**](#-features) · [**📸 Screenshots**](#-screenshots) · [**🛠 Tech stack**](#-tech-stack) · [**🚀 Run it yourself**](#-run-it-yourself)

</div>

---

## 💡 Why StudyMate AI?

Students juggle PDFs, notes, deadlines and exams in five different apps. StudyMate AI puts them in **one place** and adds an AI that actually reads *your* material:

- 📄 Upload a PDF → get a **summary and exam-ready key points** in seconds
- 💬 **Ask questions about your own notes**: answers come only from your note, not the internet
- 🃏 Turn a chapter into **flashcards** and revise with spaced repetition
- 🗓️ Let AI build a **daily or weekly study timetable** from your subjects, tasks and exams
- ⏱️ Stay focused with a **Pomodoro timer** and watch your streak grow

Free and open source (GPL-3.0). Your data is private: every database row is protected so only you can see it.

## 📸 Screenshots

<div align="center">

| Home | Subjects | Focus mode |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.png" width="250" alt="Home dashboard"> | <img src="docs/screenshots/subjects.png" width="250" alt="Subjects"> | <img src="docs/screenshots/focus.png" width="250" alt="Focus timer"> |

| Tasks | Progress | Sign in |
|:---:|:---:|:---:|
| <img src="docs/screenshots/tasks.png" width="250" alt="Tasks"> | <img src="docs/screenshots/stats.png" width="250" alt="Stats"> | <img src="docs/screenshots/login.png" width="250" alt="Sign in with Google, GitHub, email or as a guest"> |

<img src="docs/screenshots/splash.png" width="200" alt="Animated startup screen"><br>
<sub>Animated startup screen</sub>

</div>

## ✨ Features

| | Feature | What you can do |
|---|---|---|
| 🤖 | **AI Summary** | One tap gives a summary and exam-ready key points for any note or PDF |
| 💬 | **Ask AI (RAG)** | Chat with a note. Answers come only from that note (pgvector similarity search) |
| 🃏 | **AI Flashcards** | AI builds a deck from a note, reviewed with the **SM-2** spaced-repetition algorithm |
| 🗓️ | **AI Study Planner** | Gemini makes a daily or weekly plan from your subjects, tasks and exams |
| 📚 | **Subjects & Notes** | Colour-coded subjects with notes, tasks and exams; write notes or upload PDFs |
| ✅ | **Tasks** | Priority, due date and reminders; filter by Today / Upcoming / Overdue / Completed |
| 📝 | **Exams** | Exam dates with a live countdown on Home |
| ⏱️ | **Focus mode** | Pomodoro timer (15 / 25 / 45 / 60 min) that saves every session |
| 📊 | **Progress** | Weekly chart, time per subject, streak and tasks done |
| 🔐 | **Easy sign-in** | Google (one tap), GitHub, email + password, 6-digit email code, or **Skip for now** as a guest |
| 👆 | **App lock** | Optional fingerprint / PIN lock |
| 👤 | **Profile** | Photo, bio, college, course, semester, daily and weekly study goals |
| 🎨 | **Ocean Glass UI** | Glassmorphism design, light / dark / auto theme, animated startup |

## ⬇️ Download

Get the latest APK from **[Releases](https://github.com/mohsinmomin440/studymate-ai/releases/latest)**:

| File | Use it for |
|---|---|
| `StudyMate-AI-vX.Y.Z-arm64.apk` | Almost every phone made in the last 6+ years (**recommended**, smaller) |
| `StudyMate-AI-vX.Y.Z-universal.apk` | Any Android phone |

Requires Android 7.0+. Allow "Install unknown apps" when your phone asks.

## 🛠 Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, Riverpod 3 (state), go_router (navigation), fl_chart, google_sign_in, local_auth |
| Backend | Supabase: Auth (email, Google, GitHub, anonymous), PostgreSQL with Row Level Security, Storage, pgvector |
| AI | Supabase Edge Functions (Deno) calling Google Gemini; the API key never leaves the server |
| Design | "Ocean Glass" glassmorphism, Urbanist font (bundled) |

<details>
<summary><b>📁 Project structure</b></summary>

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

**How data flows:** Screen → `ref.watch(xProvider)` → `XNotifier` (an `AsyncNotifier`) → Supabase.
Each write waits for the database, then updates the screen. If a write fails, the student sees an error message, so nothing fails silently. Every provider watches `userIdProvider`, so all data reloads when the account changes.

**Database tables:** `profiles`, `subjects`, `tasks`, `exams`, `documents`, `document_chunks` (vector embeddings), `document_summaries`, `flashcard_decks`, `flashcards`, `flashcard_reviews`, `study_sessions`, `study_plans`, `study_plan_items`. Every table has Row Level Security, so a student can only read and write their own rows.

</details>

## 🚀 Run it yourself

```powershell
git clone https://github.com/mohsinmomin440/studymate-ai.git
cd studymate-ai
cp .env.example .env         # then put your Supabase URL and key in .env
flutter pub get
flutter run --dart-define-from-file=.env
flutter test                     # unit tests for SM-2, streak, weekly totals
flutter build apk --release --split-per-abi --dart-define-from-file=.env
```

To use your own backend, create a Supabase project and deploy it:

```powershell
npx supabase link --project-ref <your-project-ref>
npx supabase db push
npx supabase functions deploy
npx supabase secrets set GEMINI_API_KEY=...
```

Keys are never stored in the code: the app reads them from your git-ignored `.env` at build time. In VS Code just press F5 (`.vscode/launch.json` passes the file for you).
Sign-in providers (Google, GitHub, guest, email code, SMTP) are set up in the dashboards: see **[docs/LOGIN_SETUP.md](docs/LOGIN_SETUP.md)**.

## 🤝 Contributing

Ideas, bug reports and pull requests are welcome!

1. Fork the repo and create a branch: `git checkout -b feat/my-idea`
2. Run `flutter analyze` and `flutter test`
3. Open a pull request describing what changed and why

Found a bug? [Open an issue](https://github.com/mohsinmomin440/studymate-ai/issues/new).

## ⭐ Support

If StudyMate AI helps you study, **give the repo a star**. It helps other students find it!

[![Star History Chart](https://api.star-history.com/svg?repos=mohsinmomin440/studymate-ai&type=Date)](https://star-history.com/#mohsinmomin440/studymate-ai&Date)

## 📄 License

Copyright © 2024-2026 **Mohsin Momin**

StudyMate AI is free software: you can redistribute it and/or modify it under the terms of the **[GNU General Public License v3.0](LICENSE)**.

In short: you may use, study and change this code, but if you share or publish a modified version (including an app built from it) you must

- release its **full source code** under the same GPL-3.0 license,
- keep this **copyright notice** and credit the original project,
- clearly mark what you changed.

You may not take this code into a closed-source app. Versions up to v2.6.0 were released under the MIT license.
