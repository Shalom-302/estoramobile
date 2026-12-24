import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/entities/property.dart';

/// Vrai si [source] désigne une image EMBARQUÉE dans l'application
/// (photos du mode démonstration) plutôt qu'une URL.
bool isAssetPhoto(String source) => source.startsWith('assets/');

/// Source d'image d'une photo de bien : asset embarqué ou URL réseau.
///
/// Point d'entrée UNIQUE pour toutes les photos de biens : la carte, la
/// galerie et la visionneuse plein écran passent par ici.
ImageProvider propertyPhotoProvider(String source) => isAssetPhoto(source)
    ? AssetImage(source)
    : NetworkImage(source) as ImageProvider;

/// Visuel d'un bien.
///
/// - Si le bien possède une vraie photo ([photoUrl] : URL du serveur, ou
///   chemin d'asset en mode démonstration), on l'affiche. Pendant le
///   chargement, et si elle est indisponible (réseau, lien cassé), on
///   montre l'illustration : jamais de case vide ni d'icône d'erreur.
/// - Sinon, on DESSINE une illustration avec un [CustomPainter] : ciel,
///   sol, palmier, puis une parcelle bornée (terrain) ou une maison.
class PropertyIllustration extends StatelessWidget {
  const PropertyIllustration({
    super.key,
    required this.kind,
    required this.seed,
    this.photoUrl,
    this.semanticLabel,
    this.fit = BoxFit.cover,
  });

  final PropertyKind kind;

  /// Fait varier la palette d'un bien à l'autre (ex. `id.hashCode`).
  final int seed;

  /// URL réseau ou chemin d'asset (`assets/…`).
  final String? photoUrl;
  final String? semanticLabel;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final painted = CustomPaint(
      painter: _PropertyPainter(kind: kind, seed: seed),
      child: const SizedBox.expand(),
    );

    return Semantics(
      image: true,
      label: semanticLabel,
      child: photoUrl == null
          ? painted
          : Image(
              image: propertyPhotoProvider(photoUrl!),
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              // Apparition en fondu une fois la photo décodée ; d'ici là,
              // l'illustration sert de fond d'attente.
              frameBuilder: (_, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded) return child;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    painted,
                    AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 250),
                      child: child,
                    ),
                  ],
                );
              },
              // Photo indisponible (réseau, lien cassé) : on retombe sur
              // l'illustration plutôt que d'afficher une icône d'erreur.
              errorBuilder: (_, __, ___) => painted,
            ),
    );
  }
}

class _PropertyPainter extends CustomPainter {
  _PropertyPainter({required this.kind, required this.seed});

  final PropertyKind kind;
  final int seed;

  /// Couples (ciel, sol) : lagune, savane, verdure…
  static const _palettes = [
    (Color(0xFFCFE6EE), Color(0xFF3F8F5F)),
    (Color(0xFFD9E8F2), Color(0xFF4F9A6A)),
    (Color(0xFFBFE3EA), Color(0xFFD9C48A)),
    (Color(0xFFD6E9E0), Color(0xFF3F8F5F)),
    (Color(0xFFE3EAD2), Color(0xFF6C9A4A)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final (sky, ground) = _palettes[seed.abs() % _palettes.length];

    // Ciel.
    canvas.drawRect(Offset.zero & size, Paint()..color = sky);

    // Soleil.
    canvas.drawCircle(
      Offset(w * 0.85, h * 0.26),
      h * 0.11,
      Paint()..color = const Color(0xFFF2C14E),
    );

    // Sol : une colline douce.
    final hill = Path()
      ..moveTo(0, h * 0.66)
      ..quadraticBezierTo(w * 0.25, h * 0.54, w * 0.5, h * 0.62)
      ..quadraticBezierTo(w * 0.75, h * 0.69, w, h * 0.57)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill, Paint()..color = ground);

    _paintPalm(canvas, Offset(w * 0.12, h * 0.75), h * 0.36);

    if (kind == PropertyKind.terrain) {
      _paintParcel(canvas, w, h);
    } else {
      _paintHouse(canvas, w, h);
    }
  }

  void _paintPalm(Canvas canvas, Offset base, double height) {
    final trunk = Paint()
      ..color = const Color(0xFF5A4630)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final top = base.translate(0, -height);
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(base.dx + 6, base.dy - height / 2, top.dx, top.dy),
      trunk,
    );

    final leaf = Paint()
      ..color = AppColors.primaryDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (dx, dy) in const [(-30.0, 2.0), (30.0, 2.0), (-24.0, -14.0), (24.0, -14.0)]) {
      canvas.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(
            top.dx + dx * 0.55,
            top.dy + dy - 12,
            top.dx + dx,
            top.dy + dy,
          ),
        leaf,
      );
    }
  }

  /// Parcelle vue en perspective : contour en pointillés + 4 bornes dorées.
  void _paintParcel(Canvas canvas, double w, double h) {
    final corners = [
      Offset(w * 0.26, h * 0.87),
      Offset(w * 0.48, h * 0.68),
      Offset(w * 0.84, h * 0.73),
      Offset(w * 0.68, h * 0.95),
    ];
    final outline = Path()..addPolygon(corners, true);

    canvas.drawPath(outline, Paint()..color = Colors.white.withValues(alpha: 0.16));

    final dashed = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final ui.PathMetric metric in outline.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 7), dashed);
        distance += 12;
      }
    }

    final marker = Paint()..color = AppColors.accentLight;
    for (final c in corners) {
      canvas.drawCircle(c, 4.5, marker);
    }
  }

  void _paintHouse(Canvas canvas, double w, double h) {
    final body = Rect.fromLTWH(w * 0.42, h * 0.44, w * 0.34, h * 0.38);
    canvas.drawRect(body, Paint()..color = Colors.white);

    // Toit.
    canvas.drawPath(
      Path()
        ..moveTo(body.left - w * 0.035, body.top + 2)
        ..lineTo(body.center.dx, body.top - h * 0.2)
        ..lineTo(body.right + w * 0.035, body.top + 2)
        ..close(),
      Paint()..color = const Color(0xFF8A3B1E),
    );

    // Porte.
    canvas.drawRect(
      Rect.fromLTWH(
        body.center.dx - w * 0.034,
        body.bottom - h * 0.23,
        w * 0.068,
        h * 0.23,
      ),
      Paint()..color = AppColors.primary,
    );

    // Fenêtres.
    final window = Paint()..color = const Color(0xFF9CC4D6);
    final ww = w * 0.066;
    final wh = h * 0.12;
    canvas.drawRect(
      Rect.fromLTWH(body.left + w * 0.035, body.top + h * 0.09, ww, wh),
      window,
    );
    canvas.drawRect(
      Rect.fromLTWH(body.right - w * 0.035 - ww, body.top + h * 0.09, ww, wh),
      window,
    );
  }

  @override
  bool shouldRepaint(_PropertyPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.seed != seed;
}
