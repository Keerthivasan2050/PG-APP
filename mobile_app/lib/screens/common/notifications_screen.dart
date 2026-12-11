import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../providers/pg_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/daily_quote_banner.dart';
import '../../widgets/empty_state_view.dart';
import 'pg_details_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        context.read<PgProvider>().loadNotifications();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pgProv = context.watch<PgProvider>();
    final items = pgProv.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Centre'),
        actions: [
          IconButton(
            tooltip: 'Test Daily Quote Notification',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () async {
              await NotificationService.instance.showInstantNotification(
                title: 'PG App • Morning Motivation',
                body: pgProv.dailyQuote.quote,
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Triggered local quote notification!'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => pgProv.loadNotifications(),
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            DailyQuoteBanner(quote: pgProv.dailyQuote),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.alarm, color: AppColors.primaryIndigo),
                title: const Text('Daily Quote Schedule'),
                subtitle: const Text(
                    'Scheduled locally at 8:00 AM every day (device local timezone)'),
                trailing: Icon(
                  NotificationService.instance.isFcmAvailable
                      ? Icons.cloud_done
                      : Icons.cloud_queue,
                  color: NotificationService.instance.isFcmAvailable
                      ? AppColors.emeraldGreen
                      : AppColors.goldenAmber,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Recent Alerts',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 28),
                child: EmptyStateView(
                  icon: Icons.notifications_none_rounded,
                  title: 'No push alerts yet',
                  subtitle:
                      'When PG owners publish new accommodations, alerts will appear here.',
                ),
              )
            else
              ...items.map((n) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.primaryIndigo.withValues(alpha: 0.14),
                      child: const Icon(Icons.apartment,
                          color: AppColors.primaryIndigo),
                    ),
                    title: Text(
                      n.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(n.body),
                    trailing: n.pgId != null
                        ? const Icon(Icons.chevron_right)
                        : null,
                    onTap: n.pgId == null
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PgDetailsScreen(pgId: n.pgId!),
                              ),
                            );
                          },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
