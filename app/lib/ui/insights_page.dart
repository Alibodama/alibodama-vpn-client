import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/core_controller.dart';
import '../core/models.dart';
import 'design.dart';
import 'diagnostics_page.dart';
import 'format.dart';
import 'widgets.dart' show StatusColors;

/// Live throughput, route health, and daily usage — a new section that is
/// not in the reference application.
class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  static const _samples = 36;
  final _down = <int>[];
  final _up = <int>[];
  Traffic? _lastTraffic;
  DataUsage? _usage;
  bool _loadingUsage = true;
  String? _usageError;

  @override
  void initState() {
    super.initState();
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    setState(() {
      _loadingUsage = true;
      _usageError = null;
    });
    try {
      final usage = await widget.core.call((api) => api.usage());
      if (mounted) setState(() => _usage = usage);
    } on Exception catch (e) {
      if (mounted) setState(() => _usageError = '$e');
    } finally {
      if (mounted) setState(() => _loadingUsage = false);
    }
  }

  void _note(Traffic? traffic) {
    if (traffic == null || identical(traffic, _lastTraffic)) return;
    _lastTraffic = traffic;
    _down.add(traffic.downRate);
    _up.add(traffic.upRate);
    if (_down.length > _samples) {
      _down.removeAt(0);
      _up.removeAt(0);
    }
  }

  Future<void> _healthCheck() async {
    try {
      await widget.core.runTest();
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _resetUsage() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset usage history?'),
        content: const Text(
          'This clears the daily VPN and direct traffic figures. It does not change your account allowance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      final usage = await widget.core.call((api) => api.resetUsage());
      if (mounted) {
        setState(() => _usage = usage);
        toast(context, 'Usage history cleared');
      }
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  void _openDiagnostics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiagnosticsPage(core: widget.core),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.core,
      builder: (context, _) {
        final status = widget.core.status;
        if (status == null) return const SizedBox.shrink();
        _note(status.traffic);
        final test = widget.core.lastTest;
        final days = [...?_usage?.days].take(7).toList().reversed.toList();
        final vpn = [for (final day in days) day.counts.vpn.total];
        final direct = [for (final day in days) day.counts.direct.total];
        final totalVpn = vpn.fold<int>(0, (a, b) => a + b);
        final totalDirect = direct.fold<int>(0, (a, b) => a + b);
        return RefreshIndicator(
          onRefresh: _loadUsage,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              PageIntro(
                title: 'Your internet, in numbers',
                subtitle: 'Live speed, a health check, and a seven-day story of your traffic.',
                action: IconButton.filledTonal(
                  tooltip: 'Refresh usage',
                  onPressed: _loadUsage,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
              const SizedBox(height: 18),
              SectionCard(
                title: 'Right now',
                subtitle: 'A fresh reading whenever the core reports in',
                icon: Icons.show_chart_rounded,
                trailing: StatusBadge(
                  widget.core.connected ? 'Live' : 'Paused',
                  color: widget.core.connected
                      ? StatusColors.good
                      : StatusColors.idle,
                  icon: Icons.circle,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _LegendFigure(
                            color: theme.colorScheme.primary,
                            label: 'Download',
                            value: formatRate(status.traffic?.downRate ?? 0),
                          ),
                        ),
                        Expanded(
                          child: _LegendFigure(
                            color: const Color(0xFFD98452),
                            label: 'Upload',
                            value: formatRate(status.traffic?.upRate ?? 0),
                          ),
                        ),
                        Expanded(
                          child: _LegendFigure(
                            color: theme.colorScheme.onSurfaceVariant,
                            label: 'This session',
                            value: formatBytes(
                              (status.traffic?.down ?? 0) +
                                  (status.traffic?.up ?? 0),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Sparkline(
                      values: _down,
                      color: theme.colorScheme.primary,
                      height: 96,
                    ),
                    const SizedBox(height: 8),
                    Sparkline(
                      values: _up,
                      color: const Color(0xFFD98452),
                      height: 56,
                      fill: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Connection health',
                subtitle:
                    'One real request, timed from this device to the exit',
                icon: Icons.monitor_heart_outlined,
                trailing: FilledButton.tonalIcon(
                  onPressed: widget.core.testing ? null : _healthCheck,
                  icon: widget.core.testing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                  label: Text(widget.core.testing ? 'Testing' : 'Run'),
                ),
                child: test == null
                    ? EmptyState(
                        icon: Icons.network_check_rounded,
                        title: 'No health check yet',
                        message: 'Run a check to measure DNS, tunnel, TLS, and response time.',
                        action: FilledButton.icon(
                          onPressed: _healthCheck,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Test connection'),
                        ),
                      )
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: MetricTile(
                                  label: 'Tunnel',
                                  value: '${test.tunnelMs} ms',
                                  icon: Icons.vpn_lock_rounded,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: MetricTile(
                                  label: 'TLS',
                                  value: '${test.tlsMs} ms',
                                  icon: Icons.lock_outline_rounded,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: MetricTile(
                                  label: 'Response',
                                  value: '${test.responseMs} ms',
                                  icon: Icons.timer_outlined,
                                  color: test.ok
                                      ? StatusColors.good
                                      : StatusColors.bad,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _HealthLine(
                            icon: test.ok
                                ? Icons.check_circle_rounded
                                : Icons.error_outline_rounded,
                            color: test.ok
                                ? StatusColors.good
                                : StatusColors.bad,
                            title: test.ok
                                ? 'The tunnel passed the end-to-end test'
                                : 'The test did not pass',
                            detail: test.ok
                                ? '${test.target} · HTTP ${test.httpStatus}'
                                : test.error.isEmpty
                                ? test.target
                                : test.error,
                          ),
                          if (test.exitIpv4.isNotEmpty ||
                              test.exitCountry.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _HealthLine(
                              icon: Icons.public_rounded,
                              color: theme.colorScheme.primary,
                              title: [
                                if (test.exitCity.isNotEmpty) test.exitCity,
                                if (test.exitCountry.isNotEmpty)
                                  test.exitCountry,
                              ].join(', '),
                              detail: [
                                test.exitIpv4,
                                test.exitNetwork,
                              ].where((v) => v.isNotEmpty).join(' · '),
                            ),
                          ],
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Your week in data',
                subtitle: 'What travelled through Alibodama and what went direct',
                icon: Icons.stacked_bar_chart_rounded,
                trailing: IconButton(
                  tooltip: 'Reset usage history',
                  onPressed: _usage == null ? null : _resetUsage,
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
                child: _loadingUsage
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 35),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : _usageError != null
                    ? ErrorBanner(_usageError!, onRetry: _loadUsage)
                    : days.isEmpty
                    ? const EmptyState(
                        icon: Icons.bar_chart_rounded,
                        title: 'No traffic counted yet',
                        message: 'Use the connection and Alibodama will draw your daily pattern here.',
                      )
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _LegendFigure(
                                  color: theme.colorScheme.primary,
                                  label: 'Through VPN',
                                  value: formatBytes(totalVpn),
                                ),
                              ),
                              Expanded(
                                child: _LegendFigure(
                                  color: const Color(0xFFE79A63),
                                  label: 'Direct',
                                  value: formatBytes(totalDirect),
                                ),
                              ),
                              Expanded(
                                child: _LegendFigure(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  label: 'Total',
                                  value: formatBytes(totalVpn + totalDirect),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          WeekBars(
                            days: [
                              for (final day in days)
                                _weekday(day.date?.weekday),
                            ],
                            vpn: vpn,
                            direct: direct,
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'Explore the details',
                icon: Icons.manage_search_rounded,
                child: Column(
                  children: [
                    SettingRow(
                      icon: Icons.cable_rounded,
                      title: 'Live connections',
                      subtitle: 'See every destination and how it is routed',
                      onTap: _openDiagnostics,
                    ),
                    SettingRow(
                      icon: Icons.article_outlined,
                      title: 'Core event log',
                      subtitle: 'Inspect state changes and connection errors',
                      onTap: _openDiagnostics,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static String _weekday(int? weekday) => switch (weekday) {
    DateTime.monday => 'Mon',
    DateTime.tuesday => 'Tue',
    DateTime.wednesday => 'Wed',
    DateTime.thursday => 'Thu',
    DateTime.friday => 'Fri',
    DateTime.saturday => 'Sat',
    DateTime.sunday => 'Sun',
    _ => '—',
  };
}

class _LegendFigure extends StatelessWidget {
  const _LegendFigure({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _HealthLine extends StatelessWidget {
  const _HealthLine({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 21),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                detail,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
