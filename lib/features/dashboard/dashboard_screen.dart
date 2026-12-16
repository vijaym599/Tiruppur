import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';
import '../styles/styles_screen.dart';
import '../operations/operations_screen.dart';
import '../workers/workers_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _repo = DashboardRepository();
  late Future<Map<String, Object?>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, Object?>> _load() async {
    final app = context.read<AppState>();
    if (!app.isManager) return {};
    return _repo.managerStats(actor: app.currentUser);
  }

  void _refresh() => setState(() => _future = _load());

  Future<void> _changePassword() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final app = context.read<AppState>();
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final l = AppLocalizations.of(ctx)!;
        return AlertDialog(
          title: Text(l.changePassword),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: current,
                obscureText: true,
                decoration: InputDecoration(labelText: l.currentPassword),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: next,
                obscureText: true,
                decoration: InputDecoration(labelText: l.newPassword),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: InputDecoration(labelText: l.confirmPassword),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.save),
            ),
          ],
        );
      },
    );
    if (ok != true) return;
    if (next.text != confirm.text) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.passwordsDoNotMatch)),
        );
      }
      return;
    }
    final error = await app.changeOwnPassword(
      currentPassword: current.text,
      newPassword: next.text,
    );
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? l10n.passwordChanged)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.currentUser!;
    final t = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboard),
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
          PopupMenuButton<String>(
            onSelected: (v) async {
              final appState = context.read<AppState>();
              if (v == 'logout') {
                await appState.logout();
                return;
              }
              if (v == 'change_password') {
                if (!mounted) return;
                await _changePassword();
                return;
              }
              if (v == 'theme_system') {
                appState.setThemeMode(ThemeMode.system);
              }
              if (v == 'theme_light') {
                appState.setThemeMode(ThemeMode.light);
              }
              if (v == 'theme_dark') {
                appState.setThemeMode(ThemeMode.dark);
              }
              if (v == 'lang_en') {
                appState.setLocale(const Locale('en'));
              }
              if (v == 'lang_ta') {
                appState.setLocale(const Locale('ta'));
              }
            },
            itemBuilder: (context) {
              final l = AppLocalizations.of(context)!;
              return [
                PopupMenuItem(
                  value: 'theme_system',
                  child: Text('${l.theme}: ${l.system}'),
                ),
                PopupMenuItem(
                  value: 'theme_light',
                  child: Text('${l.theme}: ${l.light}'),
                ),
                PopupMenuItem(
                  value: 'theme_dark',
                  child: Text('${l.theme}: ${l.dark}'),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'lang_en',
                  child: Text('${l.language}: ${l.english}'),
                ),
                PopupMenuItem(
                  value: 'lang_ta',
                  child: Text('${l.language}: ${l.tamil}'),
                ),
                if (app.isManager) const PopupMenuDivider(),
                if (app.isManager)
                  PopupMenuItem(
                    value: 'change_password',
                    child: Text(l.changePassword),
                  ),
                const PopupMenuDivider(),
                PopupMenuItem(value: 'logout', child: Text(l.logout)),
              ];
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${l10n.welcome}, ${user.name}',
              style: t.textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              app.isManager ? l10n.managerOverview : l10n.yourWorkOverview,
              style: t.textTheme.bodyMedium?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (app.isManager)
              FutureBuilder<Map<String, Object?>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const SizedBox(height: 220, child: LoadingView());
                  }
                  if (snap.hasError) {
                    return AppCard(
                      child: Text(l10n.couldNotLoadDashboard('${snap.error}')),
                    );
                  }
                  final d = snap.data ?? {};
                  return Column(
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.35,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _StatCard(
                            label: l10n.activeWorkers,
                            value: '${d['workers'] ?? 0}',
                            icon: Icons.groups_outlined,
                            color: t.colorScheme.primary,
                          ),
                          _StatCard(
                            label: l10n.activeStyles,
                            value: '${d['styles'] ?? 0}',
                            icon: Icons.checkroom_outlined,
                            color: Colors.teal,
                          ),
                          _StatCard(
                            label: l10n.openOrders,
                            value: '${d['open_orders'] ?? 0}',
                            icon: Icons.assignment_outlined,
                            color: Colors.indigo,
                          ),
                          _StatCard(
                            label: l10n.pendingApprovals,
                            value: '${d['pending_approvals'] ?? 0}',
                            icon: Icons.fact_check_outlined,
                            color: Colors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppCard(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.currency_rupee,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.thisWeek('${d['week_key'] ?? ''}'),
                                    style: t.textTheme.labelLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.approvedPiecesAndAmount(
                                      AppUtils.formatCurrency(
                                        (d['week_amount'] as num?) ?? 0,
                                      ),
                                      '${d['week_pieces'] ?? 0}',
                                    ),
                                    style: t.textTheme.bodyMedium?.copyWith(
                                      color: t.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              )
            else
              _WorkerWelcomeCard(name: user.name),
            const SizedBox(height: 20),
            if (app.isManager) ...[
              Text(l10n.masterData, style: t.textTheme.titleMedium),
              const SizedBox(height: 10),
              _NavTile(
                icon: Icons.checkroom_outlined,
                title: l10n.garmentStylesTile,
                subtitle: l10n.garmentStylesHint,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StylesScreen()),
                ),
              ),
              const SizedBox(height: 8),
              _NavTile(
                icon: Icons.build_outlined,
                title: l10n.stitchingOperationsTile,
                subtitle: l10n.stitchingOperationsHint,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OperationsScreen()),
                ),
              ),
              const SizedBox(height: 8),
              _NavTile(
                icon: Icons.groups_outlined,
                title: l10n.workersTile,
                subtitle: l10n.workersHint,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const WorkersScreen()),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const Spacer(),
          Text(value, style: t.textTheme.headlineSmall),
          const SizedBox(height: 2),
          Text(
            label,
            style: t.textTheme.bodySmall?.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(icon, color: t.colorScheme.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _WorkerWelcomeCard extends StatelessWidget {
  final String name;
  const _WorkerWelcomeCard({required this.name});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.readyForToday, style: t.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            l10n.workerHint,
            style: t.textTheme.bodyMedium?.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
