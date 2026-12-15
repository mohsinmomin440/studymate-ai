import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_lock.dart';
import '../../core/auth_service.dart';
import '../../core/config.dart';
import '../../core/study_logic.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import '../focus/focus_data.dart';
import 'profile_data.dart';
import 'user_avatar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final mode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: AsyncView(
        value: profile,
        onRetry: () => ref.invalidate(profileProvider),
        builder: (p) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            if (p != null) _Header(profile: p),
            if (AuthService.isGuest) ...[const SizedBox(height: 16), const _GuestCard()],
            const SectionHeader('Account'),
            _MenuCard(children: [
              _MenuTile(
                icon: Icons.person_rounded,
                color: AppColors.primary,
                title: 'Edit profile',
                subtitle: 'Photo, name, college, goals',
                onTap: () => context.push('/profile/edit'),
              ),
              if (!AuthService.isGuest)
                _MenuTile(
                icon: Icons.lock_rounded,
                color: AppColors.teal,
                title: 'Change password',
                subtitle: 'For email sign-in',
                onTap: () => showAppSheet(context, const _ChangePasswordSheet()),
              ),
            ]),
            const SectionHeader('Study'),
            _MenuCard(children: [
              _MenuTile(
                icon: Icons.event_note_rounded,
                color: AppColors.warning,
                title: 'Exams',
                onTap: () => context.push('/exams'),
              ),
              _MenuTile(
                icon: Icons.style_rounded,
                color: AppColors.pink,
                title: 'Flashcards',
                onTap: () => context.push('/decks'),
              ),
              _MenuTile(
                icon: Icons.auto_awesome_rounded,
                color: AppColors.primary,
                title: 'AI Study Planner',
                onTap: () => context.push('/planner'),
              ),
            ]),
            const SectionHeader('Security'),
            _MenuCard(children: [
              SwitchListTile(
                secondary: const IconBadge(Icons.fingerprint_rounded, color: AppColors.teal, size: 40),
                title: const Text('Fingerprint lock', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Ask for fingerprint or PIN when the app opens'),
                value: ref.watch(appLockProvider),
                onChanged: (on) => toggleAppLock(context, ref, on),
              ),
            ]),
            const SectionHeader('Appearance'),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_outlined)),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_outlined)),
                ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto_outlined)),
              ],
              selected: {mode},
              onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () => _signOut(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
            ),
            const SizedBox(height: 24),
            const Center(child: AppLogo(size: 40)),
            const SizedBox(height: 8),
            Text(
              'StudyMate AI · v${AppConfig.version}',
              textAlign: TextAlign.center,
              style: context.text.labelSmall?.copyWith(color: context.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Glass card with photo, name, college line, bio and three small stats.
class _Header extends ConsumerWidget {
  const _Header({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakProvider);
    final today = ref.watch(todayMinutesProvider);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          UserAvatar(profile: profile, size: 104),
          const SizedBox(height: 14),
          Text(profile.fullName, textAlign: TextAlign.center, style: context.text.headlineSmall),
          const SizedBox(height: 2),
          Text(profile.email, textAlign: TextAlign.center, style: TextStyle(color: context.muted)),
          if (profile.academicLine.isNotEmpty) ...[
            const SizedBox(height: 10),
            Pill(profile.academicLine, color: context.colors.primary, icon: Icons.school_rounded),
          ],
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(profile.bio, textAlign: TextAlign.center, style: context.text.bodyMedium),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              _Stat(value: '$streak', label: 'Day streak', icon: Icons.local_fire_department_rounded, color: AppColors.warning),
              _Stat(value: formatMinutes(today), label: 'Today', icon: Icons.timer_rounded, color: AppColors.teal),
              _Stat(
                value: formatMinutes(profile.dailyTargetMinutes),
                label: 'Daily goal',
                icon: Icons.flag_rounded,
                color: AppColors.pink,
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.push('/profile/edit'),
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Edit profile'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.icon, required this.color});

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          IconBadge(icon, color: color, size: 40),
          const SizedBox(height: 6),
          Text(value, style: context.text.titleMedium),
          Text(label, style: context.text.labelSmall?.copyWith(color: context.muted)),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: children),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: IconBadge(icon, color: color, size: 40),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runAction(context, () => changePassword(_password.text), success: 'Password changed');
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final eye = IconButton(
      icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
      onPressed: () => setState(() => _hide = !_hide),
    );
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Change password', style: context.text.titleLarge),
          const SizedBox(height: 16),
          TextFormField(
            controller: _password,
            obscureText: _hide,
            decoration: InputDecoration(
              labelText: 'New password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: eye,
            ),
            validator: (v) => (v ?? '').length < 6 ? 'At least 6 characters' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirm,
            obscureText: _hide,
            decoration: const InputDecoration(
              labelText: 'Confirm password',
              prefixIcon: Icon(Icons.lock_outline_rounded),
            ),
            validator: (v) => v != _password.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 20),
          BusyButton(label: 'Update password', onPressed: _save),
        ],
      ),
    );
  }
}

Future<void> _signOut(BuildContext context) async {
  if (AuthService.isGuest) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out of guest account?'),
        content: const Text('A guest account cannot be opened again. Link Google or add an email first '
            'if you want to keep your notes and tasks.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
  }
  if (context.mounted) await runAction(context, AuthService.signOut);
}

/// Shown only to guests: keep your data by linking Google or an email.
class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    return GradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('You are using a guest account', style: context.text.titleMedium?.copyWith(color: Colors.white)),
          const SizedBox(height: 4),
          const Text(
            'Save your account so your notes and tasks are safe on any phone.',
            style: TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF12263A),
                    minimumSize: const Size(0, 46),
                  ),
                  onPressed: () => runAction(context, AuthService.linkGoogle),
                  icon: Image.asset('assets/images/google.png', width: 18, height: 18),
                  label: const Text('Link Google'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70),
                    minimumSize: const Size(0, 46),
                  ),
                  onPressed: () => showAppSheet(context, const _LinkEmailSheet()),
                  icon: const Icon(Icons.mail_outline_rounded),
                  label: const Text('Add email'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LinkEmailSheet extends StatefulWidget {
  const _LinkEmailSheet();

  @override
  State<_LinkEmailSheet> createState() => _LinkEmailSheetState();
}

class _LinkEmailSheetState extends State<_LinkEmailSheet> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Save with email', style: context.text.titleLarge),
        const SizedBox(height: 6),
        Text(
          'We will send a confirmation link. After you open it, set a password from Profile.',
          style: TextStyle(color: context.muted),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
        ),
        const SizedBox(height: 18),
        BusyButton(
          label: 'Send link',
          onPressed: () async {
            final ok = await runAction(
              context,
              () => AuthService.linkEmail(_email.text.trim()),
              success: 'Check your inbox to confirm the email.',
            );
            if (ok && context.mounted) Navigator.pop(context);
          },
        ),
      ],
    );
  }
}
