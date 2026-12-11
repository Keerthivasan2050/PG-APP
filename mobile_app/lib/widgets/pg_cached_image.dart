import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

/// Shared memory-bounded property image widget that downsamples decoded
/// bitmaps to display dimensions and avoids infinite loading spinner loops.
class PgCachedImage extends StatelessWidget {
  final String imageUrl;
  final String fallbackAsset;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int decodeWidth;
  final Map<String, String>? httpHeaders;
  final Widget? placeholder;
  final Widget? errorWidget;

  const PgCachedImage({
    super.key,
    required this.imageUrl,
    this.fallbackAsset = 'assets/images/fallback_pg_1.jpg',
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.decodeWidth = 640,
    this.httpHeaders,
    this.placeholder,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    final safeDecodeWidth = decodeWidth.clamp(128, 1600);
    final fallback = errorWidget ??
        Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: fit,
          cacheWidth: safeDecodeWidth,
        );

    if (imageUrl.trim().isEmpty) {
      return fallback;
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      httpHeaders: httpHeaders,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: safeDecodeWidth,
      maxWidthDiskCache: safeDecodeWidth,
      fadeInDuration: const Duration(milliseconds: 160),
      fadeOutDuration: const Duration(milliseconds: 100),
      placeholder: (_, _) =>
          placeholder ??
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.primaryIndigo.withValues(alpha: 0.08),
            ),
            child: const Center(
              child: Icon(
                Icons.apartment_rounded,
                size: 28,
                color: AppColors.secondaryText,
              ),
            ),
          ),
      errorWidget: (_, _, _) => fallback,
    );
  }
}
