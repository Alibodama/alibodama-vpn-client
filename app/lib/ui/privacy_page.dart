import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/core_controller.dart';
import '../core/models.dart';
import 'bypass_apps_page.dart';
import 'config_store.dart';
import 'design.dart';
import 'diagnostics_page.dart';
import 'widgets.dart' show StatusColors;

/// Alibodama's privacy centre: real switches for routing, DNS and WARP,
/// plus live DNS and destination checks. No decorative "protection"
/// claims: every row changes the core or runs a real test.
class PrivacyPage extends StatefulWidget {
  const PrivacyPage({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<PrivacyPage> createState() => _PrivacyPageState();
}

class _PrivacyPageState extends State<PrivacyPage> {
  late final ConfigStore _config = ConfigStore(widget.core);
  List<DnsTestHost>? _dnsResults;
  bool _testingDns = false;
  bool _saving = false;

  static const _adsRule = 'geosite:category-ads-all';
  static const _secureDns = [
    'https://1.1.1.1/dns-query',
    'https://8.8.8.8/dns-query',
  ];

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

  bool get _routing => _config.boolean(['routing', 'enabled']);
  bool get _ads => _config
      .strings(['routing', 'block'])
      .any((r) => r.trim().toLowerCase() == _adsRule);
  bool get _warp => _config.boolean(['network', 'warp_enabled']);
  bool get _verbose => _config.boolean(['logging', 'verbose']);
  bool get _systemFallback => _config.boolean(['dns', 'fallback_to_system']);
  bool get _secureDnsOn => _config
      .strings(['dns', 'servers'])
      .any((s) => s.startsWith('https://') || s.startsWith('tls://'));

  int get _score {
    var score = 25;
    if (_routing) score += 15;
    if (_ads) score += 15;
    if (_secureDnsOn) score += 20;
    if (_warp) score += 15;
    if (!_systemFallback) score += 5;
    if (!_verbose) score += 5;
    return score;
  }

  Future<void> _save(Map<List<String>, Object?> values) async {
    setState(() => _saving = true);
    final ok = await _config.save(values);
    if (mounted) {
      setState(() => _saving = false);
      if (!ok) toast(context, _config.error ?? 'Could not save the setting');
    }
  }

  Future<void> _setAds(bool on) async {
    final rules = _config.strings(['routing', 'block']);
    await _save({
      ['routing', 'block']: [
        for (final rule in rules)
          if (rule.trim().toLowerCase() != _adsRule) rule,
        if (on) _adsRule,
      ],
    });
  }

  Future<void> _testDns() async {
    setState(() => _testingDns = true);
    try {
      final servers = _config.strings(['dns', 'servers']);
      final result = await widget.core.call((api) => api.testDns(servers));
      if (mounted) setState(() => _dnsResults = result);
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _testingDns = false);
    }
  }

  Future<void> _editRules(String key, String title) async {
    final current = _config.strings(['routing', key]).join('\n');
    final text = await promptText(
      context,
      title: title,
      initial: current,
      hint: 'One rule per line, for example domain:example.com',
      maxLines: 8,
    );
    if (text == null) return;
    final rules = [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    await _save({
      ['routing', key]: rules,
    });
  }

  void _openSplitTunneling() {
    final region = _config.string(['routing', 'region']);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('App split tunneling')),
          body: BypassAppsPage(region: _routing ? region : null),
        ),
      ),
    );
  }

  void _openDiagnostics({String? host}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            DiagnosticsPage(core: widget.core, initialDestination: host),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final configReady = _config.config != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const PageIntro(
          title: 'Privacy, your way',
          subtitle: 'Decide what goes direct, what gets refused, and how names are resolved.',
        ),
        const SizedBox(height: 18),
        _ScoreCard(score: _score, loading: !configReady),
        const SizedBox(height: 16),
        if (_config.error != null)
          ErrorBanner(_config.error!, onRetry: _config.load)
        else if (!configReady)
          const SectionCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else ...[
          SectionCard(
            title: 'Protection layers',
            subtitle: 'Every switch is applied by the local core straight away',
            icon: Icons.layers_rounded,
            trailing: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            child: Column(
              children: [
                SwitchRow(
                  icon: Icons.alt_route_rounded,
                  title: 'Smart routes',
                  subtitle:
                      'Send selected sites directly and block chosen rules',
                  value: _routing,
                  onChanged: (value) => _save({
                    ['routing', 'enabled']: value,
                  }),
                ),
                const Divider(),
                SwitchRow(
                  icon: Icons.block_rounded,
                  title: 'Refuse ads & trackers',
                  subtitle: 'Use the geosite category-ads-all block rule',
                  value: _ads,
                  onChanged: _routing ? _setAds : null,
                ),
                const Divider(),
                SwitchRow(
                  icon: Icons.cloud_outlined,
                  title: 'WARP fallback',
                  subtitle: 'Let Cloudflare WARP carry the route when direct access fails',
                  value: _warp,
                  onChanged: (value) => _save({
                    ['network', 'warp_enabled']: value,
                  }),
                ),
                const Divider(),
                SwitchRow(
                  icon: Icons.dns_rounded,
                  title: 'Private DNS',
                  subtitle: _secureDnsOn
                      ? 'DNS over HTTPS or DNS over TLS is active'
                      : 'Use encrypted resolvers for the core\'s own lookups',
                  value: _secureDnsOn,
                  onChanged: (value) => _save({
                    ['dns', 'servers']: value ? _secureDns : const <String>[],
                  }),
                ),
                const Divider(),
                SwitchRow(
                  icon: Icons.settings_backup_restore_rounded,
                  title: 'Allow system DNS fallback',
                  subtitle: 'Use the network resolver if every encrypted resolver fails',
                  value: _systemFallback,
                  onChanged: (value) => _save({
                    ['dns', 'fallback_to_system']: value,
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Your routing rules',
            subtitle: 'Write direct, proxy and block rules in plain language',
            icon: Icons.rule_rounded,
            child: Column(
              children: [
                SettingRow(
                  icon: Icons.directions_rounded,
                  title: 'Direct rules',
                  subtitle:
                      '${_config.strings(['routing', 'direct']).length} saved',
                  onTap: () => _editRules('direct', 'Direct rules'),
                ),
                SettingRow(
                  icon: Icons.vpn_lock_rounded,
                  title: 'Always-proxy rules',
                  subtitle:
                      '${_config.strings(['routing', 'proxy']).length} saved',
                  onTap: () => _editRules('proxy', 'Always-proxy rules'),
                ),
                SettingRow(
                  icon: Icons.block_rounded,
                  title: 'Blocked destinations',
                  subtitle:
                      '${_config.strings(['routing', 'block']).length} saved',
                  onTap: () => _editRules('block', 'Blocked destinations'),
                ),
                if (Platform.isAndroid)
                  SettingRow(
                    icon: Icons.apps_rounded,
                    title: 'App split tunneling',
                    subtitle: 'Choose which apps bypass or use the VPN',
                    onTap: _openSplitTunneling,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionCard(
            title: 'Check for leaks',
            subtitle: 'See what really happens to a name or destination',
            icon: Icons.science_outlined,
            child: Column(
              children: [
                SettingRow(
                  icon: Icons.dns_outlined,
                  title: 'DNS resolution test',
                  subtitle: _testingDns
                      ? 'Resolving through configured and system DNS…'
                      : 'Compare encrypted DNS with the network resolver',
                  trailing: _testingDns
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : FilledButton.tonal(
                          onPressed: _testDns,
                          child: const Text('Run test'),
                        ),
                ),
                if (_dnsResults != null) ...[
                  const Divider(),
                  for (final result in _dnsResults!.take(6))
                    _DnsResultRow(result: result),
                ],
                const Divider(),
                SettingRow(
                  icon: Icons.manage_search_rounded,
                  title: 'Destination route test',
                  subtitle: 'Trace a domain through the routing rules',
                  onTap: () => _openDiagnostics(host: 'example.com'),
                ),
                const Divider(),
                SettingRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'Verbose connection log',
                  subtitle: 'Records destinations; leave off on shared devices',
                  trailing: Switch(
                    value: _verbose,
                    onChanged: (value) => _save({
                      ['logging', 'verbose']: value,
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.score, required this.loading});

  final int score;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = score >= 80
        ? StatusColors.good
        : score >= 55
        ? StatusColors.busy
        : StatusColors.bad;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primaryContainer.withValues(alpha: 0.9),
            theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
          ],
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            height: 78,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: loading ? null : score / 100,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  backgroundColor: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.45,
                  ),
                  color: color,
                ),
                if (!loading)
                  Text(
                    '$score',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your privacy setup', style: theme.textTheme.titleMedium),
                const SizedBox(height: 5),
                Text(
                  loading
                      ? 'Reading the core configuration…'
                      : score >= 80
                      ? 'Strong layers are in place. Keep an eye on the DNS results below.'
                      : 'Turn on the layers below to reduce leaks and unwanted destinations.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DnsResultRow extends StatelessWidget {
  const _DnsResultRow({required this.result});

  final DnsTestHost result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final okay = result.error.isEmpty && !result.filtered;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            okay
                ? Icons.check_circle_outline_rounded
                : Icons.warning_amber_rounded,
            size: 19,
            color: okay ? StatusColors.good : StatusColors.busy,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.host,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  result.error.isNotEmpty
                      ? result.error
                      : [
                          if (result.addrs.isNotEmpty)
                            result.addrs.take(2).join(', '),
                          if (result.ms > 0) '${result.ms} ms',
                          if (result.filtered) 'filtered answer',
                          if (result.differs) 'differs from system DNS',
                        ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
