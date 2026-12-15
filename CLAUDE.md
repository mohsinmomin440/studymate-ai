# CLAUDE.md

Guidance for Claude Code when working in this repository.

## Project

**StudyMate AI**: a BCA Sem-6 college project. It is a Flutter Android app (package `com.studymate.ai`) on Supabase (Postgres, RLS, Storage, pgvector) with Gemini AI called through Supabase Edge Functions.

- Flutter SDK at `C:\src\flutter` (not on the bash PATH; use `C:\src\flutter\bin\flutter.bat` from PowerShell)
- Supabase project ref `wxovlxmlzzlawyfxeatj` (linked)
- Not a git repository. The old over-engineered version (Drift offline sync, glassmorphism UI, 40-table scope) is backed up at `D:\BCA\SEM-6\StudyMateAI_backup`.
- The student wants: simple, explainable code (for viva), an "Ocean Glass" glassmorphism UI (copied from the student's reference mockup: slate-navy bg `#1C2B42` with sky-blue glows, smoky-blue glass cards, lime progress `#B4FB95`, blue→lime and magenta→coral pill buttons, Urbanist font; light/dark). The background is drawn once in the MaterialApp.router builder in main.dart, and no quiz feature.
- UI system: `lib/core/glass.dart` (`AppBackground`, `GlassCard`, `GradientCard`, `GradientButton`, `LimeBar`, `GlassCircleIcon`). Scaffolds are transparent; `AppBackground` is painted once in the MaterialApp builder. **Do not add `BackdropFilter` to cards or the nav bar**: live blur in scrolling lists made the app lag (removed in v2.6.0). Use `showAppSheet` for sheets. Font Urbanist is bundled in assets/fonts (no google_fonts).
- Auth: `lib/core/auth_service.dart` (Google native via google_sign_in + signInWithIdToken, GitHub OAuth, email OTP, anonymous guest + linkIdentity). Fingerprint lock: `app_lock.dart`. Startup animation: `splash.dart` (SplashGate in main.dart). Dashboard steps: docs/LOGIN_SETUP.md.
- Profile: `profiles.college/course/semester` (migration `20261215090000`), photo in the private `avatars` bucket at `<uid>/avatar_<ms>.<ext>` with a 1-year signed URL stored in `avatar_url`. Edit screen is `/profile/edit`.

## Commands

```powershell
flutter pub get
flutter analyze          # must stay at "No issues found"
flutter test             # test/study_logic_test.dart
flutter build apk --release --split-per-abi --dart-define-from-file=.env   # keys come from the git-ignored .env (never hard-code them in config.dart)
npx supabase db push              # apply supabase/migrations
npx supabase functions deploy     # deploy Edge Functions (AI limits live in _shared/auth.ts)
npx deno check supabase/functions/*/index.ts
```

## Architecture

- `lib/main.dart`: initialises SharedPreferences, Supabase and notifications in parallel, then `ProviderScope` (overrides `prefsProvider`).
- `lib/core/`: `supabase.dart` (`db` client, `uid` throws if signed out, `userIdProvider`, `friendlyError`), `theme.dart`, `router.dart` (GoRouter, auth redirect, 5-tab `StatefulShellRoute`), `widgets.dart` (AsyncView, EmptyState, runAction, showAppSheet, BusyButton…), `ai_service.dart`, `study_logic.dart` (pure Dart: SM-2, streak, week buckets), `notifications.dart`.
- `lib/models/models.dart`: one class per table with `fromMap`/`toMap`.
- `lib/features/<f>/<f>_data.dart`: one Riverpod `AsyncNotifier` per collection. It watches `userIdProvider`, filters `deleted_at is null` (legacy soft-deleted rows), and its writes await Supabase and then update `state`. Errors propagate to the UI via `runAction` → snackbar. Keep this pattern; do not add fire-and-forget writes.
- Screens are `ConsumerWidget`/`ConsumerStatefulWidget`. Forms are bottom sheets (`showAppSheet`). When a sheet navigates after closing itself, capture `GoRouter.of(context)` before `Navigator.pop`.

## Backend notes

- Do not edit applied migrations; add new ones. The DB still has unused tables from the old version (quizzes, gamification, groups…). The app ignores them.
- `profiles.total_xp/level/current_streak/last_study_date` are protected by a trigger. The streak is computed client-side from `study_sessions`.
- Edge Function contracts: `summarize-document {documentId}` → `{summary, keyPoints}` (also indexes chunks for RAG; it saves `document_summaries` in the background). `document-question-answering {documentId, question}` → `{answer, citations, groundedInDocument}`. `generate-flashcards {topic, sourceText, count}` → `{cards:[{front,back}]}`. `generate-study-plan {dailyHours, horizon, dailyGoal, subjects, weakSubjects, pendingTasks, upcomingExams}` → `{title, blocks[]}`.
- Storage bucket `documents`, path `<uid>/<file>`.

## Lints

`analysis_options.yaml`: flutter_lints plus `prefer_single_quotes`, `prefer_const_constructors`, `unawaited_futures`, `avoid_print`, and others. Wrap intentionally un-awaited futures in `unawaited()`.
