import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../constants/app_colors.dart';
import '../providers/theme_provider.dart';
import '../services/api_client.dart';
import '../services/pg_service.dart';

class ServerConfigDialog extends StatefulWidget {
  const ServerConfigDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => const ServerConfigDialog(),
    );
    return res == true;
  }

  @override
  State<ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends State<ServerConfigDialog> {
  late final TextEditingController _urlCtrl;
  bool _testing = false;
  bool _saving = false;
  BackendHealthResult? _testResult;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: AppConfig.apiBaseUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _runConnectionTest() async {
    final err = AppConfig.validateApiUrl(_urlCtrl.text);
    if (err != null) {
      setState(() {
        _validationError = err;
        _testResult = null;
      });
      return;
    }

    setState(() {
      _validationError = null;
      _testing = true;
      _testResult = null;
    });

    final previousUrl = AppConfig.hasCustomApiOverride ? AppConfig.apiBaseUrl : null;
    try {
      AppConfig.setRuntimeApiUrl(_urlCtrl.text);
      final result = await PgService(ApiClient()).checkHealthDetailed();
      if (!mounted) return;
      setState(() {
        _testResult = result;
      });
    } finally {
      AppConfig.setRuntimeApiUrl(previousUrl);
      if (mounted) {
        setState(() => _testing = false);
      }
    }
  }

  Future<void> _saveSettings() async {
    final err = AppConfig.validateApiUrl(_urlCtrl.text);
    if (err != null) {
      setState(() {
        _validationError = err;
      });
      return;
    }

    setState(() {
      _validationError = null;
      _saving = true;
    });

    final themeProv = context.read<ThemeProvider>();
    await themeProv.setApiBaseUrl(_urlCtrl.text);

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.of(context).pop(true);
  }

  Future<void> _resetDefaults() async {
    final themeProv = context.read<ThemeProvider>();
    await themeProv.setApiBaseUrl(null);
    if (!mounted) return;
    setState(() {
      _urlCtrl.text = AppConfig.apiBaseUrl;
      _validationError = null;
      _testResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Server & Connectivity'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryIndigo.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Detected Runtime: ${AppConfig.platformLabel}\n'
                '• Windows Local: http://127.0.0.1:5050/api\n'
                '• Android Emulator: http://10.0.2.2:5050/api\n'
                '• Physical Device: http://<Laptop-LAN-IPv4>:5050/api\n'
                '• Production: https://<your-backend>/api',
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (kDebugMode) ...[
                  ActionChip(
                    label: const Text('Android Emulator'),
                    onPressed: () => setState(() {
                      _urlCtrl.text = 'http://10.0.2.2:5050/api';
                      _validationError = null;
                      _testResult = null;
                    }),
                  ),
                  ActionChip(
                    label: const Text('Windows Local'),
                    onPressed: () => setState(() {
                      _urlCtrl.text = 'http://127.0.0.1:5050/api';
                      _validationError = null;
                      _testResult = null;
                    }),
                  ),
                ],
                if (AppConfig.hasProductionDefault)
                  ActionChip(
                    label: const Text('Cloud HTTPS'),
                    onPressed: () => setState(() {
                      _urlCtrl.text = AppConfig.productionApiBaseUrl!;
                      _validationError = null;
                      _testResult = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              onChanged: (_) => setState(() => _validationError = null),
              decoration: InputDecoration(
                labelText: 'Backend API Base URL',
                hintText: 'http://10.0.2.2:5050/api',
                errorText: _validationError,
                prefixIcon: const Icon(Icons.link_rounded),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Diagnostics: ${AppConfig.appName} v${AppConfig.appVersion}\n'
                'Package: ${AppConfig.androidPackageName}\n'
                'Env: ${kDebugMode ? 'Debug' : 'Release'} (${AppConfig.platformLabel})',
                style: const TextStyle(fontSize: 11, height: 1.35),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _testing ? null : _runConnectionTest,
                icon: _testing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.network_check_rounded),
                label: Text(_testing ? 'Testing Connection...' : 'Test Connection'),
              ),
            ),
            if (_testResult != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (_testResult!.healthy
                          ? AppColors.emeraldGreen
                          : AppColors.coralPink)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (_testResult!.healthy
                            ? AppColors.emeraldGreen
                            : AppColors.coralPink)
                        .withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _testResult!.healthy
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          size: 18,
                          color: _testResult!.healthy
                              ? AppColors.emeraldGreen
                              : AppColors.coralPink,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _testResult!.healthy
                                ? 'Connected (${_testResult!.latencyMs} ms)'
                                : 'Connection Failed',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: _testResult!.healthy
                                  ? AppColors.emeraldGreen
                                  : AppColors.coralPink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _testResult!.healthy
                          ? '${_testResult!.service ?? 'PG App API'} • MongoDB: ${_testResult!.databaseState ?? 'connected'}'
                          : (_testResult!.errorMessage ?? 'Backend unreachable'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : _resetDefaults,
          child: const Text('Reset Default'),
        ),
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _saveSettings,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
