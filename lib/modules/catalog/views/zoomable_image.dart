import 'package:flutter/material.dart';

/// Image avec effet de zoom qui suit le curseur au survol (hover) — pensé pour le web.
/// Le zoom s'active au clic et suit la position de la souris tant que l'utilisateur
/// reste sur l'image ; un nouveau clic désactive le zoom.
class ZoomableImage extends StatefulWidget {
  const ZoomableImage({
    Key? key,
    required this.imageUrl,
    this.height = 220,
    this.zoomScale = 2.2,
    this.borderRadius,
  }) : super(key: key);

  final String imageUrl;
  final double height;
  final double zoomScale;
  final BorderRadius? borderRadius;

  @override
  State<ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<ZoomableImage> {
  bool _zoomed = false;
  Alignment _focalPoint = Alignment.center;

  void _updateFocalPoint(Offset localPosition, Size size) {
    // Convertit la position locale (0..width / 0..height) en Alignment (-1..1)
    final dx = (localPosition.dx / size.width) * 2 - 1;
    final dy = (localPosition.dy / size.height) * 2 - 1;
    setState(() {
      _focalPoint = Alignment(dx.clamp(-1.0, 1.0), dy.clamp(-1.0, 1.0));
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: widget.borderRadius ?? BorderRadius.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);

          return MouseRegion(
            cursor: _zoomed
                ? SystemMouseCursors.zoomOut
                : SystemMouseCursors.zoomIn,
            onHover: (event) {
              if (_zoomed) {
                _updateFocalPoint(event.localPosition, size);
              }
            },
            child: GestureDetector(
              onTapDown: (details) {
                if (!_zoomed) {
                  _updateFocalPoint(details.localPosition, size);
                }
                setState(() => _zoomed = !_zoomed);
              },
              child: SizedBox(
                width: double.infinity,
                height: widget.height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedScale(
                      scale: _zoomed ? widget.zoomScale : 1.0,
                      duration: const Duration(milliseconds: 200),
                      alignment: _focalPoint,
                      child: Image.network(
                        widget.imageUrl,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFEEF1F8),
                          child: const Center(
                            child: Icon(Icons.inventory_2_outlined,
                                color: Color(0xFF0D1B3E), size: 64),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _zoomed
                                  ? Icons.zoom_out
                                  : Icons.zoom_in,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _zoomed ? 'Dézoomer' : 'Zoomer',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}