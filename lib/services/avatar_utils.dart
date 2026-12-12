import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

const String kDefaultAvatarUrl =
    'https://cdn-icons-png.flaticon.com/512/4140/4140048.png';

/// Poza de profil poate fi un link (URL) sau o imagine salvată direct în
/// Firestore sub formă de text Base64 ("data:image/...;base64,...").
bool isDataImage(String url) => url.startsWith('data:image');

ImageProvider avatarImageProvider(String url) {
  if (isDataImage(url)) {
    try {
      final Uint8List bytes = base64Decode(url.substring(url.indexOf(',') + 1));
      return MemoryImage(bytes);
    } catch (_) {
      // Imagine coruptă: folosim avatarul implicit.
      return const NetworkImage(kDefaultAvatarUrl);
    }
  }
  return NetworkImage(url);
}
