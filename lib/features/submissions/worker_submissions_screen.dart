import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/repositories/work_repositories.dart';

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
                  'Submit production',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  '${a['order_no']} Ã¢â‚¬Â¢ ${a['style_name']} Ã¢â‚¬Â¢ ${a['operation_name']}',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                Text(
                  'Rate: ${AppUtils.formatCurrency((a['rate_snapshot'] as num).toDouble())} / piece',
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
                  label: Text('Work date: ${AppUtils.formatDate(workDate)}'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Completed pieces',
                  ),
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null || n <= 0) return 'Enter a valid quantity';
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
                        ScaffoldMessenger.of(ctx)
                            .showSnackBar(SnackBar(content: Text('$e')));
                      }
                    }
                  },
                  child: const Text('Submit for approval'),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Submission sent for approval.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = Theme.of(context);
    if (app.isManager) {
      // Manager can view but this screen is mainly worker-oriented
      return Scaffold(
        appBar: AppBar(title: const Text('Submissions')),
        body: const EmptyState(
          icon: Icons.info_outline,
          title: 'Worker view',
          message: 'Sign in as a worker to submit production. Managers review in Approvals.',
        ),
      );
    }
    if (_workerId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Work')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'No worker profile linked',
          message: 'Ask the manager to link this login to a worker record.',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Work'),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Assigned work', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, Object?>>>(
              future: _assignments,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const SizedBox(height: 120, child: LoadingView());
                }
                if (snap.hasError) {
                  return AppCard(child: Text('Error: ${snap.error}'));
                }
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'No assignments yet',
                    message: 'When a manager assigns work to you, it will appear here.',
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
                                '${a['style_name']} Ã¢â‚¬Â¢ ${a['operation_name']}',
                              ),
                              subtitle: Text(
                                '${a['order_no']}  Ã¢â‚¬Â¢  ${AppUtils.formatCurrency((a['rate_snapshot'] as num).toDouble())}/piece',
                              ),
                              trailing: FilledButton.tonal(
                                onPressed: () => _submitDialog(a),
                                child: const Text('Submit'),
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
            Text('My submissions', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, Object?>>>(
              future: _history,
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
                      child: Text('No submissions yet.'),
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
                                '${s['operation_name']} Ã¢â‚¬Â¢ ${s['style_name']}',
                              ),
                              subtitle: Text(
                                '${s['work_date']}  Ã¢â‚¬Â¢  Qty ${s['quantity']}${s['approved_quantity'] != null ? ' (approved ${s['approved_quantity']})' : ''}\n${s['order_no']} Ã¢â‚¬Â¢ ${AppUtils.formatCurrency((s['rate_snapshot'] as num).toDouble())}/pc',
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
    switch (status) {
      case 'approved':
        return const StatusChip(label: 'Approved', color: Colors.green);
      case 'rejected':
        return const StatusChip(label: 'Rejected', color: Colors.red);
      default:
        return const StatusChip(label: 'Pending', color: Colors.orange);
    }
  }
}
