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
  final _subs = SubmissionRepository();
  final _filters = _ReportFilters();
  late Future<List<Map<String, Object?>>> _future;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _future = _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<List<Map<String, Object?>>> _load() {
    final app = context.read<AppState>();
    if (!app.isManager) return Future.value([]);
    return _subs.listForReview(status: 'approved', actor: app.currentUser);
  }

  void _reload() => setState(() => _future = _load());

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isManager = app.isManager;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reports),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
            tooltip: l10n.retry,
          ),
        ],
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
          ? _managerBody()
          : _WorkerSelfReport(
              workerId: app.currentUser?.workerId,
              payments: PaymentRepository(),
              subs: _subs,
              onReload: _reload,
            ),
    );
  }

  Widget _managerBody() {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        if (snap.hasError) {
          final l10n = AppLocalizations.of(context)!;
          return ErrorState(
            message: l10n.errorPrefix('${snap.error}'),
            retryLabel: l10n.retry,
            onRetry: _reload,
          );
        }
        final all = snap.data ?? [];
        final options = _ReportOptions(all);
        final rows = _filterRows(
          all,
          _filters,
        ).map((r) => _ApprovedRow(r)).toList();
        return Column(
          children: [
            _ReportFilterBar(
              options: options,
              filters: _filters,
              onChanged: (next) => setState(() {
                _filters
                  ..weekKey = next.weekKey
                  ..workerId = next.workerId
                  ..style = next.style
                  ..operation = next.operation;
              }),
            ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  _WeeklyReport(rows: rows),
                  _WorkerReport(rows: rows),
                  _OperationReport(rows: rows),
                  _StyleReport(rows: rows),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ReportFilters {
  String weekKey = '';
  String workerId = '';
  String style = '';
  String operation = '';

  _ReportFilters copy() {
    final f = _ReportFilters()
      ..weekKey = weekKey
      ..workerId = workerId
      ..style = style
      ..operation = operation;
    return f;
  }
}

class _ReportOption {
  final String value;
  final String label;
  const _ReportOption(this.value, this.label);
}

class _ReportOptions {
  final List<String> weeks = [];
  final List<_ReportOption> workers = [];
  final List<String> styles = [];
  final List<String> operations = [];

  _ReportOptions(List<Map<String, Object?>> rows) {
    final currentWeek = AppUtils.weekKey(DateTime.now());
    for (final r in rows) {
      final week = r['week_key'] as String?;
      if (week != null && !weeks.contains(week)) weeks.add(week);
      final workerId = r['worker_id'] as String?;
      final workerName = r['worker_name'] as String?;
      if (workerId != null &&
          workerName != null &&
          !workers.any((o) => o.value == workerId)) {
        workers.add(_ReportOption(workerId, workerName));
      }
      final style = r['style_name'] as String?;
      if (style != null && !styles.contains(style)) styles.add(style);
      final operation = r['operation_name'] as String?;
      if (operation != null && !operations.contains(operation)) {
        operations.add(operation);
      }
    }
    if (!weeks.contains(currentWeek)) weeks.add(currentWeek);
    weeks.sort((a, b) => b.compareTo(a));
    workers.sort(
      (a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()),
    );
    styles.sort();
    operations.sort();
  }
}

class _ReportFilterBar extends StatelessWidget {
  final _ReportOptions options;
  final _ReportFilters filters;
  final ValueChanged<_ReportFilters> onChanged;

  const _ReportFilterBar({
    required this.options,
    required this.filters,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          _dropdown(
            label: l10n.week,
            allLabel: l10n.allWeeks,
            value: filters.weekKey,
            values: options.weeks.map((v) => _ReportOption(v, v)).toList(),
            onChanged: (v) => _update(weekKey: v),
          ),
          _dropdown(
            label: l10n.worker,
            allLabel: l10n.allWorkers,
            value: filters.workerId,
            values: options.workers,
            onChanged: (v) => _update(workerId: v),
          ),
          _dropdown(
            label: l10n.styles,
            allLabel: l10n.allStyles,
            value: filters.style,
            values: options.styles.map((v) => _ReportOption(v, v)).toList(),
            onChanged: (v) => _update(style: v),
          ),
          _dropdown(
            label: l10n.operation,
            allLabel: l10n.allOperations,
            value: filters.operation,
            values: options.operations.map((v) => _ReportOption(v, v)).toList(),
            onChanged: (v) => _update(operation: v),
          ),
        ],
      ),
    );
  }

  void _update({
    String? weekKey,
    String? workerId,
    String? style,
    String? operation,
  }) {
    final next = filters.copy()
      ..weekKey = weekKey ?? filters.weekKey
      ..workerId = workerId ?? filters.workerId
      ..style = style ?? filters.style
      ..operation = operation ?? filters.operation;
    onChanged(next);
  }

  Widget _dropdown({
    required String label,
    required String allLabel,
    required String value,
    required List<_ReportOption> values,
    required ValueChanged<String> onChanged,
  }) {
    return SizedBox(
      width: 168,
      child: DropdownButtonFormField<String>(
        decoration: InputDecoration(labelText: label, isDense: true),
        initialValue: value,
        isExpanded: true,
        items: [
          DropdownMenuItem(
            value: '',
            child: Text(allLabel, overflow: TextOverflow.ellipsis),
          ),
          ...values.map(
            (o) => DropdownMenuItem(
              value: o.value,
              child: Text(o.label, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: (v) => onChanged(v ?? ''),
      ),
    );
  }
}

List<Map<String, Object?>> _filterRows(
  List<Map<String, Object?>> rows,
  _ReportFilters f,
) {
  return rows.where((r) {
    if (f.weekKey.isNotEmpty && r['week_key'] != f.weekKey) return false;
    if (f.workerId.isNotEmpty && r['worker_id'] != f.workerId) return false;
    if (f.style.isNotEmpty && r['style_name'] != f.style) return false;
    if (f.operation.isNotEmpty && r['operation_name'] != f.operation) {
      return false;
    }
    return true;
  }).toList();
}

class _ApprovedRow {
  final Map<String, Object?> map;

  const _ApprovedRow(this.map);

  int get submitted => AppUtils.asInt(map['quantity']);
  int get approved {
    final value = map['approved_quantity'];
    return value == null ? submitted : AppUtils.asInt(value);
  }

  double get rate => AppUtils.asDouble(map['rate_snapshot']);
  double get amount => approved * rate;
  String get weekKey => map['week_key'] as String? ?? '';
  String get workerId => map['worker_id'] as String? ?? '';
  String get workerName => map['worker_name'] as String? ?? '';
  String get styleName => map['style_name'] as String? ?? '';
  String get orderNo => map['order_no'] as String? ?? '';
  String get operationName => map['operation_name'] as String? ?? '';
}

Map<String, List<_ApprovedRow>> _groupBy(
  List<_ApprovedRow> rows,
  String Function(_ApprovedRow) keyOf,
) {
  final groups = <String, List<_ApprovedRow>>{};
  for (final row in rows) {
    groups.putIfAbsent(keyOf(row), () => []).add(row);
  }
  return groups;
}

int _submitted(Iterable<_ApprovedRow> rows) =>
    rows.fold(0, (sum, r) => sum + r.submitted);

int _pieces(Iterable<_ApprovedRow> rows) =>
    rows.fold(0, (sum, r) => sum + r.approved);

double _amount(Iterable<_ApprovedRow> rows) =>
    rows.fold<double>(0, (sum, r) => sum + r.amount);

class _WeeklyReport extends StatelessWidget {
  final List<_ApprovedRow> rows;
  const _WeeklyReport({required this.rows});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.insights_outlined,
        title: l10n.noApprovedProduction,
        message: l10n.noApprovedProductionHint,
      );
    }
    final groups = _groupBy(rows, (r) => r.weekKey);
    final entries = groups.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.weekly, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('${l10n.approvedPieces}: ${_pieces(rows)}'),
              Text(
                '${l10n.approvedEarnings}: ${AppUtils.formatCurrency(_amount(rows))}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...entries.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                title: Text(l10n.weekLabel(e.key)),
                subtitle: Text(l10n.piecesCount('${_pieces(e.value)}')),
                trailing: Text(
                  AppUtils.formatCurrency(_amount(e.value)),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WorkerReport extends StatelessWidget {
  final List<_ApprovedRow> rows;
  const _WorkerReport({required this.rows});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.groups_outlined,
        title: l10n.noWorkerEarnings,
        message: l10n.noWorkerEarningsHint,
      );
    }
    final groups = _groupBy(rows, (r) => r.workerId);
    final entries = groups.entries.toList()
      ..sort(
        (a, b) => a.value.first.workerName.toLowerCase().compareTo(
          b.value.first.workerName.toLowerCase(),
        ),
      );
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final e = entries[i];
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      e.value.first.workerName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    AppUtils.formatCurrency(_amount(e.value)),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.approvedPiecesWeeks(
                  '${_pieces(e.value)}',
                  '${e.value.length}',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OperationReport extends StatelessWidget {
  final List<_ApprovedRow> rows;
  const _OperationReport({required this.rows});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.build_outlined,
        title: l10n.noApprovedOperation,
        message: l10n.noApprovedOperationHint,
      );
    }
    final groups = _groupBy(rows, (r) => r.operationName);
    final entries = groups.entries.toList()
      ..sort((a, b) => _amount(b.value).compareTo(_amount(a.value)));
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
            subtitle: Text(l10n.piecesCount('${_pieces(e.value)}')),
            trailing: Text(
              AppUtils.formatCurrency(_amount(e.value)),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );
      },
    );
  }
}

class _StyleReport extends StatelessWidget {
  final List<_ApprovedRow> rows;
  const _StyleReport({required this.rows});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (rows.isEmpty) {
      return EmptyState(
        icon: Icons.checkroom_outlined,
        title: l10n.noStyleProduction,
        message: l10n.noStyleProductionHint,
      );
    }
    final groups = _groupBy(rows, (r) => r.styleName);
    final entries = groups.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final e = entries[i];
        final details =
            _groupBy(
              e.value,
              (r) => '${r.orderNo}|${r.operationName}|${r.workerId}',
            ).entries.toList()..sort(
              (a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()),
            );
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ExpansionTile(
            title: Text(e.key, style: Theme.of(context).textTheme.titleMedium),
            subtitle: Text(
              '${l10n.completedApproved('${_submitted(e.value)}', '${_pieces(e.value)}')} • ${AppUtils.formatCurrency(_amount(e.value))}',
            ),
            children: [
              ...details.map((d) {
                final r = d.value.first;
                return ListTile(
                  title: Text(
                    '${r.orderNo} • ${r.operationName} • ${r.workerName}',
                  ),
                  subtitle: Text(l10n.piecesCount('${_pieces(d.value)}')),
                  trailing: Text(
                    AppUtils.formatCurrency(_amount(d.value)),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class _WorkerSelfReport extends StatelessWidget {
  final String? workerId;
  final PaymentRepository payments;
  final SubmissionRepository subs;
  final VoidCallback onReload;

  const _WorkerSelfReport({
    required this.workerId,
    required this.payments,
    required this.subs,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (workerId == null) {
      return EmptyState(
        icon: Icons.person_off_outlined,
        title: l10n.noWorkerProfile,
        message: l10n.linkWorkerHint,
      );
    }
    final actor = context.read<AppState>().currentUser;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FutureBuilder<Map<String, Object?>>(
          future: payments.workerEarningsSummary(workerId!, actor: actor),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(height: 220, child: LoadingView());
            }
            if (snap.hasError) {
              return ErrorState(
                message: l10n.errorPrefix('${snap.error}'),
                retryLabel: l10n.retry,
                onRetry: onReload,
              );
            }
            final d = snap.data ?? {};
            final approvedAmount =
                (d['approved_amount'] as num?)?.toDouble() ?? 0;
            final paidAmount = (d['paid_amount'] as num?)?.toDouble() ?? 0;
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.myReport,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.approvedPieces}: ${(d['approved_pieces'] as num?)?.toInt() ?? 0}',
                  ),
                  Text(
                    '${l10n.pendingPieces}: ${(d['pending_pieces'] as num?)?.toInt() ?? 0}',
                  ),
                  Text(
                    '${l10n.approvedEarnings}: ${AppUtils.formatCurrency(approvedAmount)}',
                  ),
                  Text(l10n.paidLabel(AppUtils.formatCurrency(paidAmount))),
                  Text(
                    l10n.balanceLabel(
                      AppUtils.formatCurrency(approvedAmount - paidAmount),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Text(
          l10n.recentSubmissions,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FutureBuilder<List<Map<String, Object?>>>(
          future: subs.listForWorker(workerId!, actor: actor),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const SizedBox(height: 80, child: LoadingView());
            }
            if (snap.hasError) {
              return ErrorState(
                message: l10n.errorPrefix('${snap.error}'),
                retryLabel: l10n.retry,
                onRetry: onReload,
              );
            }
            final items = (snap.data ?? []).take(10).toList();
            if (items.isEmpty) {
              return AppCard(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.noSubmissionsYet),
                ),
              );
            }
            return Column(
              children: items.map((r) {
                final status = r['status'] as String? ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: ListTile(
                      title: Text(
                        '${r['operation_name']} • ${r['style_name']}',
                      ),
                      subtitle: Text(
                        '${l10n.workDate('${r['work_date']}')} • ${l10n.qty('${r['quantity']}')}',
                      ),
                      trailing: StatusChip(
                        label: _statusLabel(l10n, status),
                        color: _statusColor(status),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

String _statusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'pending' => l10n.pending,
    'approved' => l10n.approved,
    'rejected' => l10n.rejected,
    'paid' => l10n.paid,
    _ => status,
  };
}

Color _statusColor(String status) {
  return switch (status) {
    'approved' || 'paid' => Colors.green,
    'rejected' => Colors.red,
    _ => Colors.orange,
  };
}
