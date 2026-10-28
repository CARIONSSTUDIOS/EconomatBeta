import 'dart:convert';
import 'dart:typed_data';

import 'package:economat/api/utils/url.dart';
import 'package:economat/theme.dart';
import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.photoUrl, required this.initials, this.size = 32});
  final String? photoUrl;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = photoUrl;
    final hasPhoto = photo != null && photo.isNotEmpty;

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
        if (hasPhoto) ClipOval(child: _PhotoImage(url: photo, size: size)),
      ]),
    );
  }
}

/// The server returns `photo_url` either as a data URL (the avatar crop
/// sent by the app: `data:image/...;base64,...`) or as a path
/// served by Django (`/media/...`). A data URL must NEVER be passed to
/// `Image.network`; this widget automatically selects the appropriate source based on what is received.
class _PhotoImage extends StatelessWidget {
  const _PhotoImage({required this.url, required this.size});
  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (url.startsWith('data:')) {
      final bytes = _decodeDataUrl(url);
      if (bytes == null) return const SizedBox.shrink();
      // gaplessPlayback: no blink when the avatar is rebuilt (hover, refresh).
      return Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }

    final safeUrl = safeMediaUrl(url);
    if (safeUrl == null) return const SizedBox.shrink(); // initials stay visible
    return Image.network(
      safeUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
      loadingBuilder: (context, child, progress) => progress == null ? child : const SizedBox.shrink(),
    );
  }

  /// Decoded once per URL: the same bytes instance makes Flutter reuse the
  /// decoded image instead of decoding the photo again on every rebuild.
  static final _cache = <String, Uint8List?>{};

  static Uint8List? _decodeDataUrl(String dataUrl) {
    // Only inline images (the avatars both apps produce).
    if (!dataUrl.startsWith('data:image/')) return null;
    return _cache.putIfAbsent(dataUrl, () {
      if (_cache.length > 50) _cache.clear();
      final commaIndex = dataUrl.indexOf(',');
      if (commaIndex == -1) return null;
      try {
        return base64Decode(dataUrl.substring(commaIndex + 1));
      } catch (_) {
        return null;
      }
    });
  }
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}