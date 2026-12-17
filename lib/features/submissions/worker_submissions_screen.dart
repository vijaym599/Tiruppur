import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';

class WorkerSubmissionsScreen extends StatefulWidget {
  const WorkerSubmissionsScreen({super.key});
  @override
  State<WorkerSubmissionsScreen> createState() =>
      _WorkerSubmissionsScreenState();
}

class _WorkerSubmissionsScreenState extends State<WorkerSubmissionsScreen> {
  final _orders = OrderRepository();
  final _subs = SubmissionRepository();
  late Future<List<Map<String, Object?>>> _assignments;
  late Future<List<Map<String, Object?>>> _history;

  String? get _workerId => context.read<AppState>().currentUser?.workerId;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final wid = _workerId;
    setState(() {
      final actor = context.read<AppState>().currentUser;
      _assignments = wid == null
          ? Future.value([])
          : _orders.listAssignmentsForWorker(wid, actor: actor);
      _history = wid == null
          ? Future.value([])
          : _subs.listForWorker(wid, actor: actor);
    });
  }

  Future<void> _submitDialog(Map<String, Object?> a) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final form = GlobalKey<FormState>();
    final qtyCtrl = TextEditingController();
    DateTime workDate = DateTime.now();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.submitProduction,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  '${a['order_no']} • ${a['style_name']} • ${a['operation_name']}',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                Text(
                  '${l10n.ratePerPiece}: ${AppUtils.formatCurrency((a['rate_snapshot'] as num).toDouble())} ${l10n.perPiece}',
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                      initialDate: workDate,
                    );
                    if (p != null) setS(() => workDate = p);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(l10n.workDate(AppUtils.formatDate(workDate))),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.completedPieces),
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null || n <= 0) return l10n.enterValidQuantity;
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () async {
                    if (!form.currentState!.validate()) return;
                    try {
                      await _subs.submit(
                        actor: context.read<AppState>().currentUser,
                        assignmentId: a['id'] as String,
                        workerId: a['worker_id'] as String,
                        orderId: a['order_id'] as String,
                        operationId: a['operation_id'] as String,
                        quantity: int.parse(qtyCtrl.text.trim()),
                        workDate: workDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) {
                        messenger.showSnackBar(
                          SnackBar(content: Text(friendlyError(e).message)),
                        );
                      }
                    }
                  },
                  child: Text(l10n.submitForApproval),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) {
      _reload();
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.submissionSent)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final l10n = AppLocalizations.of(context)!;
    if (app.isManager) {
      // Manager can view but this screen is mainly worker-oriented
      return Scaffold(
        appBar: AppBar(title: Text(l10n.submissions)),
        body: EmptyState(
          icon: Icons.info_outline,
          title: l10n.workerView,
          message: l10n.managerReviewHint,
        ),
      );
    }
    if (_workerId == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.myWork)),
        body: EmptyState(
          icon: Icons.person_off_outlined,
          title: l10n.noWorkerProfile,
          message: l10n.linkWorkerHint,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myWork),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionTitle(title: l10n.assignedWork),
            FutureBuilder<List<Map<String, Object?>>>(
              future: _assignments,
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
                  return EmptyState(
                    icon: Icons.assignment_outlined,
                    title: l10n.noAssignmentsYet,
                    message: l10n.noAssignmentsHint,
                  );
                }
                return Column(
                  children: items
                      .map(
                        (a) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: ListTile(
                              title: Text(
                                '${a['style_name']} • ${a['operation_name']}',
                              ),
                              subtitle: Text(
                                '${a['order_no']}  •  ${AppUtils.formatCurrency((a['rate_snapshot'] as num).toDouble())} ${l10n.perPiece}',
                              ),
                              trailing: FilledButton.tonal(
                                onPressed: () => _submitDialog(a),
                                child: Text(l10n.submit),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 16),
            SectionTitle(title: l10n.mySubmissions),
            FutureBuilder<List<Map<String, Object?>>>(
              future: _history,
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
                      child: Text(l10n.noSubmissionsYet),
                    ),
                  );
                }
                return Column(
                  children: items
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: AppCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: ListTile(
                              title: Text(
                                '${s['operation_name']} • ${s['style_name']}',
                              ),
                              subtitle: Text(
                                '${s['work_date']}  •  ${l10n.qty('${s['quantity']}')}${s['approved_quantity'] != null ? ' (${l10n.approvedQty('${s['approved_quantity']}')})' : ''}\n${s['order_no']} • ${AppUtils.formatCurrency((s['rate_snapshot'] as num).toDouble())}${l10n.perPiece}',
                              ),
                              isThreeLine: true,
                              trailing: _statusChip(s['status'] as String),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final l10n = AppLocalizations.of(context)!;
    switch (status) {
      case 'approved':
        return StatusChip(label: l10n.approved, color: Colors.green);
      case 'rejected':
        return StatusChip(label: l10n.rejected, color: Colors.red);
      default:
        return StatusChip(label: l10n.pending, color: Colors.orange);
    }
  }
}
