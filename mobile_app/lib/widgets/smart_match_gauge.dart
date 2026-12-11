import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../models/smart_match_model.dart';

class SmartMatchGauge extends StatelessWidget {
  final SmartMatchResult match;
  final double size;
  final bool showBreakdown;

  const SmartMatchGauge({
    super.key,
    required this.match,
    this.size = 96,
    this.showBreakdown = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.matchScoreColor(match.score);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: match.score / 100),
              duration: const Duration(milliseconds: 850),
              curve: Curves.easeOutCubic,
              builder: (context, val, _) {
                final displayPct = (val * 100).round();
                return SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: size,
                        height: size,
                        child: CircularProgressIndicator(
                          value: val,
                          strokeWidth: 9,
                          backgroundColor: color.withValues(alpha: 0.15),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                          strokeCap: StrokeCap.round,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$displayPct%',
                            style: TextStyle(
                              fontSize: size * 0.24,
                              fontWeight: FontWeight.w800,
                              color: color,
                            ),
                          ),
                          Text(
                            'Match',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      match.label,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Rule-based weighted compatibility across budget, location, room type, food, sharing & amenities.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (showBreakdown && match.breakdown.isNotEmpty) ...[
          const SizedBox(height: 16),
          ...match.breakdown.entries.map((entry) {
            final item = entry.value;
            final ratio = item.maxPoints > 0
                ? (item.points / item.maxPoints).clamp(0.0, 1.0)
                : 0.0;
            final label = _formatKey(entry.key);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${item.points}/${item.maxPoints} pts',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: item.matched
                              ? AppColors.emeraldGreen
                              : AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      backgroundColor: color.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        item.matched ? AppColors.emeraldGreen : AppColors.goldenAmber,
                      ),
                    ),
                  ),
                  if (item.explanation.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      item.explanation,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  String _formatKey(String key) {
    switch (key) {
      case 'budget':
        return 'Budget Match (30%)';
      case 'location':
        return 'Location Match (25%)';
      case 'roomType':
        return 'Room Type Match (15%)';
      case 'food':
        return 'Food Availability (10%)';
      case 'sharing':
        return 'Sharing Match (10%)';
      case 'amenities':
        return 'Amenities Match (10%)';
      default:
        return key;
    }
  }
}
