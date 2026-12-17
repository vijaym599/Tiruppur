import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});
  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final _repo = PaymentRepository();
  late String _weekKey;
  late Future<List<Map<String, Object?>>> _future;

  @override
  void initState() {
    super.initState();
    _weekKey = AppUtils.weekKey(DateTime.now());
    _future = _load();
  }

  Future<List<Map<String, Object?>>> _load() async {
    final app = context.read<AppState>();
    if (app.isManager) {
      // ensure records exist for workers who have approved submissions this week? we'll show summaries and allow generate.
      return _repo.weeklySummaries(weekKey: _weekKey, actor: app.currentUser);
    } else {
      final wid = app.currentUser?.workerId;
      if (wid == null) return [];
      return _repo.workerPaymentHistory(wid, actor: app.currentUser);
    }
  }

  void _reload() => setState(() => _future = _load());

  Future<void> _pickWeek() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _weekKey = AppUtils.weekKey(picked);
        _future = _load();
      });
    }
  }

  Future<void> _generateAndPay(
    String workerId,
    String workerName,
    double amount,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final record = await _repo.generateOrRefreshRecord(
      actor: actor,
      workerId: workerId,
      weekKey: _weekKey,
    );
    final recordId = record['id'] as String;
    final gross = (record['gross_amount'] as num).toDouble();
    final status = record['status'] as String;
    if (!mounted) return;
    if (status == 'paid') {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.alreadyPaidWeek)),
      );
      _reload();
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.markAsPaid),
        content: Text(
          l10n.markPaidConfirm(
            _weekKey,
            workerName,
            AppUtils.formatCurrency(gross),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.markPaid),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _repo.markPaid(recordId, actor: actor);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.paymentMarkedPaid)),
        );
      }
      _reload();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.couldNotMarkPaid(friendlyError(e).message))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isManager = app.isManager;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(isManager ? l10n.payments : l10n.myEarnings),
        actions: [
          if (isManager)
            IconButton(
              onPressed: _pickWeek,
              icon: const Icon(Icons.calendar_month_outlined),
            ),
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: isManager ? _managerBody() : _workerBody(),
    );
  }

  Widget _managerBody() {
    final t = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Text(
                '${l10n.week}: $_weekKey',
                style: t.textTheme.titleMedium,
              ),
              const Spacer(),
              TextButton(
                onPressed: _pickWeek,
                child: Text(l10n.changeWeek),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            l10n.earningsHint,
            style: t.textTheme.bodySmall?.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: FutureBuilder<List<Map<String, Object?>>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snap.hasError) {
                return ErrorState(
                  message: l10n.errorPrefix('${snap.error}'),
                  retryLabel: l10n.retry,
                  onRetry: _reload,
                );
              }
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: l10n.noApprovedEarnings,
                  message: l10n.noApprovedEarningsHint,
                );
              }
              return RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final r = items[i];
                    final amount = (r['gross_amount'] as num).toDouble();
                    final pieces = (r['approved_pieces'] as num).toInt();
                    final workerId = r['worker_id'] as String;
                    final workerName = r['worker_name'] as String;
                    return FutureBuilder<Map<String, Object?>?>(
                      future: _repo.getPaymentRecord(
                        workerId,
                        _weekKey,
                        actor: context.read<AppState>().currentUser,
                      ),
                      builder: (context, paySnap) {
                        final rec = paySnap.data;
                        final paid = rec != null && rec['status'] == 'paid';
                        final recorded = rec != null;
                        return AppCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: ListTile(
                            title: Text(workerName),
                            subtitle: Text(
                              '${l10n.piecesCount('$pieces')} • ${AppUtils.formatCurrency(amount)}\n${recorded ? l10n.recordStatus((rec['status'] as String).toUpperCase()) : l10n.notRecorded}',
                            ),
                            isThreeLine: true,
                            trailing: paid
                                ? StatusChip(
                                    label: l10n.paid,
                                    color: Colors.green,
                                  )
                                : FilledButton.tonal(
                                    onPressed: () => _generateAndPay(
                                      workerId,
                                      workerName,
                                      amount,
                                    ),
                                    child: Text(
                                      recorded ? l10n.markPaid : l10n.recordAndPay,
                                    ),
                                  ),
                          ),
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _workerBody() {
    final app = context.watch<AppState>();
    final l10n = AppLocalizations.of(context)!;
    final wid = app.currentUser?.workerId;
    if (wid == null) {
      return EmptyState(
        icon: Icons.person_off_outlined,
        title: l10n.noWorkerProfile,
        message: l10n.linkWorkerHint,
      );
    }
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder<Map<String, Object?>>(
            future: _repo.workerEarningsSummary(
              wid,
              actor: context.read<AppState>().currentUser,
            ),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const SizedBox(height: 120, child: LoadingView());
              }
              final d = snap.data!;
              final approvedAmount = (d['approved_amount'] as num).toDouble();
              final paidAmount = (d['paid_amount'] as num).toDouble();
              final pendingPieces = (d['pending_pieces'] as num).toInt();
              final approvedPieces = (d['approved_pieces'] as num).toInt();
              return Column(
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.earningsSummary,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _row(l10n.approvedPieces, '$approvedPieces'),
                        _row(
                          l10n.approvedEarnings,
                          AppUtils.formatCurrency(approvedAmount),
                        ),
                        _row(
                          l10n.paidAmount,
                          AppUtils.formatCurrency(paidAmount),
                        ),
                        _row(
                          l10n.balance,
                          AppUtils.formatCurrency(approvedAmount - paidAmount),
                        ),
                        _row(l10n.pendingPieces, '$pendingPieces'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            l10n.paymentHistory,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 120, child: LoadingView());
              }
              if (snap.hasError) {
                return ErrorState(
                  message: l10n.errorPrefix('${snap.error}'),
                  retryLabel: l10n.retry,
                  onRetry: _reload,
                );
              }
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return AppCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l10n.noPaymentRecords),
                  ),
                );
              }
              return Column(
                children: items.map((r) {
                  final paid = r['status'] == 'paid';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: ListTile(
                        title: Text('${r['week_key']}'),
                        subtitle: Text(
                          AppUtils.formatCurrency(
                            (r['gross_amount'] as num).toDouble(),
                          ),
                        ),
                        trailing: StatusChip(
                          label: paid ? l10n.paid : l10n.unpaid,
                          color: paid ? Colors.green : Colors.orange,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}
