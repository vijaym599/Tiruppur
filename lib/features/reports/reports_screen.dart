import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';

import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final _payments = PaymentRepository();
  final _subs = SubmissionRepository();

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isManager = app.isManager;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reports),
        bottom: isManager
            ? TabBar(
                controller: _tab,
                tabs: [
                  Tab(text: l10n.weekly),
                  Tab(text: l10n.workerWise),
                  Tab(text: l10n.operationReport),
                  Tab(text: l10n.styleWise),
                ],
              )
            : null,
      ),
      body: isManager
          ? TabBarView(
              controller: _tab,
              children: [
                _WeeklyReport(repo: _payments),
                _WorkerReport(repo: _payments),
                _OperationReport(subRepo: _subs),
                _StyleReport(subRepo: _subs),
              ],
            )
          : _WorkerSelfReport(
              workerId: app.currentUser?.workerId,
              payments: _payments,
              subs: _subs,
            ),
    );
  }
}

class _WeeklyReport extends StatelessWidget {
  final PaymentRepository repo;
  const _WeeklyReport({required this.repo});
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final week = AppUtils.weekKey(DateTime.now());
    return FutureBuilder<List<Map<String, Object?>>>(
      future: repo.weeklySummaries(weekKey: week),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
        final items = snap.data ?? [];
        final total = items.fold<double>(
          0,
          (s, r) => s + (r['gross_amount'] as num).toDouble(),
        );
        final pieces = items.fold<int>(
          0,
          (s, r) => s + (r['approved_pieces'] as num).toInt(),
        );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current week ($week)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('Approved pieces: $pieces'),
                  Text('Approved earnings: ${AppUtils.formatCurrency(total)}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const EmptyState(
                icon: Icons.insights_outlined,
                title: 'No approved production this week',
                message: 'Approved submissions will appear here.',
              )
            else
              ...items.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: ListTile(
                      title: Text(r['worker_name'] as String),
                      subtitle: Text('${r['approved_pieces']} pieces'),
                      trailing: Text(
                        AppUtils.formatCurrency(
                          (r['gross_amount'] as num).toDouble(),
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WorkerReport extends StatelessWidget {
  final PaymentRepository repo;
  const _WorkerReport({required this.repo});
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: repo.weeklySummaries(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
        final items = snap.data ?? [];
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.groups_outlined,
            title: 'No worker earnings yet',
            message: 'Approve submissions to see worker-wise reports.',
          );
        }
        // group by worker
        final map = <String, List<Map<String, Object?>>>{};
        for (final r in items) {
          map.putIfAbsent(r['worker_name'] as String, () => []).add(r);
        }
        final entries = map.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: entries.map((e) {
            final total = e.value.fold<double>(
              0,
              (s, r) => s + (r['gross_amount'] as num).toDouble(),
            );
            final pieces = e.value.fold<int>(
              0,
              (s, r) => s + (r['approved_pieces'] as num).toInt(),
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.key,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          AppUtils.formatCurrency(total),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$pieces approved pieces across ${e.value.length} week(s)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _OperationReport extends StatelessWidget {
  final SubmissionRepository subRepo;
  const _OperationReport({required this.subRepo});
  @override
  Widget build(BuildContext context) {
    // Reuse listForReview (all approved) and aggregate client-side for simplicity.
    return FutureBuilder<List<Map<String, Object?>>>(
      future: subRepo.listForReview(status: 'approved'),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
        final items = snap.data ?? [];
        if (items.isEmpty) {
          return const EmptyState(
            icon: Icons.build_outlined,
            title: 'No approved operation data',
            message: 'Approved submissions will be grouped by operation here.',
          );
        }
        final agg = <String, Map<String, num>>{};
        for (final r in items) {
          final name = r['operation_name'] as String;
          final qty =
              (r['approved_quantity'] as num?)?.toInt() ??
              (r['quantity'] as num).toInt();
          final amount = qty * (r['rate_snapshot'] as num).toDouble();
          agg.putIfAbsent(name, () => {'pieces': 0, 'amount': 0.0});
          agg[name]!['pieces'] = (agg[name]!['pieces'] ?? 0) + qty;
          agg[name]!['amount'] = (agg[name]!['amount'] ?? 0) + amount;
        }
        final entries = agg.entries.toList()
          ..sort(
            (a, b) =>
                (b.value['amount'] as num).compareTo(a.value['amount'] as num),
          );
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final e = entries[i];
            return AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                title: Text(e.key),
                subtitle: Text('${e.value['pieces']} approved pieces'),
                trailing: Text(
                  AppUtils.formatCurrency(
                    (e.value['amount'] as num).toDouble(),
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _WorkerSelfReport extends StatelessWidget {
  final String? workerId;
  final PaymentRepository payments;
  final SubmissionRepository subs;
  const _WorkerSelfReport({
    required this.workerId,
    required this.payments,
    required this.subs,
  });
  @override
  Widget build(BuildContext context) {
    if (workerId == null) {
      return const EmptyState(
        icon: Icons.person_off_outlined,
        title: 'No worker profile linked',
        message: 'Ask the manager to link this login to a worker record.',
      );
    }
    final actor = context.read<AppState>().currentUser;
    return FutureBuilder<Map<String, Object?>>(
      future: payments.workerEarningsSummary(workerId!, actor: actor),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
        final d = snap.data ?? {};
        final approvedAmount = (d['approved_amount'] as num?)?.toDouble() ?? 0;
        final paidAmount = (d['paid_amount'] as num?)?.toDouble() ?? 0;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My report',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Approved pieces: ${(d['approved_pieces'] as num?)?.toInt() ?? 0}',
                  ),
                  Text(
                    'Pending pieces: ${(d['pending_pieces'] as num?)?.toInt() ?? 0}',
                  ),
                  Text(
                    'Approved earnings: ${AppUtils.formatCurrency(approvedAmount)}',
                  ),
                  Text('Paid: ${AppUtils.formatCurrency(paidAmount)}'),
                  Text(
                    'Balance: ${AppUtils.formatCurrency(approvedAmount - paidAmount)}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Recent submissions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, Object?>>>(
              future: subs.listForWorker(workerId!, actor: actor),
              builder: (context, s2) {
                if (!s2.hasData) {
                  return const SizedBox(height: 80, child: LoadingView());
                }
                final items = (s2.data ?? []).take(10).toList();
                if (items.isEmpty) {
                  return const AppCard(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No submissions yet.'),
                    ),
                  );
                }
                return Column(
                  children: items
                      .map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: ListTile(
                              title: Text(
                                '${r['operation_name']} ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€šÃ‚Â¢ ${r['style_name']}',
                              ),
                              subtitle: Text(
                                '${r['work_date']} ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€šÃ‚Â¢ Qty ${r['quantity']}',
                              ),
                              trailing: Text(r['status'] as String),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
