import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class UserAvatar extends StatelessWidget {
  final String? base64Picture;
  final String name;
  final double radius;

  const UserAvatar({
    super.key,
    this.base64Picture,
    required this.name,
    this.radius = 28,
  });

  Uint8List? _decode() {
    final raw = base64Picture;
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0]).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.graphite,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      onBackgroundImageError: bytes == null ? null : (_, __) {},
      child: bytes == null
          ? Text(
              _initials,
              style: TextStyle(
                color: AppColors.amber,
                fontSize: radius * 0.6,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}
