import 'dart:io';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_controller.dart';
import 'design.dart';
import 'widgets.dart' show LanguageLabel;

/// Alibodama's first run: brand, language, and the region whose sites should
/// stay direct. A short, friendly step rather than a settings form.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  late String _language;
  late String _region;
  bool _regionPicked = false;
  bool _saving = false;

  static const _regions = {
    '': 'No regional bypass',
    'ir': 'Iran',
    'cn': 'China',
    'ru': 'Russia',
    'af': 'Afghanistan',
    'tr': 'Türkiye',
    'id': 'Indonesia',
    'br': 'Brazil',
  };

  @override
  void initState() {
    super.initState();
    final system = PlatformDispatcher.instance.locale;
    _language = widget.settings.language.isNotEmpty
        ? widget.settings.language
        : AppSettings.languageFor(system);
    _region =
        widget.settings.firstRunRegion ??
        AppSettings.suggestedRegion(_language, system.countryCode);
  }

  void _pickLanguage(String language) {
    setState(() {
      _language = language;
      if (widget.settings.firstRunRegion == null && !_regionPicked) {
        _region = AppSettings.regionForLanguage(language) ?? _region;
      }
    });
    widget.settings.update(language: language);
  }

  Future<void> _start() async {
    setState(() => _saving = true);
    final region = _region;
    try {
      await widget.core.editSettings((config) {
        final routing = switch (config['routing']) {
          final Map<String, Object?> child => child,
          _ => config['routing'] = <String, Object?>{},
        };
        routing['enabled'] = region.isNotEmpty;
        if (region.isNotEmpty) routing['region'] = region;
      });
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
    widget.settings.update(language: _language, firstRun: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandMark(size: 78, wordmark: false)),
                  const SizedBox(height: 22),
                  Text(
                    'A calmer way to go online',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Choose your language and region. Alibodama keeps the rest simple.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 26),
                  SectionCard(
                    title: 'Start with the basics',
                    icon: Icons.tune_rounded,
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _language,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Language',
                            prefixIcon: Icon(Icons.translate_rounded),
                          ),
                          onChanged: (value) {
                            if (value != null) _pickLanguage(value);
                          },
                          items: [
                            for (final code in AppSettings.supportedLanguages)
                              DropdownMenuItem(
                                value: code,
                                child: LanguageLabel(code),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<String>(
                          key: ValueKey(_region),
                          initialValue: _region,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Regional direct routing',
                            prefixIcon: Icon(Icons.alt_route_rounded),
                            helperText:
                                'Sites in this region can skip the tunnel',
                            helperMaxLines: 2,
                          ),
                          onChanged: (value) => setState(() {
                            _region = value ?? '';
                            _regionPicked = true;
                          }),
                          items: [
                            for (final entry in _regions.entries)
                              DropdownMenuItem(
                                value: entry.key,
                                child: Text(entry.value),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    autofocus: Platform.isAndroid && AndroidCore.isTv,
                    onPressed: _saving ? null : _start,
                    child: _saving
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Enter Alibodama'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'You can change both choices later in Settings and Privacy centre.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
