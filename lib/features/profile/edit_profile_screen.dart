import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/study_logic.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/models.dart';
import 'profile_data.dart';
import 'user_avatar.dart';

/// Full-page form: photo, personal info, college details and study goals.
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: AsyncView(
        value: profile,
        onRetry: () => ref.invalidate(profileProvider),
        builder: (p) => p == null
            ? const SizedBox.shrink()
            // The key rebuilds the form only when a different user is shown.
            : _EditForm(key: ValueKey(p.id), profile: p),
      ),
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({super.key, required this.profile});
  final Profile profile;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  static const _maxPhotoBytes = 5 * 1024 * 1024; // bucket limit: 5 MB

  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _bio = TextEditingController(text: widget.profile.bio);
  late final _college = TextEditingController(text: widget.profile.college);
  late final _course = TextEditingController(text: widget.profile.course);
  late int? _semester = widget.profile.semester;
  late double _daily = widget.profile.dailyTargetMinutes.clamp(15, 480).toDouble();
  late double _weekly = widget.profile.weeklyGoalHours.clamp(1, 80).toDouble();
  bool _uploading = false;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _college.dispose();
    _course.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await FilePicker.pickFile(type: FileType.image, compressionQuality: 70);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.length > _maxPhotoBytes) {
      showSnack(context, 'Photo must be smaller than 5 MB', error: true);
      return;
    }
    setState(() => _uploading = true);
    await runAction(
      context,
      () => ref.read(profileProvider.notifier).uploadAvatar(bytes, file.extension ?? 'jpeg'),
      success: 'Photo updated',
    );
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _removePhoto() async {
    setState(() => _uploading = true);
    await runAction(context, () => ref.read(profileProvider.notifier).removeAvatar(), success: 'Photo removed');
    if (mounted) setState(() => _uploading = false);
  }

  void _photoOptions() {
    final hasPhoto = ref.read(profileProvider).value?.avatarUrl != null;
    showAppSheet<void>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Profile photo', style: context.text.titleLarge),
          const SizedBox(height: 8),
          ListTile(
            leading: const IconBadge(Icons.photo_library_rounded, color: AppColors.primary, size: 40),
            title: const Text('Choose from gallery'),
            onTap: () {
              Navigator.pop(context);
              _pickPhoto();
            },
          ),
          if (hasPhoto)
            ListTile(
              leading: const IconBadge(Icons.delete_rounded, color: AppColors.danger, size: 40),
              title: const Text('Remove photo'),
              onTap: () {
                Navigator.pop(context);
                _removePhoto();
              },
            ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await runAction(
      context,
      () => ref.read(profileProvider.notifier).save(
            fullName: _name.text,
            bio: _bio.text,
            college: _college.text,
            course: _course.text,
            semester: _semester,
            dailyTargetMinutes: _daily.round(),
            weeklyGoalHours: _weekly.round(),
          ),
      success: 'Profile updated',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Watch so the avatar updates right after an upload.
    final profile = ref.watch(profileProvider).value ?? widget.profile;

    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          Center(
            child: GestureDetector(
              onTap: _uploading ? null : _photoOptions,
              child: Stack(
                children: [
                  UserAvatar(profile: profile, size: 116),
                  if (_uploading)
                    const Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                        child: Center(child: CircularProgressIndicator(color: Colors.white)),
                      ),
                    ),
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: AppColors.gradient,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _uploading ? null : _photoOptions,
              child: const Text('Change photo'),
            ),
          ),
          const SectionHeader('Personal info'),
          GlassCard(
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => (v?.trim().isEmpty ?? true) ? 'Enter your name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bio,
                  maxLines: 3,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Bio',
                    hintText: 'A line about you, e.g. "Future Flutter developer 🚀"',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('College details'),
          GlassCard(
            child: Column(
              children: [
                TextFormField(
                  controller: _college,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'College',
                    prefixIcon: Icon(Icons.account_balance_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _course,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Course',
                          hintText: 'BCA',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _semester,
                        decoration: const InputDecoration(labelText: 'Semester'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('—')),
                          for (var s = 1; s <= 10; s++) DropdownMenuItem(value: s, child: Text('Sem $s')),
                        ],
                        onChanged: (v) => setState(() => _semester = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SectionHeader('Study goals'),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _GoalLabel(icon: Icons.today_rounded, title: 'Daily goal', value: formatMinutes(_daily.round())),
                Slider(
                  value: _daily,
                  min: 15,
                  max: 480,
                  divisions: 31,
                  label: formatMinutes(_daily.round()),
                  onChanged: (v) => setState(() => _daily = v),
                ),
                _GoalLabel(icon: Icons.date_range_rounded, title: 'Weekly goal', value: '${_weekly.round()} h'),
                Slider(
                  value: _weekly,
                  min: 1,
                  max: 80,
                  divisions: 79,
                  label: '${_weekly.round()} h',
                  onChanged: (v) => setState(() => _weekly = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          BusyButton(label: 'Save changes', icon: Icons.check_rounded, onPressed: _save),
        ],
      ),
    );
  }
}

class _GoalLabel extends StatelessWidget {
  const _GoalLabel({required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: context.colors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(title, style: context.text.labelLarge)),
        Pill(value, color: context.colors.primary),
      ],
    );
  }
}
