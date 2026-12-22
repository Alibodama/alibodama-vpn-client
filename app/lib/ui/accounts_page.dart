import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/models.dart';
import 'backup.dart';
import 'browser_signin.dart';
import 'design.dart';
import 'format.dart';
import 'signin_dialog.dart';
import 'widgets.dart' show StatusColors;

/// Accounts as a stack of identity cards rather than a settings list.
class AccountsPage extends StatefulWidget {
  const AccountsPage({super.key, required this.core, required this.settings});

  final CoreController core;
  final AppSettings settings;

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.core.refreshStaleQuotas(),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on CoreApiException catch (e) {
      if (mounted) toast(context, e.message);
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _signInAgain(Account account) async {
    final api = widget.core.api;
    if (api == null) return;
    try {
      final started = await api.startSignInAgain(account.id);
      if (mounted) {
        await showSignInDialog(context, widget.core, started: started);
      }
    } on CoreApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 409) {
        await startAddAccount(
          context,
          widget.core,
          widget.settings,
          email: account.email,
        );
      } else {
        toast(context, e.message);
      }
    } on Exception catch (e) {
      if (mounted) toast(context, '$e');
    }
  }

  Future<void> _remove(Account account) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this account?'),
        content: Text(
          '${account.email.isEmpty ? account.name : account.email} will be removed from Alibodama. Its Firefox Account is not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: StatusColors.bad),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes == true) await _run(() => widget.core.remove(account));
  }

  Future<void> _threshold(double current) async {
    var value = current <= 0 ? 90.0 : current;
    final result = await showDialog<double>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Automatic account switch'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Move to the next account when this one has used ${value.round()}% of its allowance.',
              ),
              const SizedBox(height: 18),
              Slider(
                value: value,
                min: 50,
                max: 100,
                divisions: 10,
                label: '${value.round()}%',
                onChanged: (v) => setDialogState(() => value = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, value),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    await _run(
      () => widget.core.editSettings((config) {
        final accounts = switch (config['accounts']) {
          final Map<String, Object?> child => child,
          _ => config['accounts'] = <String, Object?>{},
        };
        accounts['switch_threshold_percent'] = result.round();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([widget.core, widget.settings]),
      builder: (context, _) {
        final accounts = widget.core.accounts?.accounts ?? const <Account>[];
        return Scaffold(
          appBar: AppBar(
            title: const Text('Your accounts'),
            actions: [
              BackupMenuButton(core: widget.core),
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Accounts, in your order',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Add more than one and Alibodama moves to the next before a data allowance runs out.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () =>
                        startAddAccount(context, widget.core, widget.settings),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (widget.core.accounts == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (accounts.isEmpty)
                SectionCard(
                  child: EmptyState(
                    icon: Icons.person_add_alt_1_rounded,
                    title: 'No account yet',
                    message: 'Add a Firefox Account to create your private tunnel. Your password is handled by the local core.',
                    action: FilledButton.icon(
                      onPressed: () => startAddAccount(
                        context,
                        widget.core,
                        widget.settings,
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add account'),
                    ),
                  ),
                )
              else
                for (var i = 0; i < accounts.length; i++)
                  _AccountCard(
                    account: accounts[i],
                    first: i == 0,
                    last: i == accounts.length - 1,
                    busy: widget.core.busyAccounts.contains(accounts[i].id),
                    onActivate: () =>
                        _run(() => widget.core.activate(accounts[i])),
                    onToggle: (enabled) => _run(
                      () => widget.core.setEnabled(accounts[i], enabled),
                    ),
                    onRefresh: () =>
                        _run(() => widget.core.refreshQuota(accounts[i])),
                    onSignInAgain: () => _signInAgain(accounts[i]),
                    onRemove: () => _remove(accounts[i]),
                    onMove: (delta) => widget.core.move(accounts[i], delta),
                  ),
              const SizedBox(height: 16),
              SectionCard(
                title: 'How accounts work',
                icon: Icons.tune_rounded,
                child: Column(
                  children: [
                    ChoiceRow<SignInMethod>(
                      icon: Icons.login_rounded,
                      title: 'How to add an account',
                      value: widget.settings.signInMethod,
                      options: const [
                        (
                          SignInMethod.api,
                          'Email and password',
                          'The local core signs in for you',
                        ),
                        (
                          SignInMethod.browser,
                          'In-app browser',
                          'Use Mozilla\'s sign-in page',
                        ),
                      ],
                      onChanged: (value) =>
                          widget.settings.update(signInMethod: value),
                    ),
                    const Divider(),
                    SettingRow(
                      icon: Icons.swap_vert_rounded,
                      title: 'Switch threshold',
                      subtitle: 'When one account runs low, use the next one',
                      trailing: Text(
                        '${(widget.core.accounts?.thresholdPercent ?? 0).round()}%',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      onTap: () => _threshold(
                        widget.core.accounts?.thresholdPercent ?? 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.4,
                  ),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tip: add a second account before you need it. Drag its priority with the arrow actions and Alibodama will use it when the first allowance runs low.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.45,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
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
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.first,
    required this.last,
    required this.busy,
    required this.onActivate,
    required this.onToggle,
    required this.onRefresh,
    required this.onSignInAgain,
    required this.onRemove,
    required this.onMove,
  });

  final Account account;
  final bool first;
  final bool last;
  final bool busy;
  final VoidCallback onActivate;
  final ValueChanged<bool> onToggle;
  final VoidCallback onRefresh;
  final VoidCallback onSignInAgain;
  final VoidCallback onRemove;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final usage = account.usage;
    final fraction = usage == null || usage.unlimited || usage.limitBytes == 0
        ? 0.0
        : (usage.usedBytes / usage.limitBytes).clamp(0.0, 1.0);
    final identity = account.email.isEmpty ? account.name : account.email;
    final initials = identity.isEmpty
        ? '?'
        : identity
              .split(RegExp(r'[\s@._-]+'))
              .where((part) => part.isNotEmpty)
              .take(2)
              .map((part) => part[0].toUpperCase())
              .join();
    final status = account.needsSignIn
        ? ('Sign-in needed', StatusColors.bad)
        : !account.enabled
        ? ('Paused', StatusColors.idle)
        : account.active
        ? ('In use', StatusColors.good)
        : ('Ready', theme.colorScheme.primary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        color: account.active
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.42)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary,
                          theme.colorScheme.primary.withValues(alpha: 0.65),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: busy
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.name.isEmpty
                              ? 'Firefox Account'
                              : account.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          maskEmail(identity),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(
                    status.$1,
                    color: status.$2,
                    icon: account.active
                        ? Icons.check_circle_rounded
                        : account.needsSignIn
                        ? Icons.lock_outline_rounded
                        : null,
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      switch (action) {
                        case 'activate':
                          onActivate();
                        case 'refresh':
                          onRefresh();
                        case 'signin':
                          onSignInAgain();
                        case 'up':
                          onMove(-1);
                        case 'down':
                          onMove(1);
                        case 'remove':
                          onRemove();
                      }
                    },
                    itemBuilder: (context) => [
                      if (!account.active)
                        const PopupMenuItem(
                          value: 'activate',
                          child: Text('Use this account'),
                        ),
                      const PopupMenuItem(
                        value: 'refresh',
                        child: Text('Refresh allowance'),
                      ),
                      if (account.needsSignIn || account.status != 'ready')
                        const PopupMenuItem(
                          value: 'signin',
                          child: Text('Sign in again'),
                        ),
                      PopupMenuItem(
                        value: 'up',
                        enabled: !first,
                        child: const Text('Move up'),
                      ),
                      PopupMenuItem(
                        value: 'down',
                        enabled: !last,
                        child: const Text('Move down'),
                      ),
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: 'remove',
                        child: Text('Remove'),
                      ),
                    ],
                  ),
                ],
              ),
              if (usage != null) ...[
                const SizedBox(height: 15),
                if (usage.unlimited)
                  Row(
                    children: [
                      Icon(
                        Icons.all_inclusive_rounded,
                        size: 17,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 7),
                      const Text('No data limit reported'),
                    ],
                  )
                else
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${formatBytes(usage.usedBytes)} used',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          Text(
                            '${formatBytes(usage.remainingBytes)} left',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 7,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
              ],
              if (account.reason.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        account.reason,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'Priority ${account.position + 1}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    account.enabled ? 'Enabled' : 'Paused',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Switch(value: account.enabled, onChanged: onToggle),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
