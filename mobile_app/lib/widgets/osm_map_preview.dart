import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import 'pg_cached_image.dart';

class OsmMapPreview extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String title;
  final String subtitle;
  final VoidCallback onOpenExternalMaps;

  const OsmMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.title,
    required this.subtitle,
    required this.onOpenExternalMaps,
  });

  @override
  State<OsmMapPreview> createState() => _OsmMapPreviewState();
}

class _OsmMapPreviewState extends State<OsmMapPreview> {
  static const double _tileSize = 256.0;
  int _zoom = 15;
  final TransformationController _transformCtrl = TransformationController();
  Size? _lastViewportSize;

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  ({int centerX, int centerY, double pinX, double pinY}) _computeTileGeometry() {
    final n = math.pow(2.0, _zoom).toDouble();
    final xFloat = ((widget.longitude + 180.0) / 360.0) * n;
    final latClamped = widget.latitude.clamp(-85.0, 85.0);
    final latRad = latClamped * math.pi / 180.0;
    final yFloat =
        (1.0 - (math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi)) /
            2.0 *
            n;

    final centerX = xFloat.floor();
    final centerY = yFloat.floor();
    final fracX = xFloat - centerX;
    final fracY = yFloat - centerY;

    return (
      centerX: centerX,
      centerY: centerY,
      pinX: (1.0 + fracX) * _tileSize,
      pinY: (1.0 + fracY) * _tileSize,
    );
  }

  void _centerMap(Size viewport) {
    final geom = _computeTileGeometry();
    final dx = viewport.width / 2 - geom.pinX;
    final dy = viewport.height / 2 - geom.pinY;
    _transformCtrl.value = Matrix4.translationValues(dx, dy, 0.0);
  }

  void _changeZoom(int delta) {
    final next = (_zoom + delta).clamp(12, 17);
    if (next == _zoom) return;
    setState(() => _zoom = next);
    if (_lastViewportSize != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _lastViewportSize != null) {
          _centerMap(_lastViewportSize!);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final geom = _computeTileGeometry();
    final maxTile = (1 << _zoom);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 230,
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFCBD5E1)),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewport = Size(constraints.maxWidth, constraints.maxHeight);
            if (_lastViewportSize != viewport) {
              _lastViewportSize = viewport;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _centerMap(viewport);
              });
            }

            return Stack(
              children: [
                InteractiveViewer(
                  transformationController: _transformCtrl,
                  constrained: false,
                  boundaryMargin: const EdgeInsets.all(180),
                  minScale: 0.75,
                  maxScale: 2.2,
                  child: SizedBox(
                    width: _tileSize * 3,
                    height: _tileSize * 3,
                    child: Stack(
                      children: [
                        for (int dy = -1; dy <= 1; dy++)
                          for (int dx = -1; dx <= 1; dx++)
                            Positioned(
                              left: (dx + 1) * _tileSize,
                              top: (dy + 1) * _tileSize,
                              width: _tileSize,
                              height: _tileSize,
                              child: _OsmTile(
                                z: _zoom,
                                x: ((geom.centerX + dx) % maxTile + maxTile) %
                                    maxTile,
                                y: (geom.centerY + dy).clamp(0, maxTile - 1),
                              ),
                            ),
                        Positioned(
                          left: geom.pinX - 20,
                          top: geom.pinY - 40,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0F172A),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  widget.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.location_on,
                                color: AppColors.coralPink,
                                size: 36,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Zoom and recenter controls
                Positioned(
                  top: 10,
                  right: 10,
                  child: Column(
                    children: [
                      _MapControlButton(
                        icon: Icons.add,
                        tooltip: 'Zoom in',
                        onTap: () => _changeZoom(1),
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.remove,
                        tooltip: 'Zoom out',
                        onTap: () => _changeZoom(-1),
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.center_focus_strong,
                        tooltip: 'Center pin',
                        onTap: () => _centerMap(viewport),
                      ),
                    ],
                  ),
                ),

                // OpenStreetMap attribution pill
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                // Open external Maps app
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: ElevatedButton.icon(
                    onPressed: widget.onOpenExternalMaps,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryIndigo,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    icon: const Icon(Icons.directions, size: 17),
                    label: const Text(
                      'Open Maps',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OsmTile extends StatelessWidget {
  final int z;
  final int x;
  final int y;

  const _OsmTile({required this.z, required this.x, required this.y});

  @override
  Widget build(BuildContext context) {
    final url = 'https://tile.openstreetmap.org/$z/$x/$y.png';
    return PgCachedImage(
      imageUrl: url,
      decodeWidth: 256,
      httpHeaders: const {
        'User-Agent': 'PGApp/1.0 (TamilNadu)',
      },
      fit: BoxFit.cover,
      placeholder: const ColoredBox(color: Color(0xFFE2E8F0)),
      errorWidget: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 0.5),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        padding: EdgeInsets.zero,
        iconSize: 18,
        color: const Color(0xFF0F172A),
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );
  }
}
