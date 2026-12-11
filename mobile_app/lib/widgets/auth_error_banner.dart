import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

class AuthErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  final EdgeInsetsGeometry margin;

  const AuthErrorBanner({
    super.key,
    required this.message,
    required this.onDismiss,
    this.margin = const EdgeInsets.only(bottom: 16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.coralPink.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.coralPink.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.coralPink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.coralPink,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Dismiss error',
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            icon: const Icon(Icons.close, size: 18, color: AppColors.coralPink),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}
