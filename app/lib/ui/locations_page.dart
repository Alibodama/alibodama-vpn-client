import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/core_controller.dart';
import '../core/models.dart';
import 'design.dart';
import 'widgets.dart' show CountryFlag, StatusColors;

/// A map-like location browser: smart routes first, pinned countries next,
/// then every exit sorted by real latency. Search and favourites are local.
class LocationsPage extends StatefulWidget {
  const LocationsPage({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<LocationsPage> createState() => _LocationsPageState();
}

class _LocationsPageState extends State<LocationsPage> {
  final _search = TextEditingController();
  StreamSubscription<PingEvent>? _ping;
  LocationList? _list;
  bool _loading = true;
  bool _testing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ping?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.core.call((api) => api.locations());
      if (mounted) setState(() => _list = list);
    } on Exception catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _testAll() async {
    if (_testing) return;
    setState(() {
      _testing = true;
      _error = null;
    });
    await _ping?.cancel();
    final stream = await widget.core.call(
      (api) async => api.pingLocationsLive(const [], fresh: true),
    );
    _ping = stream.listen(
      (event) {
        if (!mounted) return;
        if (event.type == 'result' && event.result != null) {
          setState(() => _list = event.result);
        } else if (event.type == 'error') {
          setState(() => _error = event.error);
        }
      },
      onError: (Object e) {
        if (mounted) setState(() => _error = '$e');
      },
      onDone: () {
        if (mounted) setState(() => _testing = false);
      },
    );
  }

  Future<void> _select(String code) async {
    try {
      await widget.core.setLocation(code);
      if (mounted) {
        toast(
          context,
          code == 'fastest'
              ? 'Fastest route selected'
              : code.isEmpty
              ? 'Recommended route selected'
              : 'Location selected',
        );
      }
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  List<Location> get _filtered {
    final query = _search.text.trim().toLowerCase();
    final all = [...?_list?.locations];
    final filtered = query.isEmpty
        ? all
        : [
            for (final location in all)
              if ('${location.name} ${location.city} ${location.code} ${location.server}'
                  .toLowerCase()
                  .contains(query))
                location,
          ];
    filtered.sort((a, b) {
      final af = widget.settings.isFavorite(a.code) ? 0 : 1;
      final bf = widget.settings.isFavorite(b.code) ? 0 : 1;
      if (af != bf) return af - bf;
      if (a.answered != b.answered) return a.answered ? -1 : 1;
      if (a.answered && b.answered) return a.pingMs.compareTo(b.pingMs);
      return a.name.compareTo(b.name);
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final selection = widget.core.status?.selection ?? '';
    return ListenableBuilder(
      listenable: Listenable.merge([widget.core, widget.settings]),
      builder: (context, _) {
        final locations = _filtered;
        final favorites = locations
            .where((l) => widget.settings.isFavorite(l.code))
            .toList();
        return RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Search a country, city or code',
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
              const SizedBox(height: 22),
              PageIntro(
                title: 'Where to next?',
                subtitle: 'Pick a country or let Alibodama choose. Every number is a real measurement.',
                action: IconButton.filledTonal(
                  tooltip: 'Measure all locations',
                  onPressed: _testing ? null : _testAll,
                  icon: _testing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.speed_rounded),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SmartRoute(
                      icon: Icons.auto_awesome_rounded,
                      title: 'Chosen for you',
                      subtitle: 'A healthy automatic route',
                      selected: selection.isEmpty,
                      onTap: () => _select(''),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SmartRoute(
                      icon: Icons.bolt_rounded,
                      title: 'Fastest right now',
                      subtitle: 'The lowest measured delay',
                      selected: selection == 'fastest',
                      onTap: () => _select('fastest'),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                ErrorBanner(_error!, onRetry: _load),
              ],
              if (_testing) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: const LinearProgressIndicator(minHeight: 5),
                ),
                const SizedBox(height: 7),
                Text(
                  'Measuring every route through the tunnel…',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (favorites.isNotEmpty) ...[
                const SizedBox(height: 24),
                const _SectionLabel(
                  icon: Icons.favorite_rounded,
                  title: 'Your favourites',
                ),
                const SizedBox(height: 10),
                for (final location in favorites)
                  _LocationTile(
                    location: location,
                    selected: selection == location.code,
                    favorite: true,
                    onTap: () => _select(location.code),
                    onFavorite: () =>
                        widget.settings.toggleFavorite(location.code),
                  ),
              ],
              const SizedBox(height: 24),
              _SectionLabel(
                icon: Icons.language_rounded,
                title: 'Browse every place',
                trailing: _list?.pingedAt == null
                    ? null
                    : Text(
                        _list!.pingedThroughWarp
                            ? 'Measured via WARP'
                            : 'Measured through tunnel',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (locations.isEmpty)
                SectionCard(
                  child: EmptyState(
                    icon: Icons.travel_explore_rounded,
                    title: _search.text.isEmpty
                        ? 'No locations available'
                        : 'No matching location',
                    message: _search.text.isEmpty
                        ? 'Connect an account, then refresh this list.'
                        : 'Try a different country or city name.',
                    action: _search.text.isEmpty
                        ? FilledButton.tonalIcon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Refresh'),
                          )
                        : null,
                  ),
                )
              else
                for (final location in locations)
                  _LocationTile(
                    location: location,
                    selected: selection == location.code,
                    favorite: widget.settings.isFavorite(location.code),
                    onTap: () => _select(location.code),
                    onFavorite: () =>
                        widget.settings.toggleFavorite(location.code),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.title, this.trailing});

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 17, color: theme.colorScheme.primary),
        const SizedBox(width: 7),
        Text(title, style: theme.textTheme.titleSmall),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

class _SmartRoute extends StatelessWidget {
  const _SmartRoute({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: selected
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.68)
          : null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 19,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
              const SizedBox(height: 15),
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationTile extends StatelessWidget {
  const _LocationTile({
    required this.location,
    required this.selected,
    required this.favorite,
    required this.onTap,
    required this.onFavorite,
  });

  final Location location;
  final bool selected;
  final bool favorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final latency = location.answered
        ? '${location.pingMs} ms'
        : location.pingError.isNotEmpty
        ? 'Unavailable'
        : 'Not measured';
    final latencyColor = !location.answered
        ? theme.colorScheme.onSurfaceVariant
        : location.pingMs < 180
        ? StatusColors.good
        : location.pingMs < 450
        ? StatusColors.busy
        : StatusColors.bad;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Card(
        color: selected
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.48)
            : null,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            child: Row(
              children: [
                CountryFlag(code: location.code, width: 42),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (location.city.isNotEmpty) location.city,
                          if (location.server.isNotEmpty) location.server,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      latency,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: latencyColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (location.cached)
                      Text(
                        'cached',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                IconButton(
                  tooltip: favorite ? 'Unpin location' : 'Pin location',
                  onPressed: onFavorite,
                  icon: Icon(
                    favorite ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                    size: 19,
                    color: favorite
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
