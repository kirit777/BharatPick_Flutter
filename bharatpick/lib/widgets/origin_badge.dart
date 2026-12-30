import 'package:flutter/material.dart';
import '../core/localization/app_localizations.dart';
import '../core/theme/app_colors.dart';
import '../models/product_model.dart';

class OriginBadge extends StatelessWidget {
  final OriginStatus status;
  final String? originPlace;
  final bool compact;

  const OriginBadge({
    super.key,
    required this.status,
    this.originPlace,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon, String baseText) = switch (status) {
      OriginStatus.madeInIndia => (
          AppColors.indiaGreenPill,
          AppColors.indiaGreenDeep,
          Icons.verified_rounded,
          context.tr('made_in_india'),
        ),
      OriginStatus.imported => (
          AppColors.importedBg,
          AppColors.importedRed,
          Icons.public_rounded,
          context.tr('imported'),
        ),
      OriginStatus.unknown => (
          AppColors.neutralBadgeBg,
          AppColors.neutralBadgeText,
          Icons.help_outline_rounded,
          context.tr('origin_unverified'),
        ),
    };

    final cleanPlace = (originPlace ?? '').trim();
    final showPlace = !compact &&
        cleanPlace.isNotEmpty &&
        cleanPlace.toLowerCase() != 'india' &&
        cleanPlace.toLowerCase() != 'not specified on label' &&
        cleanPlace.length <= 22;

    final label = showPlace ? '$baseText · $cleanPlace' : baseText;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 12 : 13, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 11 : 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
                letterSpacing: -0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
