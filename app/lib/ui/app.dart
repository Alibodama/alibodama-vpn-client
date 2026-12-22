import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../l10n/app_localizations.dart';
import 'accounts_page.dart';
import 'design.dart';
import 'diagnostics_page.dart';
import 'focus_ring.dart';
import 'home_page.dart';
import 'insights_page.dart';
import 'locations_page.dart';
import 'privacy_page.dart';
import 'settings_page.dart';
import 'still_when_hidden.dart';
import 'welcome_page.dart';

/// The root widget: Alibodama's theme, localization, and responsive shell.
class VpnApp extends StatelessWidget {
  const VpnApp({
    super.key,
    required this.core,
    required this.settings,
    this.navigatorKey,
  });

  final CoreController core;
  final AppSettings settings;
  final GlobalKey<NavigatorState>? navigatorKey;

  static const localizationsDelegates = [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => MaterialApp(
      navigatorKey: navigatorKey,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: (locales, _) =>
          AppSettings.localeOf(AppSettings.languageForList(locales)),
      localizationsDelegates: localizationsDelegates,
      builder: (context, child) {
        final locale = Localizations.localeOf(context);
        final dark = switch (settings.themeMode) {
          ThemeMode.dark => true,
          ThemeMode.light => false,
          ThemeMode.system =>
            MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        final theme = dark
            ? AlibodamaTheme.dark(settings.accent, locale)
            : AlibodamaTheme.light(settings.accent, locale);
        return Theme(
          data: theme,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const [Color(0xFF131218), Color(0xFF1A1621)]
                    : const [Color(0xFFFAF8F4), Color(0xFFF0EADF)],
              ),
            ),
            child: FocusRing(
              atStart: Platform.isAndroid && AndroidCore.isTv,
              child: StillWhenHidden(
                child: Platform.isAndroid && AndroidCore.isTv
                    ? Shortcuts(shortcuts: _tvArrows, child: child!)
                    : child!,
              ),
            ),
          ),
        );
      },
      home: Shell(core: core, settings: settings),
    ),
  );
}

const _tvArrows = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
    TraversalDirection.up,
    ignoreTextFields: false,
  ),
  SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
    TraversalDirection.down,
    ignoreTextFields: false,
  ),
};

