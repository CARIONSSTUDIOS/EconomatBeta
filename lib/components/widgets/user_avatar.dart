import 'package:economat/api/photo_cache.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

/// The web's avatar: a silhouette in a circle, with the account's photo on top
/// once it's loaded.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.userId, required this.photoEtag, this.size = 32});
  final int userId;

  /// Empty = no photo. A new value means a new photo.
  final String photoEtag;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(children: [
        Container(
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kLineStrong)),
          alignment: Alignment.center,
          child: Icon(Icons.person_outline, size: size * 0.6, color: kMuted),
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