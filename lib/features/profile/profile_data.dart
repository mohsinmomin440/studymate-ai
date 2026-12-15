import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase.dart';
import '../../models/models.dart';

/// The signed-in student's profile row.
class ProfileNotifier extends AsyncNotifier<Profile?> {
  static const _bucket = 'avatars';

  @override
  Future<Profile?> build() async {
    final id = ref.watch(userIdProvider);
    if (id == null) return null;
    final row = await db.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  Future<void> _update(Map<String, dynamic> values) async {
    final row = await db.from('profiles').update(values).eq('id', uid).select().single();
    state = AsyncData(Profile.fromMap(row));
  }

  Future<void> save({
    required String fullName,
    required String bio,
    required String college,
    required String course,
    required int? semester,
    required int dailyTargetMinutes,
    required int weeklyGoalHours,
  }) {
    return _update({
      'full_name': fullName.trim(),
      'bio': bio.trim(),
      'college': college.trim(),
      'course': course.trim(),
      'semester': semester,
      'daily_study_target_minutes': dailyTargetMinutes,
      'weekly_study_goal_hours': weeklyGoalHours,
    });
  }

  /// Uploads a new photo to `avatars/<uid>/...`, saves its link and
  /// deletes the old photo.
  Future<void> uploadAvatar(Uint8List bytes, String extension) async {
    final ext = extension.toLowerCase() == 'jpg' ? 'jpeg' : extension.toLowerCase();
    final storage = db.storage.from(_bucket);
    final old = await storage.list(path: uid);
    final path = '$uid/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext';

    await storage.uploadBinary(path, bytes, fileOptions: FileOptions(contentType: 'image/$ext'));
    // The bucket is private, so we store a long-lived signed link.
    final url = await storage.createSignedUrl(path, 60 * 60 * 24 * 365);
    await _update({'avatar_url': url});

    if (old.isNotEmpty) {
      await storage.remove([for (final f in old) '$uid/${f.name}']);
    }
  }

  Future<void> removeAvatar() async {
    final storage = db.storage.from(_bucket);
    final old = await storage.list(path: uid);
    await _update({'avatar_url': null});
    if (old.isNotEmpty) {
      await storage.remove([for (final f in old) '$uid/${f.name}']);
    }
  }
}

final profileProvider = AsyncNotifierProvider<ProfileNotifier, Profile?>(
  ProfileNotifier.new,
);

/// Changes the signed-in user's password.
Future<void> changePassword(String newPassword) async {
  await db.auth.updateUser(UserAttributes(password: newPassword));
}
