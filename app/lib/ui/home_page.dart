import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/core_controller.dart';
import '../core/models.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'format.dart';
import 'widgets.dart' show CountryFlag, StatusColors;

/// Alibodama's home is a connection console: a live route map, a status strip,
/// command tiles and compact session telemetry. It intentionally avoids
/// the reference app's centred shield and stacked dashboard cards.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.core,
    required this.settings,
    required this.onOpenLocations,
    required this.onOpenInsights,
    required this.onOpenPrivacy,
    required this.onOpenAccounts,
  });

  final CoreController core;
  final AppSettings settings;
  final VoidCallback onOpenLocations;
  final VoidCallback onOpenInsights;
  final VoidCallback onOpenPrivacy;
  final VoidCallback onOpenAccounts;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _busy = false;

  CoreController get core => widget.core;
  AppSettings get settings => widget.settings;

  Future<void> _toggle() async {
    final status = core.status;
    if (status == null) return;
    if ((core.accounts?.accounts ?? const []).isEmpty) {
      widget.onOpenAccounts();
      return;
    }
    setState(() => _busy = true);
    try {
      await core.setOn(!status.proxyOn);
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _place(CoreStatus status) {
    if (status.selection == 'fastest') return 'Fastest route';
    if (status.selectionName.isNotEmpty) return status.selectionName;
    final proxy = status.proxy;
    if (proxy != null && proxy.cityName.isNotEmpty) {
      return '${proxy.cityName}, ${proxy.countryName}';
    }
    if (proxy != null && proxy.countryName.isNotEmpty) {
      return proxy.countryName;
    }
    return 'Automatic route';
  }

  String _code(CoreStatus status) {
    if (status.selection.length == 2) return status.selection;
    return status.proxy?.countryCode ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([core, settings]),
      builder: (context, _) {
        final status = core.status;
        if (status == null) return const SizedBox.shrink();
        final on = status.proxyOn;
        final confirmed = status.confirmedBy(core.lastTest);
        final connecting = on && !confirmed;
        final test = core.lastTest;
        final account = status.activeAccount;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
          children: [
            Row(
              children: [
                const BrandMark(size: 35, tagline: 'private by design'),
                const Spacer(),
                _TopAction(
                  icon: Icons.person_outline_rounded,
                  tooltip: 'Accounts',
                  badge: (core.accounts?.accounts ?? const []).any(
                    (a) => a.enabled && a.needsSignIn,
                  ),
                  onTap: widget.onOpenAccounts,
                ),
              ],
            ),
            const SizedBox(height: 17),
            _StatusConsole(
              status: status,
              on: on,
              confirmed: confirmed,
              connecting: connecting,
              busy: _busy || core.switchingProxy,
              place: _place(status),
              code: _code(status),
              onToggle: _toggle,
              onChooseLocation: widget.onOpenLocations,
            ),
            if (settings.showHomeMetrics) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'Latency',
                      value: test == null || !test.ok
                          ? '—'
                          : '${test.responseMs > 0 ? test.responseMs : test.totalMs} ms',
                      icon: Icons.network_ping_rounded,
                      color: _latencyColor(test),
                      detail: confirmed ? 'live sample' : 'standby',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricTile(
                      label: 'Down',
                      value: formatRate(status.traffic?.downRate ?? 0),
                      icon: Icons.south_west_rounded,
                      color: theme.colorScheme.primary,
                      detail: formatBytes(status.traffic?.down ?? 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MetricTile(
                      label: 'Up',
                      value: formatRate(status.traffic?.upRate ?? 0),
                      icon: Icons.north_east_rounded,
                      color: theme.colorScheme.secondary,
                      detail: formatBytes(status.traffic?.up ?? 0),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _RouteBoard(
              status: status,
              place: _place(status),
              code: _code(status),
              showPublicIp: settings.showPublicIp,
              onTap: widget.onOpenLocations,
            ),
            const SizedBox(height: 12),
            _CommandDeck(
              onSmart: () async {
                await core.setLocation('fastest');
                if (!on) await core.setOn(true);
              },
              onLocations: widget.onOpenLocations,
              onHealth: () async {
                await core.runTest();
                if (context.mounted) {
                  toast(
                    context,
                    core.lastTest?.ok == true
                        ? 'Route check passed'
                        : 'Route check did not pass',
                  );
                }
              },
              onAccounts: widget.onOpenAccounts,
              accountCount: core.accounts?.accounts.length ?? 0,
            ),
            if (account != null) ...[
              const SizedBox(height: 12),
              _AllowancePanel(
                account: account,
                threshold: core.accounts?.thresholdPercent ?? 0,
                onManage: widget.onOpenAccounts,
              ),
            ],
            const SizedBox(height: 12),
            _GuardPanel(status: status, onTap: widget.onOpenPrivacy),
            const SizedBox(height: 12),
            SectionCard(
              title: 'Connection details',
              icon: Icons.tune_rounded,
              trailing: TextButton(
                onPressed: widget.onOpenInsights,
                child: const Text('View activity'),
              ),
              child: Column(
                children: [
                  _DataRow(
                    label: 'Transport',
                    value: switch (status.proxy?.transport ?? '') {
                      'h3' => 'HTTP/3',
                      'h2' => 'HTTP/2',
                      'h1' => 'HTTP/1.1',
                      _ => 'Automatic',
                    },
                  ),
                  _DataRow(
                    label: 'Exit address',
                    value: settings.showPublicIp
                        ? (status.exit?.ipv4.isNotEmpty == true
                              ? status.exit!.ipv4
                              : 'Pending')
                        : 'Private',
                  ),
                  _DataRow(
                    label: 'Upstream',
                    value: status.proxy?.upstream.isNotEmpty == true
                        ? status.proxy!.upstream
                        : 'Direct',
                  ),
                  _DataRow(
                    label: 'Session',
                    value: status.proxy?.startedAt == null
                        ? '—'
                        : formatDuration(
                            AppLocalizations.of(context),
                            DateTime.now().difference(status.proxy!.startedAt!),
                          ),
                    last: true,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Color _latencyColor(ConnectionTest? test) {
    if (test == null || !test.ok) return StatusColors.idle;
    final ms = test.responseMs > 0 ? test.responseMs : test.totalMs;
    if (ms < 180) return StatusColors.good;
    if (ms < 450) return StatusColors.busy;
    return StatusColors.bad;
  }
}

class _TopAction extends StatelessWidget {
  const _TopAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Badge(
              isLabelVisible: badge,
              smallSize: 7,
              child: Icon(icon, size: 21, color: scheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusConsole extends StatelessWidget {
  const _StatusConsole({
    required this.status,
    required this.on,
    required this.confirmed,
    required this.connecting,
    required this.busy,
    required this.place,
    required this.code,
    required this.onToggle,
    required this.onChooseLocation,
  });

  final CoreStatus status;
  final bool on;
  final bool confirmed;
  final bool connecting;
  final bool busy;
  final String place;
  final String code;
  final VoidCallback onToggle;
  final VoidCallback onChooseLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final failed = status.connectFailure.isNotEmpty;
    final title = confirmed
        ? 'Your connection is private'
        : connecting
        ? 'Finding a safe route…'
        : failed
        ? 'Let’s get you reconnected'
        : on
        ? 'Opening your private lane…'
        : 'Ready when you are';
    final subtitle = confirmed
        ? 'Everything leaving this device is travelling through your encrypted route.'
        : connecting
        ? 'Checking the exit and making sure the tunnel answers.'
        : failed
        ? 'Pick another place or run a quick route check.'
        : 'One tap turns this network into your own private space.';
    final badgeColor = confirmed
        ? const Color(0xFFA7F3D0)
        : connecting
        ? const Color(0xFFFFD9A0)
        : failed
        ? const Color(0xFFFFB4AB)
        : Colors.white;
    final activeGradient = [
      scheme.primary,
      Color.lerp(scheme.primary, scheme.secondary, 0.58) ?? scheme.primary,
    ];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: on
              ? activeGradient
              : const [Color(0xFF454052), Color(0xFF2C2934)],
        ),
        boxShadow: [
          BoxShadow(
            color: (on ? scheme.primary : Colors.black).withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -54,
            top: -72,
            child: Container(
              width: 205,
              height: 205,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            right: 34,
            bottom: -80,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 24,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(
                      confirmed
                          ? 'Protected'
                          : connecting
                          ? 'Connecting'
                          : failed
                          ? 'Needs attention'
                          : on
                          ? 'Starting'
                          : 'Not connected',
                      color: badgeColor,
                      icon: confirmed
                          ? Icons.verified_rounded
                          : connecting
                          ? Icons.sync_rounded
                          : failed
                          ? Icons.error_outline_rounded
                          : Icons.circle_outlined,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(99),
                          child: InkWell(
                            onTap: onChooseLocation,
                            borderRadius: BorderRadius.circular(99),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CountryFlag(code: code, width: 22),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 126,
                                      ),
                                      child: Text(
                                        place,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.expand_more_rounded,
                                    size: 17,
                                    color: Colors.white70,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 54,
                        child: FilledButton.icon(
                          onPressed: busy ? null : onToggle,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF302A3D),
                            disabledBackgroundColor: Colors.white.withValues(
                              alpha: 0.35,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          icon: busy || connecting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF302A3D),
                                  ),
                                )
                              : Icon(
                                  on
                                      ? Icons.power_settings_new_rounded
                                      : Icons.arrow_forward_rounded,
                                  size: 21,
                                ),
                          label: Text(
                            busy
                                ? 'One moment…'
                                : on
                                ? 'Disconnect'
                                : 'Connect now',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.13),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Icon(
                        confirmed
                            ? Icons.lock_rounded
                            : Icons.lock_open_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteBoard extends StatelessWidget {
  const _RouteBoard({
    required this.status,
    required this.place,
    required this.code,
    required this.showPublicIp,
    required this.onTap,
  });

  final CoreStatus status;
  final String place;
  final String code;
  final bool showPublicIp;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final active = status.proxyOn;
    return SectionCard(
      title: 'Your route',
      icon: Icons.route_rounded,
      trailing: StatusBadge(
        active ? 'Online' : 'Idle',
        color: active ? StatusColors.good : StatusColors.idle,
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Row(
              children: [
                _RouteNode(
                  icon: Icons.smartphone_rounded,
                  label: 'This device',
                  color: scheme.secondary,
                ),
                Expanded(child: _RouteLine(active: active)),
                CountryFlag(code: code, width: 30),
                Expanded(child: _RouteLine(active: active)),
                _RouteNode(
                  icon: Icons.public_rounded,
                  label: 'Internet',
                  color: scheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: Text(
                    place,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  showPublicIp
                      ? (status.exit?.ipv4.isNotEmpty == true
                            ? status.exit!.ipv4
                            : 'Resolving exit')
                      : 'Tap to change route',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: scheme.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteNode extends StatelessWidget {
  const _RouteNode({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 19, color: color),
      ),
      const SizedBox(height: 5),
      Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 7.5,
          letterSpacing: 0.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 30,
    child: CustomPaint(
      painter: _RouteLinePainter(
        color: active
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.outline,
        active: active,
      ),
    ),
  );
}

class _RouteLinePainter extends CustomPainter {
  _RouteLinePainter({required this.color, required this.active});

  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final line = Paint()
      ..color = color.withValues(alpha: active ? 0.55 : 0.28)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    final dot = Paint()..color = color.withValues(alpha: active ? 0.95 : 0.4);
    for (var x = 5.0; x < size.width; x += 18) {
      canvas.drawCircle(Offset(x, y), active ? 2.2 : 1.6, dot);
    }
    if (active) {
      canvas.drawCircle(Offset(size.width / 2, y), 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _RouteLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.active != active;
}

class _CommandDeck extends StatelessWidget {
  const _CommandDeck({
    required this.onSmart,
    required this.onLocations,
    required this.onHealth,
    required this.onAccounts,
    required this.accountCount,
  });

  final VoidCallback onSmart;
  final VoidCallback onLocations;
  final VoidCallback onHealth;
  final VoidCallback onAccounts;
  final int accountCount;

  @override
  Widget build(BuildContext context) {
    final commands = [
      (Icons.bolt_rounded, 'Fastest route', 'Lowest latency', onSmart),
      (Icons.public_rounded, 'Browse places', 'Pick a country', onLocations),
      (
        Icons.monitor_heart_outlined,
        'Health check',
        'Test this connection',
        onHealth,
      ),
      (
        Icons.people_outline_rounded,
        'Accounts',
        '$accountCount saved',
        onAccounts,
      ),
    ];
    return SectionCard(
      title: 'Shortcuts',
      icon: Icons.auto_awesome_rounded,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth > 520;
          return GridView.count(
            crossAxisCount: wide ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: wide ? 1.1 : 1.65,
            children: [
              for (var i = 0; i < commands.length; i++)
                _CommandTile(
                  index: i + 1,
                  icon: commands[i].$1,
                  title: commands[i].$2,
                  subtitle: commands[i].$3,
                  onTap: commands[i].$4,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CommandTile extends StatelessWidget {
  const _CommandTile({
    required this.index,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final int index;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 18, color: scheme.primary),
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  letterSpacing: 0,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllowancePanel extends StatelessWidget {
  const _AllowancePanel({
    required this.account,
    required this.threshold,
    required this.onManage,
  });

  final Account account;
  final double threshold;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final usage = account.usage;
    final fraction = usage == null || usage.unlimited || usage.limitBytes == 0
        ? 0.0
        : (usage.usedBytes / usage.limitBytes).clamp(0.0, 1.0);
    return SectionCard(
      title: 'Data allowance',
      icon: Icons.donut_small_rounded,
      trailing: TextButton(onPressed: onManage, child: const Text('Manage')),
      child: usage == null
          ? Text(
              'Usage has not been read for this identity yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          : usage.unlimited
          ? Row(
              children: [
                Icon(Icons.all_inclusive_rounded, color: scheme.primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('This identity has no monthly data cap.'),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        account.email.isEmpty ? account.name : account.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${(fraction * 100).round()}%',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 8,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${formatBytes(usage.usedBytes)} / ${formatBytes(usage.limitBytes)}'
                  '${threshold > 0 ? '  ·  switch at ${threshold.round()}%' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
    );
  }
}

class _GuardPanel extends StatelessWidget {
  const _GuardPanel({required this.status, required this.onTap});

  final CoreStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final checks = [
      ('Tunnel', status.confirmedBy(status.lastTest)),
      ('WARP', status.warpOn),
      ('DNS', true),
    ];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                scheme.primary.withValues(alpha: 0.10),
                scheme.secondary.withValues(alpha: 0.06),
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Protection layers',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        for (final check in checks)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                check.$2
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 12,
                                color: check.$2
                                    ? StatusColors.good
                                    : scheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                check.$1,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({required this.label, required this.value, this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(
                bottom: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
