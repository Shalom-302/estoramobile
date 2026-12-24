import 'package:flutter/material.dart';

import 'property_illustration.dart';

/// Visionneuse plein écran des photos d'un bien.
///
/// - balayage horizontal d'une photo à l'autre, avec indicateur « n / total » ;
/// - zoom par pincement (jusqu'à ×4) ou double appui ;
/// - tant qu'une photo est zoomée, le balayage est suspendu : le doigt
///   déplace la photo au lieu de changer de page.
///
/// Les sources sont des URL réseau ou des chemins d'assets (voir
/// [propertyPhotoProvider]).
class PhotoViewerScreen extends StatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.photos,
    required this.title,
    this.initialIndex = 0,
  });

  final List<String> photos;

  /// Titre du bien, lu par les lecteurs d'écran.
  final String title;
  final int initialIndex;

  /// Ouvre la visionneuse et renvoie l'index de la dernière photo vue, pour
  /// que la galerie d'origine s'y replace.
  static Future<int?> open(
    BuildContext context, {
    required List<String> photos,
    required String title,
    int initialIndex = 0,
  }) {
    return Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        fullscreenDialog: true,
        builder: (_) => PhotoViewerScreen(
          photos: photos,
          title: title,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);
  late int _page = widget.initialIndex;
  bool _zoomed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.photos.length;

    return PopScope<int>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_page);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              physics: _zoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              itemCount: total,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, index) => _ZoomablePhoto(
                source: widget.photos[index],
                semanticLabel:
                    'Photo ${index + 1} sur $total : ${widget.title}',
                onZoomChanged: (zoomed) {
                  if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
                },
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(_page),
                        tooltip: 'Fermer',
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          minimumSize: const Size(48, 48),
                        ),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${_page + 1} / $total',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une photo zoomable (pincement ou double appui).
class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    required this.source,
    required this.semanticLabel,
    required this.onZoomChanged,
  });

  final String source;
  final String semanticLabel;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  static const double _doubleTapScale = 2.5;

  final _transform = TransformationController();
  Offset _doubleTapPosition = Offset.zero;

  bool get _isZoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_isZoomed) {
      _transform.value = Matrix4.identity();
    } else {
      // Zoome autour du point touché.
      final p = _doubleTapPosition;
      _transform.value = Matrix4.identity()
        ..translate(
          -p.dx * (_doubleTapScale - 1),
          -p.dy * (_doubleTapScale - 1),
        )
        ..scale(_doubleTapScale);
    }
    widget.onZoomChanged(_isZoomed);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _doubleTapPosition = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 4,
        onInteractionEnd: (_) => widget.onZoomChanged(_isZoomed),
        child: Semantics(
          image: true,
          label: widget.semanticLabel,
          child: Image(
            image: propertyPhotoProvider(widget.source),
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
            errorBuilder: (_, __, ___) => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Cette photo n\'a pas pu être chargée.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
