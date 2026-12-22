import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/core_controller.dart';
import '../core/models.dart';
import 'design.dart';
import 'format.dart';
import 'widgets.dart' show StatusColors;

/// Activity, live connections, and the route tracer. This is a new
/// diagnostic surface, built for Alibodama rather than the reference's log
/// table.
class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({
    super.key,
    required this.core,
    this.initialDestination,
  });

  final CoreController core;
  final String? initialDestination;

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  Timer? _timer;
  final _logFilter = TextEditingController();
  final _destination = TextEditingController();
  List<LogEntry> _logs = const [];
  List<ProxyConnection> _connections = const [];
  int _after = 0;
  bool _loadingLogs = true;
  bool _loadingConnections = true;
  DestinationTest? _route;
  bool _testingRoute = false;
  String? _routeError;

  @override
  void initState() {
    super.initState();
    _after = widget.core.logsClearedAfter;
    _destination.text = widget.initialDestination ?? '';
    if (widget.initialDestination != null) {
      _tabs.index = 2;
      WidgetsBinding.instance.addPostFrameCallback((_) => _testRoute());
    }
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabs.dispose();
    _logFilter.dispose();
    _destination.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([_readLogs(), _readConnections()]);
  }

  Future<void> _readLogs() async {
    try {
      final entries = await widget.core.call((api) => api.logs(_after));
      if (!mounted) return;
      setState(() {
        for (final entry in entries) {
          if (entry.id > _after) _after = entry.id;
        }
        _logs = [..._logs, ...entries].takeLast(1500);
        _loadingLogs = false;
      });
    } on Exception {
      if (mounted) setState(() => _loadingLogs = false);
    }
  }

  Future<void> _readConnections() async {
    try {
      final connections = await widget.core.call(
        (api) => api.connections(),
      );
      if (mounted) {
        setState(() {
          _connections = connections;
          _loadingConnections = false;
        });
      }
    } on Exception {
      if (mounted) setState(() => _loadingConnections = false);
    }
  }

  Future<void> _clearLogs() async {
    setState(() {
      _logs = const [];
      widget.core.logsClearedAfter = _after;
      widget.core.logsClearedAt = DateTime.now();
    });
  }

  Future<void> _clearConnections() async {
    try {
      final result = await widget.core.call((api) => api.clearConnections());
      if (mounted) setState(() => _connections = result);
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _testRoute() async {
    final target = _destination.text.trim();
    if (target.isEmpty) return;
    setState(() {
      _testingRoute = true;
      _routeError = null;
    });
    try {
      final result = await widget.core.call(
        (api) => api.testDestination(target),
      );
      if (mounted) setState(() => _route = result);
    } on Exception catch (e) {
      if (mounted) setState(() => _routeError = '$e');
    } finally {
      if (mounted) setState(() => _testingRoute = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _logFilter.text.trim().toLowerCase();
    final logs = query.isEmpty
        ? _logs
        : [
            for (final entry in _logs)
              if (entry.message.toLowerCase().contains(query) ||
                  entry.level.toLowerCase().contains(query))
                entry,
          ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diagnostics'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Events', icon: Icon(Icons.article_outlined)),
            Tab(text: 'Connections', icon: Icon(Icons.cable_rounded)),
            Tab(text: 'Route test', icon: Icon(Icons.alt_route_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _logFilter,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.filter_alt_outlined),
                          hintText: 'Filter events',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Clear visible events',
                      onPressed: _logs.isEmpty ? null : _clearLogs,
                      icon: const Icon(Icons.clear_all_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loadingLogs
                    ? const Center(child: CircularProgressIndicator())
                    : logs.isEmpty
                        ? const EmptyState(
                            icon: Icons.article_outlined,
                            title: 'No events to show',
                            message:
                                'Core events appear here as soon as something changes.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            itemCount: logs.length,
                            itemBuilder: (context, index) {
                              final entry = logs[logs.length - 1 - index];
                              return _LogRow(entry: entry);
                            },
                          ),
              ),
            ],
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_connections.where((c) => c.open).length} open · ${_connections.length} remembered',
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Clear closed connections',
                      onPressed: _connections.isEmpty
                          ? null
                          : _clearConnections,
                      icon: const Icon(Icons.delete_sweep_outlined),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loadingConnections
                    ? const Center(child: CircularProgressIndicator())
                    : _connections.isEmpty
                        ? const EmptyState(
                            icon: Icons.cable_rounded,
                            title: 'No connections recorded',
                            message:
                                'Open an app or website while connected to see its route here.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                            itemCount: _connections.length,
                            itemBuilder: (context, index) {
                              final connection =
                                  _connections[_connections.length - 1 - index];
                              return _ConnectionTile(connection: connection);
                            },
                          ),
              ),
            ],
          ),
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: 'Trace a destination',
                subtitle:
                    'See whether the core would send it direct, through the VPN, through WARP, or block it.',
                icon: Icons.manage_search_rounded,
                child: Column(
                  children: [
                    TextField(
                      controller: _destination,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.language_rounded),
                        hintText: 'example.com or 1.1.1.1:443',
                      ),
                      onSubmitted: (_) => _testRoute(),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _testingRoute ? null : _testRoute,
                        icon: _testingRoute
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          _testingRoute ? 'Tracing…' : 'Trace route',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_routeError != null) ...[                const SizedBox(height: 14),
                ErrorBanner(_routeError!, onRetry: _testRoute),
              ],
              if (_route != null) ...[                const SizedBox(height: 14),
                _RouteResult(result: _route!),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.entry});

  final LogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (entry.level.toUpperCase()) {
      'ERROR' => StatusColors.bad,
      'WARN' || 'WARNING' => StatusColors.busy,
      'DEBUG' => theme.colorScheme.onSurfaceVariant,
      _ => theme.colorScheme.primary,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 42,
            child: Text(
              entry.level.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.4,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (entry.time != null) ...[                  const SizedBox(height: 2),
                  Text(
                    formatTime(entry.time!),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionTile extends StatelessWidget {
  const _ConnectionTile({required this.connection});

  final ProxyConnection connection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (connection.route) {
      'vpn' => theme.colorScheme.primary,
      'direct' => StatusColors.good,
      'blocked' => StatusColors.bad,
      _ => StatusColors.busy,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 42,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      connection.target,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        connection.route,
                        connection.transport,
                        connection.inbound,
                        if (connection.open) 'open',
                      ].where((v) => v.isNotEmpty).join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '↓${formatBytes(connection.down)}\n↑${formatBytes(connection.up)}',
                textAlign: TextAlign.end,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteResult extends StatelessWidget {
  const _RouteResult({required this.result});

  final DestinationTest result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (result.route) {
      'direct' => StatusColors.good,
      'proxy' => theme.colorScheme.primary,
      'warp' => const Color(0xFFF38020),
      'block' => StatusColors.bad,
      _ => theme.colorScheme.onSurfaceVariant,
    };
    return SectionCard(
      title: 'Route decision',
      icon: Icons.alt_route_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                result.route.isEmpty ? 'Unknown' : result.route.toUpperCase(),
                color: color,
                icon: Icons.route_rounded,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.host,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (result.rule.isNotEmpty)
            _RouteFact(label: 'Matched rule', value: result.rule),
          if (result.resolved.isNotEmpty)
            _RouteFact(label: 'Resolved address', value: result.resolved),
          if (result.note.isNotEmpty)
            _RouteFact(label: 'Note', value: result.note),
          if (result.portRefused)
            const _RouteFact(
              label: 'Port',
              value: 'This port is not carried by the VPN',
            ),
        ],
      ),
    );
  }
}

class _RouteFact extends StatelessWidget {
  const _RouteFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 125,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

extension _TakeLast<T> on List<T> {
  List<T> takeLast(int count) =>
      length <= count ? this : sublist(length - count);
}
