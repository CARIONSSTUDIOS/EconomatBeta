import 'package:economat/api/photo_cache.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// Initials, with the account's photo on top once it's loaded.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.userId, required this.photoEtag, required this.initials, this.size = 32});
  final int userId;

  /// Empty = no photo. A new value means a new photo.
  final String photoEtag;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(children: [
        Container(
          decoration: BoxDecoration(color: kInk, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text(initials,
              style: TextStyle(color: kOnInk, fontSize: size * 0.38, fontWeight: FontWeight.w600)),
        ),
        if (photoEtag.isNotEmpty)
          FutureBuilder(
            key: ValueKey('$userId:$photoEtag'),
            initialData: PhotoCache.peek(userId, photoEtag),
            future: PhotoCache.load(userId, photoEtag),
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (bytes == null) return const SizedBox.shrink();
              return ClipOval(
                // gaplessPlayback: no blink when the avatar is rebuilt (hover, refresh).
                child: Image.memory(
                  bytes,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              );
            },
          ),
      ]),
    );
  }
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}