import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:io' as io;

/// Cross-platform safe image rendering widget for Web and Desktop.
class SafeImage extends StatelessWidget {
  const SafeImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackWidget,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallbackWidget;

  @override
  Widget build(BuildContext context) {
    final trimmedPath = path.trim();
    if (trimmedPath.isEmpty) {
      return fallbackWidget ?? const Icon(Icons.image_not_supported);
    }

    // 1. Data URI / Base64 image
    if (trimmedPath.startsWith('data:image')) {
      try {
        final base64Data = trimmedPath.split(',').last;
        final bytes = base64Decode(base64Data);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) =>
              fallbackWidget ?? const Icon(Icons.broken_image),
        );
      } catch (_) {
        return fallbackWidget ?? const Icon(Icons.broken_image);
      }
    }

    // 2. Network URL
    if (trimmedPath.startsWith('http://') || trimmedPath.startsWith('https://')) {
      return Image.network(
        trimmedPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) =>
            fallbackWidget ?? const Icon(Icons.broken_image),
      );
    }

    // 3. Asset
    if (trimmedPath.startsWith('assets/')) {
      return Image.asset(
        trimmedPath,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) =>
            fallbackWidget ?? const Icon(Icons.broken_image),
      );
    }

    // 4. Local File (Desktop / Mobile)
    if (!kIsWeb) {
      try {
        final file = io.File(trimmedPath);
        if (file.existsSync()) {
          return Image.file(
            file,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, _, _) =>
                fallbackWidget ?? const Icon(Icons.broken_image),
          );
        }
      } catch (_) {
        return fallbackWidget ?? const Icon(Icons.broken_image);
      }
    }

    return fallbackWidget ?? const Icon(Icons.image_not_supported);
  }
}
