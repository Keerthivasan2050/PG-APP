import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/owner_provider.dart';
import '../providers/pg_provider.dart';
import '../screens/auth/role_selection_screen.dart';

void showAboutPgAppDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.apartment_rounded, color: AppColors.primaryIndigo),
          SizedBox(width: 8),
          Text('About PG App'),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PG App — Find your perfect place to stay',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          Text('Developed for ${AppConfig.companyName}.'),
          SizedBox(height: 10),
          Text(
            'Help & Support:\n'
            '• Discover verified PG accommodations and public OpenStreetMap listings across Tamil Nadu.\n'
            '• Always inspect rooms and verify owner identity before paying an advance.\n'
            '• Use "Report Listing Issue" on any property page if details look inaccurate.',
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

Future<void> confirmAndDeleteAccount(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final isOwner = auth.isOwner;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete Account Permanently?'),
      content: Text(
        isOwner
            ? 'This will permanently delete your PG Owner account, all published PG properties, and uploaded property records. This cannot be undone.'
            : 'This will permanently delete your PG App account, saved favourites, and notification history. This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.coralPink),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete Account'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;
  final pgProv = context.read<PgProvider>();
  final ownerProv = context.read<OwnerProvider>();
  final ok = await auth.deleteAccount();
  if (!context.mounted) return;

  if (ok) {
    await pgProv.clearSessionData();
    ownerProv.clearSessionData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Account deleted successfully.'),
        backgroundColor: AppColors.emeraldGreen,
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (_) => false,
    );
  } else if (auth.error != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(auth.error!),
        backgroundColor: AppColors.coralPink,
      ),
    );
  }
}

Future<void> performAppLogout(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final pgProv = context.read<PgProvider>();
  final ownerProv = context.read<OwnerProvider>();
  await auth.logout();
  await pgProv.clearSessionData();
  ownerProv.clearSessionData();
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
    (_) => false,
  );
}
