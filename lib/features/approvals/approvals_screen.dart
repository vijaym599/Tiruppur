import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});
  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  final _repo = SubmissionRepository();
  final _master = MasterRepository();
  final _orders = OrderRepository();
  String _status = 'pending';
  String? _workerId;
  String? _orderId;
  String? _styleId;
  String? _operationId;
  String? _weekKey;
  DateTime? _date;
  late Future<List<Map<String, Object?>>> _future;
  late Future<_ApprovalFilters> _filters;

  @override
  void initState() {
    super.initState();
    _future = _load();
    _filters = _loadFilters();
  }

  Future<_ApprovalFilters> _loadFilters() async {
    final actor = context.read<AppState>().currentUser;
    final workers = await _master.listWorkers(actor: actor);
    final styles = await _master.listStyles();
    final operations = await _master.listOperations();
    final orders = await _orders.listOrders();
    return _ApprovalFilters(
      workers: workers,
      styles: styles,
      operations: operations,
      orders: orders,
    );
  }

  Future<List<Map<String, Object?>>> _load() {
    final actor = context.read<AppState>().currentUser;
    return _repo.listForReview(
      status: _status == 'all' ? null : _status,
      weekKey: _weekKey,
      workerId: _workerId,
      orderId: _orderId,
      styleId: _styleId,
      operationId: _operationId,
      date: _date == null ? null : AppUtils.dateKey(_date!),
      actor: actor,
    );
  }

  void _reload() => setState(() {
    _future = _load();
  });

  void _clearFilters() {
    setState(() {
      _workerId = null;
      _orderId = null;
      _styleId = null;
      _operationId = null;
      _weekKey = null;
      _date = null;
      _future = _load();
    });
  }

  Future<void> _showHistory(Map<String, Object?> row) async {
    final l10n = AppLocalizations.of(context)!;
    final actor = context.read<AppState>().currentUser;
    final items = await _repo.listReviewHistory(
      row['id'] as String,
      actor: actor,
    );
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.reviewHistory,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text('${row['worker_name']} • ${row['operation_name']}'),
              Text('${row['order_no']} / ${row['style_name']}'),
              const SizedBox(height: 12),
              if (items.isEmpty)
                Text(l10n.noReviewHistory)
              else
                ...items.map((h) {
                  final action = (h['action'] as String?) ?? '';
                  final note = h['note'] as String?;
                  final qty = (h['approved_quantity'] as num?)?.toInt();
                  final when = (h['created_at'] as String?) ?? '';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      '$when • ${h['reviewer_name']} • $action'
                      '${qty != null ? ' • ${l10n.approvedQty('$qty')}' : ''}'
                      '${note != null && note.isNotEmpty ? '\n$note' : ''}',
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _reopen(Map<String, Object?> row) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final ctrl = TextEditingController();
    String? err;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(l10n.requestCorrection),
          content: TextField(
            controller: ctrl,
            decoration: InputDecoration(
              labelText: l10n.correctionReason,
              errorText: err,
            ),
            maxLines: 2,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (ctrl.text.trim().isEmpty) {
                  setLocal(() => err = l10n.correctionReasonRequired);
                  return;
                }
                Navigator.pop(ctx, ctrl.text.trim());
              },
              child: Text(l10n.reopenForReview),
            ),
          ],
        ),
      ),
    );
    if (reason == null) return;
    try {
      await _repo.reopenForCorrection(
        submissionId: row['id'] as String,
        reason: reason,
        actor: actor,
      );
      _reload();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(l10n.submissionReopened)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e).message)));
    }
  }

  Future<void> _review(Map<String, Object?> row) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final qtyCtrl = TextEditingController(text: '${row['quantity']}');
    final noteCtrl = TextEditingController();
    String? errorText;
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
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
              Text('${row['worker_name']} • ${row['operation_name']}'),
              Text('${row['order_no']} / ${row['style_name']}'),
              Text(
                '${l10n.date}: ${row['work_date']}  •  ${l10n.submittedQty('${row['quantity']}')}',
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
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.noteOptional,
                  hintText: l10n.rejectReasonHint,
                  errorText: errorText,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (noteCtrl.text.trim().isEmpty) {
                          setLocal(() => errorText = l10n.rejectReasonRequired);
                          return;
                        }
                        Navigator.pop(ctx, 'reject');
                      },
                      child: Text(l10n.reject),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final v = int.tryParse(qtyCtrl.text.trim());
                        final submitted = (row['quantity'] as num).toInt();
                        if (v == null || v <= 0 || v > submitted) {
                          setLocal(
                            () => errorText = l10n.invalidApprovedQuantity,
                          );
                          return;
                        }
                        Navigator.pop(ctx, 'approve');
                      },
                      child: Text(l10n.approve),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
          IconButton(
            onPressed: () => _showFilters(),
            icon: const Icon(Icons.filter_list),
          ),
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
                ButtonSegment(value: 'all', label: Text(l10n.all)),
              ],
              selected: {_status},
              onSelectionChanged: (s) {
                setState(() {
                  _status = s.first;
                  _future = _load();
                });
              },
            ),
          ),
          if (_date != null ||
              _weekKey != null ||
              _workerId != null ||
              _orderId != null ||
              _styleId != null ||
              _operationId != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (_date != null)
                      Chip(label: Text(AppUtils.dateKey(_date!))),
                    if (_weekKey != null) Chip(label: Text(_weekKey!)),
                    TextButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.clear),
                      label: Text(l10n.clearFilters),
                    ),
                  ],
                ),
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
                    title: l10n.noStatusSubmissions(
                      _status == 'all' ? l10n.all.toLowerCase() : _status,
                    ),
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
                      final reviewer = r['reviewer_name'] as String?;
                      final note = r['reviewer_note'] as String?;
                      return AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(
                            '${r['worker_name']} • ${r['operation_name']}',
                          ),
                          subtitle: Text(
                            '${r['order_no']} / ${r['style_name']}\n${r['work_date']}  •  ${l10n.qty('$qty')}${approvedQty != null ? ' -> ${l10n.approvedQty('$approvedQty')}' : ''}  •  ${AppUtils.formatCurrency(amount)}'
                            '${reviewer != null ? '\n${l10n.reviewedBy(reviewer)}' : ''}'
                            '${note != null && note.isNotEmpty ? '\n${l10n.noteLabel(note)}' : ''}',
                          ),
                          isThreeLine: true,
                          trailing: status == 'pending'
                              ? FilledButton.tonal(
                                  onPressed: () => _review(r),
                                  child: Text(l10n.review),
                                )
                              : PopupMenuButton<String>(
                                  onSelected: (v) {
                                    if (v == 'history') _showHistory(r);
                                    if (v == 'correction') _reopen(r);
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'history',
                                      child: Text(l10n.reviewHistory),
                                    ),
                                    PopupMenuItem(
                                      value: 'correction',
                                      child: Text(l10n.requestCorrection),
                                    ),
                                  ],
                                  child: StatusChip(
                                    label: status == 'approved'
                                        ? l10n.approved
                                        : l10n.rejected,
                                    color: status == 'approved'
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                          onTap: status == 'pending'
                              ? () => _review(r)
                              : () => _showHistory(r),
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

  Future<void> _showFilters() async {
    final l10n = AppLocalizations.of(context)!;
    final filters = await _filters;
    if (!mounted) return;
    var workerId = _workerId;
    var orderId = _orderId;
    var styleId = _styleId;
    var operationId = _operationId;
    var weekKey = _weekKey;
    var date = _date;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.filters, style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                TextField(
                  controller: TextEditingController(text: weekKey),
                  decoration: InputDecoration(labelText: l10n.week),
                  onChanged: (v) =>
                      weekKey = v.trim().isEmpty ? null : v.trim(),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: workerId,
                  decoration: InputDecoration(labelText: l10n.worker),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.all),
                    ),
                    ...filters.workers.map(
                      (w) => DropdownMenuItem<String?>(
                        value: w.id,
                        child: Text(w.name),
                      ),
                    ),
                  ],
                  onChanged: (v) => setLocal(() => workerId = v),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: orderId,
                  decoration: InputDecoration(labelText: l10n.order),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.all),
                    ),
                    ...filters.orders.map(
                      (o) => DropdownMenuItem<String?>(
                        value: o['id'] as String,
                        child: Text('${o['order_no']}'),
                      ),
                    ),
                  ],
                  onChanged: (v) => setLocal(() => orderId = v),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: styleId,
                  decoration: InputDecoration(labelText: l10n.style),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.all),
                    ),
                    ...filters.styles.map(
                      (s) => DropdownMenuItem<String?>(
                        value: s.id,
                        child: Text(s.name),
                      ),
                    ),
                  ],
                  onChanged: (v) => setLocal(() => styleId = v),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: operationId,
                  decoration: InputDecoration(labelText: l10n.operation),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.all),
                    ),
                    ...filters.operations.map(
                      (o) => DropdownMenuItem<String?>(
                        value: o.id,
                        child: Text(o.name),
                      ),
                    ),
                  ],
                  onChanged: (v) => setLocal(() => operationId = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        date == null ? l10n.allDates : AppUtils.dateKey(date!),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final p = await showDatePicker(
                          context: ctx,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                          initialDate: date ?? DateTime.now(),
                        );
                        if (p != null) setLocal(() => date = p);
                      },
                      child: Text(l10n.pickDate),
                    ),
                    if (date != null)
                      TextButton(
                        onPressed: () => setLocal(() => date = null),
                        child: Text(l10n.clear),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _workerId = workerId;
                      _orderId = orderId;
                      _styleId = styleId;
                      _operationId = operationId;
                      _weekKey = weekKey;
                      _date = date;
                      _future = _load();
                    });
                  },
                  child: Text(l10n.applyFilters),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ApprovalFilters {
  final List<dynamic> workers;
  final List<dynamic> styles;
  final List<dynamic> operations;
  final List<Map<String, Object?>> orders;
  _ApprovalFilters({
    required this.workers,
    required this.styles,
    required this.operations,
    required this.orders,
  });
}
