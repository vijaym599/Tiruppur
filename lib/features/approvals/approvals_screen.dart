import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/utils/error_mapper.dart';
import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});
  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  final _repo = SubmissionRepository();
  String _status = 'pending';
  late Future<List<Map<String, Object?>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _repo.listForReview(
      status: _status,
      actor: context.read<AppState>().currentUser,
    );
  }

  void _reload() => setState(
    () => _future = _repo.listForReview(
      status: _status,
      actor: context.read<AppState>().currentUser,
    ),
  );

  Future<void> _review(Map<String, Object?> row) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final qtyCtrl = TextEditingController(text: '${row['quantity']}');
    final noteCtrl = TextEditingController();
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.reviewSubmission,
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('${row['worker_name']} - ${row['operation_name']}'),
            Text('${row['order_no']} / ${row['style_name']}'),
            Text(
              '${l10n.date}: ${row['work_date']}  |  ${l10n.submittedQty('${row['quantity']}')}',
            ),
            Text(
              '${l10n.ratePerPiece}: ${AppUtils.formatCurrency((row['rate_snapshot'] as num).toDouble())} ${l10n.perPiece}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.approvedQuantity),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(labelText: l10n.noteOptional),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, 'reject'),
                    child: Text(l10n.reject),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, 'approve'),
                    child: Text(l10n.approve),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (action == null) return;
    try {
      final approve = action == 'approve';
      final approvedQty = int.tryParse(qtyCtrl.text.trim());
      await _repo.review(
        actor: actor,
        submissionId: row['id'] as String,
        approve: approve,
        approvedQuantity: approve ? approvedQty : null,
        note: noteCtrl.text,
      );
      _reload();
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            approve ? l10n.submissionApproved : l10n.submissionRejected,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e).message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    final l10n = AppLocalizations.of(context)!;
    if (!isManager) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.approvals)),
        body: EmptyState(
          icon: Icons.lock_outline,
          title: l10n.managerOnly,
          message: l10n.managerOnlyHint,
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.approvals),
        actions: [
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'pending', label: Text(l10n.pending)),
                ButtonSegment(value: 'approved', label: Text(l10n.approved)),
                ButtonSegment(value: 'rejected', label: Text(l10n.rejected)),
              ],
              selected: {_status},
              onSelectionChanged: (s) {
                setState(() {
                  _status = s.first;
                  _future = _repo.listForReview(
                    status: _status,
                    actor: context.read<AppState>().currentUser,
                  );
                });
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, Object?>>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snap.hasError) {
                  return Center(child: Text(l10n.errorPrefix('${snap.error}')));
                }
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.fact_check_outlined,
                    title: l10n.noStatusSubmissions(_status),
                    message: _status == 'pending' ? l10n.noData : null,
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
                      final status = r['status'] as String;
                      final rate = (r['rate_snapshot'] as num).toDouble();
                      final qty = (r['quantity'] as num).toInt();
                      final approvedQty = (r['approved_quantity'] as num?)
                          ?.toInt();
                      final amount = rate * (approvedQty ?? qty);
                      return AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(
                            '${r['worker_name']} - ${r['operation_name']}',
                          ),
                          subtitle: Text(
                            '${r['order_no']} / ${r['style_name']}\n${r['work_date']}  |  ${l10n.qty('$qty')}${approvedQty != null ? ' -> ${l10n.approvedQty('$approvedQty')}' : ''}  |  ${AppUtils.formatCurrency(amount)}',
                          ),
                          isThreeLine: true,
                          trailing: status == 'pending'
                              ? FilledButton.tonal(
                                  onPressed: () => _review(r),
                                  child: Text(l10n.review),
                                )
                              : StatusChip(
                                  label: status == 'approved'
                                      ? l10n.approved
                                      : l10n.rejected,
                                  color: status == 'approved'
                                      ? Colors.green
                                      : Colors.red,
                                ),
                          onTap: status == 'pending' ? () => _review(r) : null,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
