import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _apiController;
  String _healthStatus = 'Unknown';
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    final api = context.read<ApiService>();
    _apiController = TextEditingController(text: api.baseUrl);
    AuthStorage.getCustomApiBaseUrl().then((saved) {
      if (saved != null && saved.isNotEmpty && mounted) {
        _apiController.text = saved;
        api.updateBaseUrl(saved);
      }
      _checkServerHealth();
    });
  }

  @override
  void dispose() {
    _apiController.dispose();
    super.dispose();
  }

  Future<void> _saveCustomUrl() async {
    final newUrl = _apiController.text.trim();
    if (newUrl.isEmpty) return;

    final api = context.read<ApiService>();
    api.updateBaseUrl(newUrl);
    await AuthStorage.setCustomApiBaseUrl(newUrl);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved custom API URL: ${api.baseUrl}'),
          backgroundColor: Colors.green,
        ),
      );
      _checkServerHealth();
    }
  }

  Future<void> _checkServerHealth() async {
    setState(() => _isChecking = true);
    try {
      final res = await context.read<ApiService>().getTuningStyles();
      setState(() {
        _healthStatus = res.isNotEmpty ? 'Connected & Healthy (200 OK)' : 'Online (Styles empty)';
        _isChecking = false;
      });
    } catch (e) {
      setState(() {
        _healthStatus = 'Unreachable (${e.toString().replaceAll("Exception: ", "")})';
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          const Text('API & Network Configuration', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          const Text(
            'Backend ASP.NET Core server endpoint. Use 10.0.2.2 for Android emulator or your LAN IP for physical testing.',
            style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _apiController,
            decoration: const InputDecoration(
              labelText: 'Backend Base API URL',
              prefixIcon: Icon(Icons.dns_outlined, color: TuneAITheme.accentCyan),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isChecking ? null : _checkServerHealth,
                  icon: _isChecking
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: TuneAITheme.accentCyan))
                      : const Icon(Icons.network_check, size: 18),
                  label: const Text('TEST HEALTH'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _saveCustomUrl,
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('SAVE & APPLY'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Status: $_healthStatus',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: _healthStatus.contains('Healthy') ? Colors.green : Colors.amber,
            ),
          ),
          const SizedBox(height: 28),

          const Text('Appearance & Theme', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              activeTrackColor: TuneAITheme.accentCyan,
              value: true,
              title: const Text('High-Contrast Dark Mode', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text('Optimized for automotive renders and OLED displays', style: TextStyle(fontSize: 12)),
              onChanged: (_) {}, // Permanent dark theme
            ),
          ),
          const SizedBox(height: 20),

          const Text('Storage & Cache', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.cleaning_services_outlined, color: TuneAITheme.accentCyan),
              title: const Text('Clear Image Cache', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              subtitle: const Text('Free up temporary image memory on your phone', style: TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, color: TuneAITheme.textSecondary),
              onTap: () {
                PaintingBinding.instance.imageCache.clear();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Image cache cleared successfully!'), backgroundColor: TuneAITheme.surfaceElevated),
                );
              },
            ),
          ),
          const SizedBox(height: 28),

          const Center(
            child: Text(
              '${TuneAIConstants.appName} v1.0.0 (Production Build)\nFlutter 3.47 + ASP.NET Core 8.0 + SQL Server',
              textAlign: TextAlign.center,
              style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 11, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
