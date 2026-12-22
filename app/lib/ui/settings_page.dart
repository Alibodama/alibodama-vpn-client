import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../app_info.dart';
import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_controller.dart';
import '../core/models.dart';
import '../core/ports.dart';
import 'backup.dart';
import 'config_store.dart';
import 'design.dart';
import 'insights_page.dart';
import 'privacy_page.dart';
import 'warp_details.dart';
import 'widgets.dart' show languageNames;

enum SettingsSection {
  appearance,
  connection,
  network,
  automation,
  data,
  advanced,
}

/// Settings starts with a set of expressive destination cards. There is
/// deliberately no About destination: identity and version information is
/// kept out of the way in Advanced.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.core,
    required this.settings,
    required this.onOpenAccounts,
    required this.onOpenDiagnostics,
  });

  final CoreController core;
  final AppSettings settings;
  final VoidCallback onOpenAccounts;
  final VoidCallback onOpenDiagnostics;

  void _open(BuildContext context, SettingsSection section) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsSectionPage(
          core: core,
          settings: settings,
          section: section,
          onOpenDiagnostics: onOpenDiagnostics,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([core, settings]),
      builder: (context, _) {
        final account = core.status?.activeAccount;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            const PageIntro(
              title: 'Make Alibodama yours',
              subtitle: 'A few thoughtful controls, grouped by what you want to change.',
            ),
            const SizedBox(height: 18),
            _AccountConsole(account: account, onTap: onOpenAccounts),
            const SizedBox(height: 20),
            Text('Explore settings', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, box) {
                final columns = box.maxWidth > 560 ? 3 : 2;
                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: columns == 3 ? 1.12 : 0.96,
                  children: [
                    _SettingsDestination(
                      number: '01',
                      icon: Icons.palette_outlined,
                      title: 'Appearance',
                      subtitle: 'Language, colours and home',
                      color: const Color(0xFF6C5CE7),
                      onTap: () => _open(context, SettingsSection.appearance),
                    ),
                    _SettingsDestination(
                      number: '02',
                      icon: Icons.vpn_lock_rounded,
                      title: 'Connection',
                      subtitle: 'Protocol, IP family and MTU',
                      color: const Color(0xFF007D8A),
                      onTap: () => _open(context, SettingsSection.connection),
                    ),
                    _SettingsDestination(
                      number: '03',
                      icon: Icons.hub_outlined,
                      title: 'Network',
                      subtitle: 'Resolvers, relays and fallbacks',
                      color: const Color(0xFFB83D73),
                      onTap: () => _open(context, SettingsSection.network),
                    ),
                    _SettingsDestination(
                      number: '04',
                      icon: Icons.auto_mode_rounded,
                      title: 'Automations',
                      subtitle: 'Launch, connect and notifications',
                      color: const Color(0xFF2E7D5B),
                      onTap: () => _open(context, SettingsSection.automation),
                    ),
                    _SettingsDestination(
                      number: '05',
                      icon: Icons.inventory_2_outlined,
                      title: 'Data & backup',
                      subtitle: 'Usage, archive and restore',
                      color: const Color(0xFFC07A32),
                      onTap: () => _open(context, SettingsSection.data),
                    ),
                    _SettingsDestination(
                      number: '06',
                      icon: Icons.construction_rounded,
                      title: 'Advanced',
                      subtitle: 'Local ports, logs and reset',
                      color: const Color(0xFF675E70),
                      onTap: () => _open(context, SettingsSection.advanced),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            _GuardBanner(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PrivacyPage(core: core, settings: settings),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AccountConsole extends StatelessWidget {
  const _AccountConsole({required this.account, required this.onTap});

  final Account? account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 47,
                height: 47,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person_rounded, color: scheme.primary),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your account',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      account == null
                          ? 'No active identity'
                          : account!.name.isEmpty
                          ? 'Active identity'
                          : account!.name,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account == null
                          ? 'Add or manage an account'
                          : account!.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuardBanner extends StatelessWidget {
  const _GuardBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                scheme.primary,
                Color.lerp(scheme.primary, scheme.secondary, 0.55)!,
              ],
            ),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, color: Colors.white, size: 29),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Privacy centre',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Choose how DNS, routes and apps behave',
                      style: TextStyle(color: Colors.white70, height: 1.35),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsDestination extends StatelessWidget {
  const _SettingsDestination({
    required this.number,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String number;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(
                  alpha: theme.brightness == Brightness.dark ? 0.17 : 0.10,
                ),
                color.withValues(alpha: 0.025),
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: color, size: 23),
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsSectionPage extends StatefulWidget {
  const SettingsSectionPage({
    super.key,
    required this.core,
    required this.settings,
    required this.section,
    required this.onOpenDiagnostics,
  });

  final CoreController core;
  final AppSettings settings;
  final SettingsSection section;
  final VoidCallback onOpenDiagnostics;

  @override
  State<SettingsSectionPage> createState() => _SettingsSectionPageState();
}

class _SettingsSectionPageState extends State<SettingsSectionPage> {
  late final ConfigStore _config = ConfigStore(widget.core);
  bool _saving = false;

  static const _dnsPresets = <String, List<String>>{
    'Automatic (encrypted)': [
      'https://1.1.1.1/dns-query',
      'https://8.8.8.8/dns-query',
    ],
    'Cloudflare': ['https://1.1.1.1/dns-query'],
    'Google': ['https://8.8.8.8/dns-query'],
    'Quad9': ['https://9.9.9.9/dns-query'],
    'Cloudflare (TLS)': ['tls://1.1.1.1'],
    'System resolver': [],
  };

  @override
  void initState() {
    super.initState();
    _config.addListener(_changed);
    _config.load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _config.removeListener(_changed);
    _config.dispose();
    super.dispose();
  }

  CoreController get core => widget.core;
  AppSettings get settings => widget.settings;

  String get _title => switch (widget.section) {
    SettingsSection.appearance => 'Look & feel',
    SettingsSection.connection => 'Tunnel',
    SettingsSection.network => 'Network',
    SettingsSection.automation => 'Routines',
    SettingsSection.data => 'Vault',
    SettingsSection.advanced => 'Lab',
  };

  bool get _needsConfig => switch (widget.section) {
    SettingsSection.connection ||
    SettingsSection.network ||
    SettingsSection.advanced => true,
    _ => false,
  };

  Future<void> _save(Map<List<String>, Object?> values) async {
    setState(() => _saving = true);
    final ok = await _config.save(values);
    if (mounted) {
      setState(() => _saving = false);
      toast(
        context,
        ok ? 'Saved' : _config.error ?? 'Could not save the setting',
      );
    }
  }

  Future<void> _editText({
    required String title,
    required List<String> path,
    String hint = '',
    int maxLines = 1,
    bool obscure = false,
    List<String>? list,
  }) async {
    final value = await promptText(
      context,
      title: title,
      initial: list == null
          ? _config.string(path)
          : _config.strings(path).join('\n'),
      hint: hint,
      maxLines: maxLines,
      obscure: obscure,
    );
    if (value == null) return;
    await _save({
      path: list == null
          ? value.trim()
          : [
              for (final line in value.split('\n'))
                if (line.trim().isNotEmpty) line.trim(),
            ],
    });
  }

  Future<void> _resetSettings() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset connection settings?'),
        content: const Text(
          'Transport, routing, DNS, relay, and WARP settings return to their defaults. Accounts and app appearance stay as they are.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await core.call((api) => api.resetSettings());
      if (Platform.isAndroid && AndroidCore.mode.value != 'vpn') {
        await AndroidCore.setMode('vpn');
      }
      await core.refresh();
      await _config.load();
      if (mounted) toast(context, 'Connection settings reset');
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          if (_saving || _config.saving)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Center(
                child: SizedBox(
                  width: 19,
                  height: 19,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: _needsConfig && _config.config == null
          ? _config.error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: ErrorBanner(_config.error!, onRetry: _config.load),
                    ),
                  )
                : const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
              children: switch (widget.section) {
                SettingsSection.appearance => _appearance(theme),
                SettingsSection.connection => _connection(theme),
                SettingsSection.network => _network(theme),
                SettingsSection.automation => _automation(theme),
                SettingsSection.data => _data(theme),
                SettingsSection.advanced => _advanced(theme),
              },
            ),
    );
  }

  List<Widget> _appearance(ThemeData theme) => [
    SectionCard(
      title: 'Language',
      icon: Icons.translate_rounded,
      child: ChoiceRow<String>(
        icon: Icons.language_rounded,
        title: 'App language',
        value: settings.language,
        onChanged: (value) => settings.update(language: value),
        options: [
          ('', 'System default', 'Follow the device language'),
          for (final code in AppSettings.supportedLanguages)
            (
              code,
              languageNames[code] ?? code,
              code == 'fa' || code == 'ar'
                  ? 'Right-to-left layout'
                  : 'Localized interface',
            ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    SectionCard(
      title: 'Theme',
      icon: Icons.contrast_rounded,
      child: Column(
        children: [
          ChoiceRow<ThemeMode>(
            icon: Icons.brightness_6_outlined,
            title: 'Colour mode',
            value: settings.themeMode,
            onChanged: (value) => settings.update(themeMode: value),
            options: const [
              (ThemeMode.system, 'System', 'Match the device'),
              (ThemeMode.light, 'Light', 'Warm paper'),
              (ThemeMode.dark, 'Dark', 'Soft charcoal'),
            ],
          ),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.palette_outlined, size: 20),
              const SizedBox(width: 12),
              const Expanded(child: Text('Colour palette')),
              for (final entry in AlibodamaTheme.accents.entries)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: GestureDetector(
                    onTap: () => settings.update(accent: entry.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: entry.value,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: settings.accent == entry.key
                              ? theme.colorScheme.onSurface
                              : Colors.transparent,
                          width: 2.5,
                        ),
                        boxShadow: settings.accent == entry.key
                            ? [
                                BoxShadow(
                                  color: entry.value.withValues(alpha: 0.35),
                                  blurRadius: 9,
                                ),
                              ]
                            : null,
                      ),
                      child: settings.accent == entry.key
                          ? const Icon(
                              Icons.check_rounded,
                              size: 17,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Selected: ${AlibodamaTheme.accentName(settings.accent)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    SectionCard(
      title: 'Home screen',
      icon: Icons.space_dashboard_outlined,
      child: Column(
        children: [
          SwitchRow(
            icon: Icons.speed_rounded,
            title: 'Live metrics',
            subtitle: 'Show latency and transfer speeds on the home page',
            value: settings.showHomeMetrics,
            onChanged: (value) => settings.update(showHomeMetrics: value),
          ),
          const Divider(),
          SwitchRow(
            icon: Icons.public_rounded,
            title: 'Show public IP',
            subtitle: 'Reveal the exit address on Home and connection details',
            value: settings.showPublicIp,
            onChanged: (value) => settings.update(showPublicIp: value),
          ),
          if (Platform.isAndroid) ...[
            const Divider(),
            SwitchRow(
              icon: Icons.apps_rounded,
              title: 'App routing shortcut',
              subtitle: 'Keep per-app routing one tap away on the home page',
              value: settings.showAppModeSwitch,
              onChanged: (value) => settings.update(showAppModeSwitch: value),
            ),
          ],
        ],
      ),
    ),
  ];

  List<Widget> _connection(ThemeData theme) => [
    SectionCard(
      title: 'Connection',
      icon: Icons.vpn_lock_rounded,
      child: Column(
        children: [
          ChoiceRow<String>(
            icon: Icons.swap_vert_rounded,
            title: 'Transport protocol',
            value: _config.string(['proxy', 'transport'], 'h2'),
            onChanged: (value) => _save({
              ['proxy', 'transport']: value,
            }),
            options: const [
              ('h2', 'HTTP/2', 'Reliable on most networks'),
              ('h3', 'HTTP/3', 'QUIC; often faster on mobile networks'),
              ('h1', 'HTTP/1.1', 'Simple and compatible'),
            ],
          ),
          const Divider(),
          ChoiceRow<String>(
            icon: Icons.settings_ethernet_rounded,
            title: 'IP family',
            value: _config.string(['proxy', 'ip_version'], 'auto'),
            onChanged: (value) => _save({
              ['proxy', 'ip_version']: value,
            }),
            options: const [
              ('auto', 'Automatic', 'IPv4 first, then IPv6'),
              ('dual', 'Dual stack', 'Try both at once'),
              ('ipv4', 'IPv4 only', null),
              ('ipv6', 'IPv6 only', null),
              ('ipv6_first', 'IPv6 first', null),
            ],
          ),
          const Divider(),
          ChoiceRow<String>(
            icon: Icons.bedtime_outlined,
            title: 'Idle sleep',
            value: _config.string(['proxy', 'idle_sleep'], '0s'),
            onChanged: (value) => _save({
              ['proxy', 'idle_sleep']: value,
            }),
            options: const [
              ('0s', 'Never', 'Keep the tunnel ready'),
              ('5m', '5 minutes', null),
              ('15m', '15 minutes', null),
              ('30m', '30 minutes', null),
              ('1h', '1 hour', null),
            ],
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    SectionCard(
      title: 'Limits',
      icon: Icons.tune_rounded,
      child: Column(
        children: [
          SettingRow(
            icon: Icons.straighten_rounded,
            title: 'VPN interface MTU',
            subtitle: 'Leave at 0 for the platform default',
            trailing: Text(
              '${_config.integer(['tun', 'mtu'])}',
              style: theme.textTheme.labelLarge,
            ),
            onTap: () async {
              final value = await promptText(
                context,
                title: 'VPN interface MTU',
                initial: '${_config.integer(['tun', 'mtu'])}',
                hint: '0 (default), or 1280–9000',
              );
              if (value == null) return;
              final mtu = int.tryParse(value) ?? 0;
              await _save({
                ['tun', 'mtu']: mtu.clamp(0, 9000),
              });
            },
          ),
          const Divider(),
          ChoiceRow<int>(
            icon: Icons.call_split_rounded,
            title: 'Upstream connections',
            value: _config.integer(['proxy', 'upstream_connections'], 4),
            onChanged: (value) => _save({
              ['proxy', 'upstream_connections']: value,
            }),
            options: const [
              (1, '1 connection', null),
              (2, '2 connections', null),
              (4, '4 connections', 'Recommended'),
              (8, '8 connections', null),
            ],
          ),
          const Divider(),
          ChoiceRow<int>(
            icon: Icons.groups_2_outlined,
            title: 'Maximum local clients',
            value: _config.integer(['proxy', 'max_connections'], 512),
            onChanged: (value) => _save({
              ['proxy', 'max_connections']: value,
            }),
            options: const [
              (64, '64 clients', null),
              (128, '128 clients', null),
              (256, '256 clients', null),
              (512, '512 clients', null),
              (1024, '1024 clients', null),
            ],
          ),
        ],
      ),
    ),
  ];

  List<Widget> _network(ThemeData theme) {
    final warpMode = _config.boolean(['network', 'warp_only'])
        ? 'only'
        : !_config.boolean(['network', 'warp_enabled'])
        ? 'off'
        : _config.boolean(['network', 'warp_always'])
        ? 'always'
        : 'fallback';
    final dns = _config.strings(['dns', 'servers']);
    final dnsName = _dnsPresets.entries
        .where((entry) => entry.value.join(',') == dns.join(','))
        .map((entry) => entry.key)
        .firstOrNull;
    return [
      SectionCard(
        title: 'Cloudflare WARP',
        icon: Icons.cloud_outlined,
        child: Column(
          children: [
            ChoiceRow<String>(
              icon: Icons.cloud_sync_outlined,
              title: 'WARP mode',
              value: warpMode,
              onChanged: (value) => _save({
                ['network', 'warp_only']: value == 'only',
                ['network', 'warp_enabled']: value != 'off',
                ['network', 'warp_always']: value == 'always',
              }),
              options: const [
                ('off', 'Off', 'Never use WARP'),
                ('fallback', 'Fallback', 'Use it when the direct route fails'),
                ('always', 'Always through WARP', 'Route to Mozilla via WARP'),
                ('only', 'WARP only', 'Do not use Mozilla at all'),
              ],
            ),
            if (core.status?.warpAvailable == true) ...[
              const Divider(),
              WarpDetails(core: core),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: 'DNS',
        icon: Icons.dns_rounded,
        child: Column(
          children: [
            ChoiceRow<String>(
              icon: Icons.dns_outlined,
              title: 'Resolver preset',
              value: dnsName ?? 'Custom',
              onChanged: (value) => _save({
                ['dns', 'servers']: _dnsPresets[value],
              }),
              options: [
                for (final name in _dnsPresets.keys) (name, name, null),
                ('Custom', 'Custom', 'Edit servers in Privacy centre'),
              ],
            ),
            const Divider(),
            SwitchRow(
              icon: Icons.settings_backup_restore_rounded,
              title: 'System fallback',
              subtitle: 'Use the network resolver if encrypted DNS fails',
              value: _config.boolean(['dns', 'fallback_to_system']),
              onChanged: (value) => _save({
                ['dns', 'fallback_to_system']: value,
              }),
            ),
            const Divider(),
            SettingRow(
              icon: Icons.edit_note_rounded,
              title: 'Custom resolver list',
              subtitle: dns.isEmpty ? 'System resolver' : dns.join(', '),
              onTap: () => _editText(
                title: 'DNS servers',
                path: const ['dns', 'servers'],
                hint: 'One per line: https://, tls://, or IP',
                maxLines: 6,
                list: dns,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: 'Upstream proxy',
        icon: Icons.alt_route_rounded,
        child: Column(
          children: [
            SwitchRow(
              icon: Icons.route_rounded,
              title: 'Use an upstream proxy',
              subtitle: 'Send Mozilla and control-plane connections through it',
              value: _config.boolean(['network', 'upstream_proxy_enabled']),
              onChanged: (value) => _save({
                ['network', 'upstream_proxy_enabled']: value,
              }),
            ),
            const Divider(),
            ChoiceRow<String>(
              icon: Icons.category_outlined,
              title: 'Proxy type',
              value: _config.string(['network', 'upstream_proxy_type'], ''),
              onChanged: (value) => _save({
                ['network', 'upstream_proxy_type']: value,
              }),
              options: const [
                ('', 'Detect automatically', null),
                ('socks5', 'SOCKS5', null),
                ('http', 'HTTP CONNECT', null),
              ],
            ),
            const Divider(),
            SettingRow(
              icon: Icons.dns_outlined,
              title: 'Proxy address',
              subtitle: _config.string(['network', 'upstream_proxy']).isEmpty
                  ? 'Not set'
                  : _config.string(['network', 'upstream_proxy']),
              onTap: () => _editText(
                title: 'Upstream proxy address',
                path: const ['network', 'upstream_proxy'],
                hint: 'host:port',
              ),
            ),
            const Divider(),
            SettingRow(
              icon: Icons.person_outline_rounded,
              title: 'Username',
              subtitle:
                  _config.string(['network', 'upstream_proxy_username']).isEmpty
                  ? 'Not set'
                  : _config.string(['network', 'upstream_proxy_username']),
              onTap: () => _editText(
                title: 'Upstream proxy username',
                path: const ['network', 'upstream_proxy_username'],
              ),
            ),
            const Divider(),
            SettingRow(
              icon: Icons.password_rounded,
              title: 'Password',
              subtitle:
                  _config.string(['network', 'upstream_proxy_password']).isEmpty
                  ? 'Not set'
                  : '••••••••',
              onTap: () => _editText(
                title: 'Upstream proxy password',
                path: const ['network', 'upstream_proxy_password'],
                obscure: true,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: 'Relay & TLS',
        icon: Icons.shield_outlined,
        child: Column(
          children: [
            SwitchRow(
              icon: Icons.share_rounded,
              title: 'Shared relay pool',
              subtitle:
                  'Use a community relay when the control plane is blocked',
              value: _config.boolean(['network', 'shared_relay_enabled']),
              onChanged: (value) => _save({
                ['network', 'shared_relay_enabled']: value,
              }),
            ),
            const Divider(),
            SwitchRow(
              icon: Icons.cloud_upload_outlined,
              title: 'Personal API relay',
              subtitle: 'Use your own Cloudflare Worker or PHP relay',
              value: _config.boolean(['network', 'api_relay_enabled']),
              onChanged: (value) => _save({
                ['network', 'api_relay_enabled']: value,
              }),
            ),
            const Divider(),
            SettingRow(
              icon: Icons.link_rounded,
              title: 'Relay URL',
              subtitle: _config.string(['network', 'api_relay']).isEmpty
                  ? 'Not set'
                  : _config.string(['network', 'api_relay']),
              onTap: () => _editText(
                title: 'Personal relay URL',
                path: const ['network', 'api_relay'],
                hint: 'https://relay.example/',
              ),
            ),
            const Divider(),
            ChoiceRow<String>(
              icon: Icons.content_cut_rounded,
              title: 'TLS ClientHello splitting',
              value: _config.string(['network', 'hello_split'], 'off'),
              onChanged: (value) => _save({
                ['network', 'hello_split']: value == 'off' ? '' : value,
              }),
              options: const [
                ('off', 'Off', 'Send the handshake whole'),
                ('first-byte', 'First byte', 'A minimal split'),
                ('sni', 'Inside server name', 'Split within the SNI'),
                ('record', 'Two TLS records', 'Stronger fragmentation'),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _automation(ThemeData theme) => [
    if (Platform.isAndroid) ...[
      SectionCard(
        title: 'On this phone',
        icon: Icons.smartphone_rounded,
        child: Column(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: AndroidCore.showSpeed,
              builder: (context, on, _) => SwitchRow(
                icon: Icons.speed_rounded,
                title: 'Speed in notification',
                subtitle:
                    'Show live transfer rates in the ongoing notification',
                value: on,
                onChanged: (value) => AndroidCore.setShowSpeed(value),
              ),
            ),
            const Divider(),
            SwitchRow(
              icon: Icons.apps_rounded,
              title: 'Per-app routing shortcut',
              subtitle: 'Keep app routing available on the home screen',
              value: settings.showAppModeSwitch,
              onChanged: (value) => settings.update(showAppModeSwitch: value),
            ),
          ],
        ),
      ),
    ] else ...[
      SectionCard(
        title: 'Start with the computer',
        icon: Icons.power_settings_new_rounded,
        child: Column(
          children: [
            SwitchRow(
              icon: Icons.launch_rounded,
              title: 'Launch at sign-in',
              subtitle: 'Start Alibodama in the background',
              value: settings.autostart,
              onChanged: (value) => settings.update(autostart: value),
            ),
            const Divider(),
            SwitchRow(
              icon: Icons.open_in_new_rounded,
              title: 'Show the window',
              subtitle: 'Open the window when started at sign-in',
              value: settings.autostartShowsWindow,
              onChanged: settings.autostart
                  ? (value) => settings.update(autostartShowsWindow: value)
                  : null,
            ),
            const Divider(),
            SwitchRow(
              icon: Icons.link_rounded,
              title: 'Connect at start-up',
              subtitle: 'Turn on the tunnel after the app starts',
              value: settings.autoConnect,
              onChanged: settings.autostart
                  ? (value) => settings.update(autoConnect: value)
                  : null,
            ),
          ],
        ),
      ),
    ],
  ];

  List<Widget> _data(ThemeData theme) => [
    SectionCard(
      title: 'Traffic history',
      icon: Icons.bar_chart_rounded,
      child: Column(
        children: [
          SettingRow(
            icon: Icons.insights_rounded,
            title: 'Open Insights',
            subtitle: 'Daily usage, live throughput, and route health',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => InsightsPage(core: core, settings: settings),
              ),
            ),
          ),
          const Divider(),
          SettingRow(
            icon: Icons.delete_sweep_outlined,
            title: 'Clear usage history',
            subtitle: 'Start the daily counters from zero',
            onTap: () async {
              try {
                await core.call((api) => api.resetUsage());
                if (mounted) toast(context, 'Usage history cleared');
              } on Exception catch (e) {
                if (mounted) toast(context, '$e');
              }
            },
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    SectionCard(
      title: 'Backup & restore',
      icon: Icons.inventory_2_outlined,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Accounts and connection settings are packed by the core into one portable archive.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              BackupMenuButton(core: core),
            ],
          ),
        ],
      ),
    ),
  ];

  List<Widget> _advanced(ThemeData theme) {
    final dashboard = _config.string(['dashboard', 'listen']);
    final proxy = _config.string(['proxy', 'listen']);
    return [
      SectionCard(
        title: 'Local services',
        icon: Icons.lan_outlined,
        child: Column(
          children: [
            SettingRow(
              icon: Icons.settings_ethernet_rounded,
              title: 'Core API port',
              subtitle: 'Used by the app and local web panel',
              trailing: Text(
                '${portOf(dashboard) ?? 10820}',
                style: theme.textTheme.labelLarge,
              ),
              onTap: () async {
                final value = await promptText(
                  context,
                  title: 'Core API port',
                  initial: '${portOf(dashboard) ?? 10820}',
                );
                final port = int.tryParse(value ?? '');
                if (port == null || port < 1 || port > 65535) return;
                try {
                  await core.setAppPort(port);
                  await _config.load();
                  if (mounted) toast(context, 'Core API moved to $port');
                } on Exception catch (e) {
                  if (mounted) toast(context, '$e');
                }
              },
            ),
            const Divider(),
            SettingRow(
              icon: Icons.swap_horiz_rounded,
              title: 'Local proxy port',
              subtitle: 'SOCKS5 and HTTP share this port',
              trailing: Text(
                '${portOf(proxy) ?? 10810}',
                style: theme.textTheme.labelLarge,
              ),
              onTap: () async {
                final value = await promptText(
                  context,
                  title: 'Local proxy port',
                  initial: '${portOf(proxy) ?? 10810}',
                );
                final port = int.tryParse(value ?? '');
                if (port == null || port < 1 || port > 65535) return;
                try {
                  await core.setProxyPort(port);
                  await _config.load();
                  if (mounted) toast(context, 'Proxy moved to $port');
                } on Exception catch (e) {
                  if (mounted) toast(context, '$e');
                }
              },
            ),
            if (core.status?.canExit == true)
              SettingRow(
                icon: Icons.folder_open_rounded,
                title: 'Open data folder',
                subtitle: core.status?.dataDir,
                onTap: () => core.openFolder(),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: 'Diagnostics',
        icon: Icons.manage_search_rounded,
        child: Column(
          children: [
            SwitchRow(
              icon: Icons.receipt_long_rounded,
              title: 'Verbose event log',
              subtitle: 'Log every destination; privacy-sensitive',
              value: _config.boolean(['logging', 'verbose']),
              onChanged: (value) => _save({
                ['logging', 'verbose']: value,
              }),
            ),
            const Divider(),
            SettingRow(
              icon: Icons.article_outlined,
              title: 'Events, connections & route test',
              subtitle: 'Open the full diagnostics console',
              onTap: widget.onOpenDiagnostics,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      SectionCard(
        title: 'Start fresh',
        icon: Icons.restart_alt_rounded,
        child: Column(
          children: [
            SettingRow(
              icon: Icons.settings_backup_restore_rounded,
              title: 'Reset connection settings',
              subtitle:
                  'Restore transport, DNS, routing, relay and WARP defaults',
              iconColor: Theme.of(context).colorScheme.error,
              onTap: _resetSettings,
            ),
            const Divider(),
            SettingRow(
              icon: Icons.tag_rounded,
              title: 'Version',
              subtitle:
                  'Alibodama ${appVersion == '0.0.0' ? 'development' : appVersion} · core ${core.status?.version ?? ''}',
            ),
          ],
        ),
      ),
    ];
  }
}
