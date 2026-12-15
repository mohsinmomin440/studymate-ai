import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/models.dart';

/// Round profile photo with a gradient ring. Shows the first letter of the
/// name when there is no photo (or it fails to load).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.profile, this.size = 48, this.ring = true});

  final Profile? profile;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final url = profile?.avatarUrl;
    final initials = DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.gradient),
      child: Center(
        child: Text(
          profile?.initial ?? '?',
          style: TextStyle(color: Colors.white, fontSize: size * 0.4, fontWeight: FontWeight.w800),
        ),
      ),
    );

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring ? size * 0.04 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: ring ? const SweepGradient(colors: [AppColors.lime, AppColors.primary, AppColors.teal, AppColors.lime]) : null,
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: 0.30), blurRadius: size * 0.25),
        ],
      ),
      child: ClipOval(
        child: url == null
            ? initials
            : Image.network(
                url,
                fit: BoxFit.cover,
                // Decode at the size shown, not the full camera photo size.
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => initials,
                loadingBuilder: (_, child, progress) => progress == null ? child : initials,
              ),
      ),
    );
  }
}
