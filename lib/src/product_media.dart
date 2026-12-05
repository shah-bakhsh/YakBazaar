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
  Widget build(BuildContext context) => Center(
    child: Column(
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
    ),
  );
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
