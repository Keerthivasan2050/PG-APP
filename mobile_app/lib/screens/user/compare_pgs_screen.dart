import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/pg_cached_image.dart';

class ComparePgsScreen extends StatefulWidget {
  const ComparePgsScreen({super.key});

  @override
  State<ComparePgsScreen> createState() => _ComparePgsScreenState();
}

class _ComparePgsScreenState extends State<ComparePgsScreen> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<PgProvider>().runComparison();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pgProv = context.watch<PgProvider>();
    final items = pgProv.comparisonData;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare PG Hostels'),
        actions: [
          if (pgProv.compareIds.isNotEmpty)
            TextButton(
              onPressed: () {
                pgProv.clearCompare();
                Navigator.pop(context);
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyStateView(
                  icon: Icons.error_outline,
                  title: 'Comparison failed',
                  subtitle: _error!,
                  actionLabel: 'Retry',
                  onAction: _load,
                )
              : items.length < 2
                  ? const EmptyStateView(
                      icon: Icons.compare_arrows,
                      title: 'Select at least 2 PGs',
                      subtitle:
                          'Use the Compare button on any two PG cards to compare them side by side.',
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowHeight: 112,
                          dataRowMinHeight: 54,
                          dataRowMaxHeight: 82,
                          columnSpacing: 22,
                          border: TableBorder.all(
                            color: Colors.grey.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          columns: [
                            const DataColumn(
                              label: SizedBox(
                                width: 115,
                                child: Text(
                                  'Feature',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                            ...items.map((item) {
                              final photoUrl = item['photoUrl'] as String? ?? '';
                              return DataColumn(
                                label: SizedBox(
                                  width: 155,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: PgCachedImage(
                                          imageUrl: photoUrl,
                                          width: 130,
                                          height: 54,
                                          decodeWidth: 320,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        item['pgName'] as String? ?? '',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                          rows: [
                            _row('Rent Range', items,
                                (m) => '₹${m['minRent']} – ₹${m['maxRent']}'),
                            _row('Location', items,
                                (m) => (m['locality'] as String?) ?? '-'),
                            _row('Category', items,
                                (m) => (m['genderCategory'] as String?) ?? '-'),
                            _row(
                              'Sharing Types',
                              items,
                              (m) => ((m['sharingTypes'] as List?) ?? []).join(', '),
                            ),
                            _row(
                              'Room Type',
                              items,
                              (m) => ((m['roomTypes'] as List?) ?? []).join(' & '),
                            ),
                            _boolRow('Food', items,
                                (m) => m['foodAvailable'] == true),
                            _boolRow(
                              'Wi-Fi',
                              items,
                              (m) => (m['amenities']?['wifi'] == true),
                            ),
                            _boolRow(
                              'Washing Machine',
                              items,
                              (m) => (m['amenities']?['washingMachine'] == true),
                            ),
                            _boolRow(
                              'Parking',
                              items,
                              (m) => (m['amenities']?['parking'] == true),
                            ),
                            _row(
                              'Other Facilities',
                              items,
                              (m) => ((m['amenityTags'] as List?) ?? [])
                                  .take(4)
                                  .join(', '),
                            ),
                            _row(
                              'Distance',
                              items,
                              (m) => m['distanceKm'] != null
                                  ? '${(m['distanceKm'] as num).toStringAsFixed(1)} km'
                                  : 'N/A',
                            ),
                          ],
                        ),
                      ),
                    ),
    );
  }

  DataRow _row(
    String label,
    List<Map<String, dynamic>> items,
    String Function(Map<String, dynamic>) mapper,
  ) {
    return DataRow(
      cells: [
        DataCell(Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
        ...items.map((item) => DataCell(
              SizedBox(
                width: 155,
                child: Text(
                  mapper(item),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )),
      ],
    );
  }

  DataRow _boolRow(
    String label,
    List<Map<String, dynamic>> items,
    bool Function(Map<String, dynamic>) mapper,
  ) {
    return DataRow(
      cells: [
        DataCell(Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
        ...items.map((item) {
          final yes = mapper(item);
          return DataCell(
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  yes ? Icons.check_circle : Icons.cancel,
                  color: yes ? AppColors.emeraldGreen : AppColors.coralPink,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(yes ? 'Yes' : 'No'),
              ],
            ),
          );
        }),
      ],
    );
  }
}