class Shell extends StatefulWidget {
  const Shell({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    AndroidCore.homeRequests.addListener(_openHome);
  }

  void _openHome() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _tab = 0);
  }

  @override
  void dispose() {
    AndroidCore.homeRequests.removeListener(_openHome);
    super.dispose();
  }

  void go(int tab) => setState(() => _tab = tab);

  void openAccounts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AccountsPage(core: widget.core, settings: widget.settings),
      ),
    );
  }

  void openDiagnostics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DiagnosticsPage(core: widget.core),
      ),
    );
  }

  static const _labels = ['Home', 'Activity', 'Places', 'Privacy', 'Settings'];

  static const _icons = [
    (Icons.home_outlined, Icons.home_rounded),
    (Icons.insights_outlined, Icons.insights_rounded),
    (Icons.explore_outlined, Icons.explore_rounded),
    (Icons.verified_user_outlined, Icons.verified_user_rounded),
    (Icons.settings_outlined, Icons.settings_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final core = widget.core;
    final settings = widget.settings;
    return ListenableBuilder(
      listenable: core,
      builder: (context, _) {
        final status = core.status;
        if (settings.firstRun && status != null) {
          return WelcomePage(core: core, settings: settings);
        }
        final needsAttention = (core.accounts?.accounts ?? const [])
            .where((a) => a.enabled && a.needsSignIn)
            .length;
        final pages = [
          HomePage(
            core: core,
            settings: settings,
            onOpenLocations: () => go(2),
            onOpenInsights: () => go(1),
            onOpenPrivacy: () => go(3),
            onOpenAccounts: openAccounts,
          ),
          InsightsPage(core: core, settings: settings),
          LocationsPage(core: core, settings: settings),
          PrivacyPage(core: core, settings: settings),
          SettingsPage(
            core: core,
            settings: settings,
            onOpenAccounts: openAccounts,
            onOpenDiagnostics: openDiagnostics,
          ),
        ];
        final content = status == null
            ? NoCoreView(core: core)
            : Column(
                children: [
                  if (core.unavailable != null) const _LostBanner(),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: KeyedSubtree(
                        key: ValueKey(_tab),
                        child: pages[_tab],
                      ),
                    ),
                  ),
                ],
              );
        final phone =
            Platform.isAndroid || MediaQuery.sizeOf(context).width < 760;
        if (phone) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(bottom: false, child: content),
            bottomNavigationBar: status == null
                ? null
                : AlibodamaDock(
                    selected: _tab,
                    labels: _labels,
                    icons: _icons,
                    attention: needsAttention,
                    onSelected: go,
                  ),
          );
        }
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Row(
            children: [
              AlibodamaSidebar(
                selected: _tab,
                labels: _labels,
                icons: _icons,
                attention: needsAttention,
                version: core.status?.version ?? '',
                onSelected: go,
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A friendly, full-width bottom bar. All five destinations are named at
/// once; the active one sits in a soft colour pill rather than a tiny
/// floating console.
class AlibodamaDock extends StatelessWidget {
  const AlibodamaDock({
    super.key,
    required this.selected,
    required this.labels,
    required this.icons,
    required this.attention,
    required this.onSelected,
  });

  final int selected;
  final List<String> labels;
  final List<(IconData, IconData)> icons;
  final int attention;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? const Color(0xFF1B1920)
            : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.65)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 24,
            offset: const Offset(0, -7),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 9, 8, 7),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: _DockItem(
                    label: labels[i],
                    icon: selected == i ? icons[i].$2 : icons[i].$1,
                    selected: selected == i,
                    badge: i == 0 && attention > 0 ? attention : 0,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 32,
              decoration: BoxDecoration(
                color: selected
                    ? scheme.primary.withValues(alpha: 0.13)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A compact, friendly rail for wide windows: brand first, then five
/// labelled destinations. No numbered "workspace" menu.
class AlibodamaSidebar extends StatelessWidget {
  const AlibodamaSidebar({
    super.key,
    required this.selected,
    required this.labels,
    required this.icons,
    required this.attention,
    required this.version,
    required this.onSelected,
  });

  final int selected;
  final List<String> labels;
  final List<(IconData, IconData)> icons;
  final int attention;
  final String version;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: 100,
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? const Color(0xFF18161D)
            : const Color(0xFFF0ECE5),
        border: Border(
          right: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 22),
            const BrandMark(size: 38, wordmark: false),
            const SizedBox(height: 26),
            for (var i = 0; i < labels.length; i++)
              _RailItem(
                label: labels[i],
                icon: selected == i ? icons[i].$2 : icons[i].$1,
                selected: selected == i,
                badge: i == 0 && attention > 0 ? attention : 0,
                onTap: () => onSelected(i),
              ),
            const Spacer(),
            if (version.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  'v$version',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 9,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.11)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: Icon(
                  icon,
                  size: 23,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LostBanner extends StatelessWidget {
  const _LostBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        children: [
          Icon(
            Icons.link_off_rounded,
            size: 18,
            color: scheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'The core connection was interrupted. Trying again…',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown while the local core has not answered yet, or cannot start.
class NoCoreView extends StatelessWidget {
  const NoCoreView({super.key, required this.core});

  final CoreController core;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final problem = core.unavailable;
    final portTaken =
        problem != null &&
        (problem.problem == CoreProblem.portInUse ||
            problem.problem == CoreProblem.refused);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (problem == null ||
                  problem.problem == CoreProblem.starting) ...[
                const BrandMark(size: 66, wordmark: false),
                const SizedBox(height: 24),
                const CircularProgressIndicator(),
                const SizedBox(height: 18),
                Text(
                  'Starting your private network…',
                  style: theme.textTheme.titleMedium,
                ),
              ] else ...[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.power_off_rounded,
                    size: 34,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'The VPN core is not answering',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  problem.detail.isEmpty
                      ? 'Alibodama could not reach its local core. Start it again, or check the app logs.'
                      : problem.detail,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    if (portTaken && core.moveStoppedCore != null)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final port = await promptPort(context);
                          if (port != null) await core.setAppPort(port);
                        },
                        icon: const Icon(Icons.settings_ethernet_rounded),
                        label: const Text('Change port'),
                      ),
                    FilledButton.icon(
                      onPressed: core.retry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<int?> promptPort(BuildContext context) => showDialog<int>(
  context: context,
  builder: (context) {
    final controller = TextEditingController();
    return AlertDialog(
      title: const Text('Core API port'),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(hintText: '10820'),
        onSubmitted: (value) => Navigator.pop(context, int.tryParse(value)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, int.tryParse(controller.text)),
          child: const Text('Use port'),
        ),
      ],
    );
  },
);
