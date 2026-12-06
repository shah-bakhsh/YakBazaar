import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'brand.dart';

/// Displays only an actual merchant-uploaded image, never a fictitious
/// product image. Incomplete listings receive a consistent branded fallback.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    this.url,
    this.borderRadius = 18,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url?.trim() ?? '');
    final valid = uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: ColoredBox(
        color: const Color(0xFFFFF0E4),
        child: valid
            ? Image.network(
                uri.toString(),
                fit: fit,
                width: double.infinity,
                height: double.infinity,
                semanticLabel: 'Merchant product photograph',
                errorBuilder: (context, error, stackTrace) =>
                    const _PhotoFallback(),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const _PhotoFallback();
                },
              )
            : const _PhotoFallback(),
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback();

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, bounds) {
    final labelHeight = MediaQuery.textScalerOf(context).scale(14);
    if (bounds.maxWidth < 100 || bounds.maxHeight < 52 + labelHeight * 2) {
      return const Center(child: FittedBox(child: Icon(
        Icons.inventory_2_outlined, size: 26, color: Palette.red,
        semanticLabel: 'Product photo unavailable',
      )));
    }
    return Center(child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.inventory_2_outlined,
          color: Palette.red, size: 36),
        const SizedBox(height: 8),
        Text('Photo coming soon',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Palette.red, fontWeight: FontWeight.w700),
          textAlign: TextAlign.center),
      ],
    ));
  });
}

/// Inspect signatures rather than trusting a browser-supplied file extension.
/// A resized camera picture may have a new format and filename mismatch.
String? detectProductPhotoMime(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 && bytes[1] == 0x50 &&
      bytes[2] == 0x4E && bytes[3] == 0x47 &&
      bytes[4] == 0x0D && bytes[5] == 0x0A &&
      bytes[6] == 0x1A && bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 && bytes[1] == 0x49 &&
      bytes[2] == 0x46 && bytes[3] == 0x46 &&
      bytes[8] == 0x57 && bytes[9] == 0x45 &&
      bytes[10] == 0x42 && bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

/// Deliberately strict: uploads must be genuine JPEG, PNG or WebP images.
String? productPhotoContentType(String filename) {
  final ext = filename.split('.').last.toLowerCase();
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    default:
      return null;
  }
}

String productPhotoExtension(String contentType) {
  switch (contentType) {
    case 'image/png':
      return 'png';
    case 'image/webp':
      return 'webp';
    default:
      return 'jpg';
  }
}

const int maxProductImageBytes = 4 * 1024 * 1024;
