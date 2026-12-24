import 'package:flutter/material.dart';

import '../../core/config/app_theme.dart';

/// Logo EstoraCI : une pastille émeraude portant un repère de parcelle
/// (borne dorée), suivie du nom de la marque.
class EstoraLogo extends StatelessWidget {
  const EstoraLogo({super.key, this.size = 56, this.showName = true});

  /// Côté de la pastille, en pixels logiques.
  final double size;

  /// Affiche « EstoraCI » sous la pastille.
  final bool showName;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Icon(
            Icons.location_on_rounded,
            color: AppColors.accentLight,
            size: size * 0.56,
          ),
        ),
        if (showName) ...[
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              text: 'Estora',
              style: AppTheme.display(size: size * 0.42, weight: FontWeight.w700),
              children: const [
                TextSpan(
                  text: 'CI',
                  style: TextStyle(color: AppColors.accentText),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
