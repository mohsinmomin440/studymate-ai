import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_screens.dart';
import '../features/exams/exams_screen.dart';
import '../features/flashcards/decks_screen.dart';
import '../features/flashcards/review_screen.dart';
import '../features/focus/focus_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/shell.dart';
import '../features/notes/note_detail_screen.dart';
import '../features/notes/note_editor_screen.dart';
import '../features/planner/planner_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/stats/stats_screen.dart';
import '../features/subjects/subject_detail_screen.dart';
import '../features/subjects/subjects_screen.dart';
import '../features/tasks/tasks_screen.dart';
import 'supabase.dart';

/// Re-runs the router's redirect whenever the user signs in or out.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh() {
    _sub = db.auth.onAuthStateChange.listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

const _authPaths = {'/login', '/register', '/forgot', '/email-code'};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh();
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = db.auth.currentSession != null;
      final onAuthPage = _authPaths.contains(state.matchedLocation);
      if (!signedIn && !onAuthPage) return '/login';
      if (signedIn && onAuthPage) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/forgot', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/email-code', builder: (_, _) => const EmailCodeScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/subjects', builder: (_, _) => const SubjectsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/focus', builder: (_, _) => const FocusScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/tasks', builder: (_, _) => const TasksScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/stats', builder: (_, _) => const StatsScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/subject/:id',
        builder: (_, s) => SubjectDetailScreen(subjectId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/note/new',
        builder: (_, s) => NoteEditorScreen(subjectId: s.uri.queryParameters['subject']),
      ),
      GoRoute(
        path: '/note/:id',
        builder: (_, s) => NoteDetailScreen(noteId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/note/:id/edit',
        builder: (_, s) => NoteEditorScreen(noteId: s.pathParameters['id']),
      ),
      GoRoute(path: '/decks', builder: (_, _) => const DecksScreen()),
      GoRoute(
        path: '/deck/:id',
        builder: (_, s) => DeckScreen(deckId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/deck/:id/review',
        builder: (_, s) => ReviewScreen(deckId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/exams', builder: (_, _) => const ExamsScreen()),
      GoRoute(path: '/planner', builder: (_, _) => const PlannerScreen()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/profile/edit', builder: (_, _) => const EditProfileScreen()),
    ],
  );
});
