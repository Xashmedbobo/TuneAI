import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../l10n/locale_provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';
import '../widgets/ui_kit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  TextEditingController? _apiController;
  String _healthStatusKey = 'unknown';
  String _healthError = '';
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    if (!kDebugMode) return;

    final api = context.read<ApiService>();
    _apiController = TextEditingController(text: api.baseUrl);
    AuthStorage.getCustomApiBaseUrl().then((saved) async {
      if (!mounted || _apiController == null) return;
      if (TuneAIConstants.isStaleLocalDevApiUrl(saved)) {
        final prod = TuneAIConstants.productionApiBaseUrl;
        api.updateBaseUrl(prod);
        await AuthStorage.setCustomApiBaseUrl(prod);
        _apiController!.text = prod;
      } else if (saved != null && saved.isNotEmpty) {
        _apiController!.text = saved;
        api.updateBaseUrl(saved);
      } else {
        _apiController!.text = api.baseUrl;
      }
      if (mounted) setState(() {});
      _checkServerHealth();
    });
  }

  @override
  void dispose() {
    _apiController?.dispose();
    super.dispose();
  }

  String _localizedHealth(AppLocalizations l10n) {
    switch (_healthStatusKey) {
      case 'healthy':
        return l10n.t('statusConnectedHealthy', {
          'detail': _healthError.isEmpty ? 'OK' : _healthError,
        });
      case 'degraded':
        return l10n.t('statusDegraded', {'detail': _healthError});
      case 'onlineEmpty':
        return l10n.t('statusOnlineStylesEmpty');
      case 'unreachable':
        return l10n.t(
          'statusUnreachable',
          {'error': l10n.maybeTranslate(_healthError)},
        );
      default:
        return l10n.t('unknown');
    }
  }

  Future<void> _saveCustomUrl() async {
    final controller = _apiController;
    if (controller == null) return;
    final newUrl = controller.text.trim();
    if (newUrl.isEmpty) return;

    final api = context.read<ApiService>();
    api.updateBaseUrl(newUrl);
    await AuthStorage.setCustomApiBaseUrl(newUrl);

    if (mounted) {
      final l10n = context.l10n;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.t('savedCustomApiUrl', {'url': api.baseUrl})),
          backgroundColor: TuneAITheme.success,
        ),
      );
      _checkServerHealth();
    }
  }

  Future<void> _checkServerHealth() async {
    setState(() => _isChecking = true);
    try {
      final detail = await context.read<ApiService>().getHealthDetail();
      if (detail == null) {
        setState(() {
          _healthStatusKey = 'unreachable';
          _healthError = context.l10n.t('healthNoResponse');
          _isChecking = false;
        });
        return;
      }

      final status = (detail['status'] as String?) ?? 'Unknown';
      final checks = detail['checks'] as Map<String, dynamic>?;
      final db = checks?['database'] as Map<String, dynamic>?;
      final openAi = checks?['openAi'] as Map<String, dynamic>?;
      final dbStatus = db?['status']?.toString() ?? '?';
      final openAiStatus = openAi?['status']?.toString() ?? '?';
      final summary = 'DB: $dbStatus · OpenAI: $openAiStatus';

      setState(() {
        if (status.toLowerCase() == 'healthy') {
          _healthStatusKey = 'healthy';
          _healthError = summary;
        } else {
          _healthStatusKey = 'degraded';
          _healthError = summary;
        }
        _isChecking = false;
      });
    } catch (e) {
      setState(() {
        _healthStatusKey = 'unreachable';
        _healthError = e.toString().replaceAll('Exception: ', '');
        _isChecking = false;
      });
    }
  }

  void _clearCache() {
    PaintingBinding.instance.imageCache.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.t('imageCacheCleared'))),
    );
  }

  void _checkForUpdates() {
    final l10n = context.l10n;
    // Store update channel not wired yet — show honest local build status.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.t('updatesNotConfigured', {'appName': TuneAIConstants.appName})),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeProvider = context.watch<LocaleProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final healthy = _healthStatusKey == 'healthy' || _healthStatusKey == 'onlineEmpty';
    final healthText = _localizedHealth(l10n);
    final apiController = _apiController;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('settings'), style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SectionTitle(title: l10n.t('appearance')),
          const SizedBox(height: 8),
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: [
                _ThemeModeTile(
                  label: l10n.t('themeSystem'),
                  selected: themeProvider.mode == ThemeMode.system,
                  onTap: () => themeProvider.setMode(ThemeMode.system),
                ),
                _ThemeModeTile(
                  label: l10n.t('themeLight'),
                  selected: themeProvider.mode == ThemeMode.light,
                  onTap: () => themeProvider.setMode(ThemeMode.light),
                ),
                _ThemeModeTile(
                  label: l10n.t('themeDark'),
                  selected: themeProvider.mode == ThemeMode.dark,
                  onTap: () => themeProvider.setMode(ThemeMode.dark),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionTitle(title: l10n.t('language')),
          const SizedBox(height: 8),
          Text(
            l10n.t('languageSubtitle'),
            style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          SoftCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _LanguageTile(
                  label: l10n.languageUzbek,
                  selected: localeProvider.languageCode == 'uz',
                  onTap: () => localeProvider.setLanguageCode('uz'),
                ),
                const Divider(height: 1),
                _LanguageTile(
                  label: l10n.languageUzbekCyrillic,
                  selected: localeProvider.languageCode == 'uz-Cyrl',
                  onTap: () => localeProvider.setLanguageCode('uz-Cyrl'),
                ),
                const Divider(height: 1),
                _LanguageTile(
                  label: l10n.languageRussian,
                  selected: localeProvider.languageCode == 'ru',
                  onTap: () => localeProvider.setLanguageCode('ru'),
                ),
                const Divider(height: 1),
                _LanguageTile(
                  label: l10n.languageEnglish,
                  selected: localeProvider.languageCode == 'en',
                  onTap: () => localeProvider.setLanguageCode('en'),
                ),
              ],
            ),
          ),
          if (kDebugMode && apiController != null) ...[
            const SizedBox(height: 24),
            SectionTitle(title: l10n.t('apiAndNetwork')),
            const SizedBox(height: 8),
            Text(
              l10n.t('apiEndpointHelp'),
              style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 14),
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: apiController,
                    decoration: InputDecoration(
                      labelText: l10n.t('apiBaseUrl'),
                      prefixIcon: Icon(Icons.dns_outlined, color: TuneAITheme.primary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ActionChip(
                        label: Text(l10n.t('presetProductionAzure')),
                        onPressed: () => setState(
                          () => apiController.text = TuneAIConstants.productionApiBaseUrl,
                        ),
                      ),
                      ActionChip(
                        label: Text(l10n.t('presetWindowsIosSim')),
                        onPressed: () => setState(() => apiController.text = TuneAIConstants.defaultLocalApiBaseUrl),
                      ),
                      ActionChip(
                        label: Text(l10n.t('presetUsbAndroid')),
                        onPressed: () => setState(
                          () => apiController.text = TuneAIConstants.defaultUsbAndroidApiBaseUrl,
                        ),
                      ),
                      ActionChip(
                        label: Text(l10n.t('presetAndroidEmulator')),
                        onPressed: () => setState(
                          () => apiController.text = TuneAIConstants.defaultAndroidEmulatorApiBaseUrl,
                        ),
                      ),
                      ActionChip(
                        label: Text(l10n.t('presetPhysicalDeviceLan')),
                        onPressed: () => setState(
                          () => apiController.text = TuneAIConstants.exampleLanApiBaseUrl,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.t('usbAndroidAdbHint'),
                    style: GoogleFonts.outfit(color: TuneAITheme.textTertiary, fontSize: 11, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isChecking ? null : _checkServerHealth,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _isChecking
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.network_check_rounded, size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.t('testConnection'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _saveCustomUrl,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.save_outlined, size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.save,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        healthy ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                        size: 16,
                        color: healthy ? TuneAITheme.success : TuneAITheme.warning,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.t('statusLabel', {'status': healthText}),
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: healthy ? TuneAITheme.success : TuneAITheme.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SectionTitle(title: l10n.t('appSection')),
          const SizedBox(height: 12),
          MenuTile(
            icon: Icons.cleaning_services_outlined,
            title: l10n.t('clearCache'),
            subtitle: l10n.t('clearCacheSubtitle'),
            onTap: _clearCache,
          ),
          const SizedBox(height: 10),
          SoftCard(
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: TuneAITheme.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.info_outline_rounded, color: TuneAITheme.primary, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.t('appVersion'), style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                      Text(
                        l10n.t('appVersionDetail', {'appName': TuneAIConstants.appName}),
                        style: GoogleFonts.outfit(color: TuneAITheme.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          MenuTile(
            icon: Icons.system_update_alt_rounded,
            title: l10n.t('checkForUpdates'),
            subtitle: l10n.t('checkForUpdatesSubtitle'),
            onTap: _checkForUpdates,
          ),
        ],
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
      trailing: selected
          ? Icon(Icons.check_circle_rounded, color: TuneAITheme.primary)
          : Icon(Icons.circle_outlined, color: TuneAITheme.textTertiary),
    );
  }
}

class _ThemeModeTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeModeTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(label, style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
      trailing: selected
          ? Icon(Icons.check_circle_rounded, color: TuneAITheme.primary)
          : Icon(Icons.circle_outlined, color: TuneAITheme.textTertiary),
    );
  }
}
