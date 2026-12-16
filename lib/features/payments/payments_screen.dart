import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/utils/error_mapper.dart';
import '../../data/repositories/work_repositories.dart';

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
    final record = await _repo.generateOrRefreshRecord(
      actor: context.read<AppState>().currentUser,
      workerId: workerId,
      weekKey: _weekKey,
    );
    final recordId = record['id'] as String;
    final gross = (record['gross_amount'] as num).toDouble();
    final status = record['status'] as String;
    if (!mounted) return;
    if (status == 'paid') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This week is already marked as paid.')),
      );
      _reload();
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark as paid'),
        content: Text(
          'Mark $_weekKey for $workerName as paid?\n\nAmount: ${AppUtils.formatCurrency(gross)}\n\nThis action records payment and prevents double payment for the same approved submissions.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mark paid'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _repo.markPaid(
        recordId,
        actor: context.read<AppState>().currentUser,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment marked as paid.')),
        );
      }
      _reload();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not mark paid: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final isManager = app.isManager;
    return Scaffold(
      appBar: AppBar(
        title: Text(isManager ? 'Payments' : 'My Earnings'),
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Text('Week: $_weekKey', style: t.textTheme.titleMedium),
              const Spacer(),
              TextButton(
                onPressed: _pickWeek,
                child: const Text('Change week'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Earnings are calculated from approved pieces Ãƒâ€” operation rate snapshot.',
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
                return Center(child: Text('Error: ${snap.error}'));
              }
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return const EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'No approved earnings for this week',
                  message: 'Approve worker submissions to generate weekly salary records.',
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
                              '$pieces approved pieces Ã¢â‚¬Â¢ ${AppUtils.formatCurrency(amount)}\n${recorded ? 'Record: ${(rec['status'] as String).toUpperCase()}' : 'Not recorded yet'}',
                            ),
                            isThreeLine: true,
                            trailing: paid
                                ? const StatusChip(
                                    label: 'Paid',
                                    color: Colors.green,
                                  )
                                : FilledButton.tonal(
                                    onPressed: () => _generateAndPay(
                                      workerId,
                                      workerName,
                                      amount,
                                    ),
                                    child: Text(
                                      recorded ? 'Mark paid' : 'Record & Pay',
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
    final wid = app.currentUser?.workerId;
    if (wid == null) {
      return const EmptyState(
        icon: Icons.person_off_outlined,
        title: 'No worker profile linked',
        message: 'Ask the manager to link this login to a worker record.',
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
                          'Earnings summary',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _row('Approved pieces', '$approvedPieces'),
                        _row(
                          'Approved earnings',
                          AppUtils.formatCurrency(approvedAmount),
                        ),
                        _row(
                          'Paid amount',
                          AppUtils.formatCurrency(paidAmount),
                        ),
                        _row(
                          'Balance (approved - paid)',
                          AppUtils.formatCurrency(approvedAmount - paidAmount),
                        ),
                        _row('Pending pieces', '$pendingPieces'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Payment history',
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
                return AppCard(child: Text('Error: ${snap.error}'));
              }
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return const AppCard(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No payment records yet.'),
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
                          label: paid ? 'Paid' : 'Unpaid',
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
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
