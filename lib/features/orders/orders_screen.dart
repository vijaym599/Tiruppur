import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/work_repositories.dart';
import '../../l10n/app_localizations.dart';

int _count(Object? value) => value is num ? value.toInt() : 0;

String _statusLabel(AppLocalizations l10n, String status) {
  switch (status) {
    case AppConstants.statusOpen:
      return l10n.open;
    case AppConstants.statusClosed:
      return l10n.closed;
    case AppConstants.statusActive:
      return l10n.active;
    case AppConstants.statusInactive:
      return l10n.inactive;
    case AppConstants.statusPending:
      return l10n.pending;
    case AppConstants.statusApproved:
      return l10n.approved;
    case AppConstants.statusRejected:
      return l10n.rejected;
    case AppConstants.statusPaid:
      return l10n.paid;
    case AppConstants.statusUnpaid:
      return l10n.unpaid;
    default:
      return status;
  }
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _repo = OrderRepository();
  final _master = MasterRepository();
  final _search = TextEditingController();
  String _statusFilter = '';
  String _styleFilter = '';
  String? _dueFrom;
  String? _dueTo;
  List<GarmentStyle> _styles = [];
  late Future<List<Map<String, Object?>>> _future;

  bool get _hasFilters =>
      _search.text.trim().isNotEmpty ||
      _statusFilter.isNotEmpty ||
      _styleFilter.isNotEmpty ||
      _dueFrom != null ||
      _dueTo != null;

  @override
  void initState() {
    super.initState();
    _future = _loadOrders();
    _loadStyles();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Map<String, Object?>>> _loadOrders() => _repo.listOrders(
    search: _search.text,
    status: _statusFilter.isEmpty ? null : _statusFilter,
    styleId: _styleFilter.isEmpty ? null : _styleFilter,
    dueFrom: _dueFrom,
    dueTo: _dueTo,
  );

  Future<void> _loadStyles() async {
    try {
      final styles = await _master.listStyles();
      if (mounted) setState(() => _styles = styles);
    } catch (_) {
      // Order list remains usable if the style dropdown cannot load.
    }
  }

  void _reload() => setState(() => _future = _loadOrders());

  void _clearFilters() {
    _search.clear();
    setState(() {
      _statusFilter = '';
      _styleFilter = '';
      _dueFrom = null;
      _dueTo = null;
    });
    _reload();
  }

  Future<void> _pickDue({required bool from}) async {
    final l10n = AppLocalizations.of(context)!;
    final initial =
        (from ? _dueFrom : _dueTo) ?? AppUtils.dateKey(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDate: DateTime.tryParse(initial) ?? DateTime.now(),
      helpText: from ? l10n.dueFrom : l10n.dueTo,
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _dueFrom = AppUtils.dateKey(picked);
      } else {
        _dueTo = AppUtils.dateKey(picked);
      }
    });
    _reload();
  }

  Future<void> _create() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const OrderFormScreen()),
    );
    if (ok == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.orders)),
      floatingActionButton: isManager
          ? FloatingActionButton(
              onPressed: _create,
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 260,
                  child: TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      labelText: l10n.searchOrders,
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (_) => _reload(),
                  ),
                ),
                DropdownButton<String>(
                  value: _statusFilter,
                  items: [
                    DropdownMenuItem(value: '', child: Text(l10n.all)),
                    DropdownMenuItem(
                      value: AppConstants.statusOpen,
                      child: Text(l10n.open),
                    ),
                    DropdownMenuItem(
                      value: AppConstants.statusClosed,
                      child: Text(l10n.closed),
                    ),
                  ],
                  onChanged: (v) {
                    _statusFilter = v ?? '';
                    _reload();
                  },
                ),
                DropdownButton<String>(
                  value: _styleFilter,
                  items: [
                    DropdownMenuItem(value: '', child: Text(l10n.allStyles)),
                    ..._styles.map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.code} • ${s.name}'),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    _styleFilter = v ?? '';
                    _reload();
                  },
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickDue(from: true),
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(
                    _dueFrom == null ? l10n.dueFrom : l10n.dueDate(_dueFrom!),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickDue(from: false),
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _dueTo == null ? l10n.dueTo : l10n.dueDate(_dueTo!),
                  ),
                ),
                if (_hasFilters)
                  TextButton.icon(
                    onPressed: _clearFilters,
                    icon: const Icon(Icons.filter_alt_off_outlined),
                    label: Text(l10n.clearFilters),
                  ),
              ],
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
                  return ErrorState(
                    message: l10n.errorPrefix('${snap.error}'),
                    retryLabel: l10n.retry,
                    onRetry: _reload,
                  );
                }
                final items = snap.data ?? [];
                if (items.isEmpty) {
                  return EmptyState(
                    icon: _hasFilters
                        ? Icons.search_off
                        : Icons.assignment_outlined,
                    title: _hasFilters ? l10n.noMatches : l10n.noOrders,
                    message: _hasFilters ? null : l10n.noOrdersHint,
                    actionLabel: isManager && !_hasFilters
                        ? l10n.createOrder
                        : null,
                    onAction: isManager && !_hasFilters ? _create : null,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final o = items[i];
                    final status = o['status'] as String;
                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        title: Text('${o['order_no']} • ${o['customer_name']}'),
                        subtitle: Text(
                          '${o['style_code']} ${o['style_name']}  •  ${l10n.qty('${o['quantity']}')}  •  ${l10n.assignmentsCount('${_count(o['assignment_count'])}')}  •  ${l10n.approvedPieces}: ${_count(o['approved_pieces'])}/${_count(o['quantity'])}',
                        ),
                        trailing: StatusChip(
                          label: _statusLabel(l10n, status),
                          color: status == AppConstants.statusOpen
                              ? Colors.blue
                              : Colors.grey,
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  OrderDetailScreen(orderId: o['id'] as String),
                            ),
                          );
                          if (mounted) _reload();
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class OrderFormScreen extends StatefulWidget {
  final Order? order;
  const OrderFormScreen({super.key, this.order});

  @override
  State<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends State<OrderFormScreen> {
  final _form = GlobalKey<FormState>();
  final _orderNo = TextEditingController();
  final _customer = TextEditingController();
  final _qty = TextEditingController();
  String? _styleId;
  String _status = AppConstants.statusOpen;
  DateTime? _due;
  bool _saving = false;
  bool _history = false;
  String? _loadError;
  List<GarmentStyle> _styles = [];
  final _master = MasterRepository();
  final _orders = OrderRepository();

  @override
  void initState() {
    super.initState();
    final order = widget.order;
    if (order != null) {
      _orderNo.text = order.orderNo;
      _customer.text = order.customerName;
      _qty.text = '${order.quantity}';
      _styleId = order.styleId;
      _status = order.status;
      if (order.dueDate != null) {
        _due = DateTime.tryParse(order.dueDate!);
      }
    }
    _load();
  }

  @override
  void dispose() {
    _orderNo.dispose();
    _customer.dispose();
    _qty.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final styles = await _master.listStyles(
        includeInactive: widget.order != null,
      );
      final history =
          widget.order != null &&
          await _orders.orderHasHistory(widget.order!.id);
      if (!mounted) return;
      setState(() {
        _styles = styles;
        _history = history;
        _loadError = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = friendlyError(e).message);
      }
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context)!;
    final styleId = _styleId;
    if (styleId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.selectStyle)));
      return;
    }
    final actor = context.read<AppState>().currentUser;
    setState(() => _saving = true);
    try {
      await _orders.saveOrder(
        actor: actor,
        id: widget.order?.id,
        orderNo: _orderNo.text,
        customerName: _customer.text,
        styleId: styleId,
        quantity: int.parse(_qty.text.trim()),
        status: _status,
        dueDate: _due == null ? null : AppUtils.dateKey(_due!),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.couldNotSave(friendlyError(e).message))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEdit = widget.order != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? l10n.editOrder : l10n.newOrder)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loadError != null)
            ErrorState(
              message: l10n.errorPrefix(_loadError!),
              retryLabel: l10n.retry,
              onRetry: _load,
            ),
          if (_history)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline),
                    const SizedBox(width: 8),
                    Expanded(child: Text(l10n.orderHistoryLocked)),
                  ],
                ),
              ),
            ),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _orderNo,
                  enabled: !_history,
                  decoration: InputDecoration(labelText: l10n.orderNumber),
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    if (text.isEmpty || text.length > 40) {
                      return l10n.invalidOrderNumber;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customer,
                  decoration: InputDecoration(labelText: l10n.customerName),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? l10n.required : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _styleId,
                  decoration: InputDecoration(labelText: l10n.garmentStyle),
                  items: _styles
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text('${s.code} • ${s.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: _history
                      ? null
                      : (v) => setState(() => _styleId = v),
                  validator: (v) => v == null ? l10n.selectStyle : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _qty,
                  enabled: !_history,
                  decoration: InputDecoration(labelText: l10n.orderQuantity),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null || n <= 0) return l10n.enterValidQuantity;
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: InputDecoration(labelText: l10n.orderStatus),
                  items: [
                    DropdownMenuItem(
                      value: AppConstants.statusOpen,
                      child: Text(l10n.open),
                    ),
                    DropdownMenuItem(
                      value: AppConstants.statusClosed,
                      child: Text(l10n.closed),
                    ),
                  ],
                  onChanged: (v) =>
                      setState(() => _status = v ?? AppConstants.statusOpen),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                      initialDate: _due ?? DateTime.now(),
                    );
                    if (picked != null) setState(() => _due = picked);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    _due == null
                        ? l10n.dueDateOptional
                        : l10n.dueDate(AppUtils.formatDate(_due!)),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(
                    _saving
                        ? l10n.saving
                        : (isEdit ? l10n.save : l10n.createOrder),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _orders = OrderRepository();
  final _master = MasterRepository();
  Order? _order;
  GarmentStyle? _style;
  List<Map<String, Object?>> _assignments = [];
  Map<String, Object?> _progress = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await _orders.getOrder(widget.orderId);
      GarmentStyle? style;
      if (order != null) {
        final styles = await _master.listStyles();
        style = styles.where((s) => s.id == order.styleId).firstOrNull;
      }
      final assignments = await _orders.listAssignments(widget.orderId);
      final progress = await _orders.orderProgress(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _style = style;
        _assignments = assignments;
        _progress = progress;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e).message;
        _loading = false;
      });
    }
  }

  Future<void> _edit() async {
    final order = _order;
    if (order == null) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => OrderFormScreen(order: order)),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _addAssignment() async {
    final order = _order;
    if (order == null) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    if (order.status == AppConstants.statusClosed) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.orderClosedAssign)));
      return;
    }
    try {
      final workers = await _master.listWorkers(
        includeInactive: false,
        actor: actor,
      );
      final ops = await _master.listStyleOperations(order.styleId);
      if (!mounted) return;
      if (workers.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.addWorkersFirst)));
        return;
      }
      if (ops.isEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.mapOperationsFirst)),
        );
        return;
      }

      final assigned = _assignments
          .map((a) => '${a['worker_id']}|${a['style_operation_id']}')
          .toSet();
      List<Map<String, Object?>> availableFor(String workerId) =>
          ops.where((o) => !assigned.contains('$workerId|${o['id']}')).toList();

      String? initialWorker;
      List<Map<String, Object?>> initialOps = const [];
      for (final w in workers) {
        final available = availableFor(w.id);
        if (available.isNotEmpty) {
          initialWorker = w.id;
          initialOps = available;
          break;
        }
      }
      if (initialWorker == null || initialOps.isEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.allOperationsAssigned)),
        );
        return;
      }

      String? workerId = initialWorker;
      String? styleOpId = initialOps.first['id'] as String;
      double rate = (initialOps.first['rate'] as num).toDouble();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setS) => AlertDialog(
            title: Text(l10n.assignOperationToWorker),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: workerId,
                  decoration: InputDecoration(labelText: l10n.worker),
                  items: workers
                      .map(
                        (w) =>
                            DropdownMenuItem(value: w.id, child: Text(w.name)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    final available = availableFor(v);
                    setS(() {
                      workerId = v;
                      styleOpId = available.isEmpty
                          ? null
                          : available.first['id'] as String;
                      rate = available.isEmpty
                          ? 0
                          : (available.first['rate'] as num).toDouble();
                    });
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: styleOpId,
                  decoration: InputDecoration(labelText: l10n.operation),
                  items: availableFor(workerId ?? initialWorker!)
                      .map(
                        (o) => DropdownMenuItem(
                          value: o['id'] as String,
                          child: Text(
                            '${o['operation_name']} (${AppUtils.formatCurrency((o['rate'] as num).toDouble())})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    setS(() {
                      styleOpId = v;
                      if (v != null) {
                        final selected = ops.firstWhere((x) => x['id'] == v);
                        rate = (selected['rate'] as num).toDouble();
                      }
                    });
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${l10n.currentRate}: ${AppUtils.formatCurrency(rate)} ${l10n.perPiece}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.rateSnapshotHint,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: styleOpId == null
                    ? null
                    : () => Navigator.pop(ctx, true),
                child: Text(l10n.assign),
              ),
            ],
          ),
        ),
      );
      if (ok != true) return;
      final assignedWorkerId = workerId;
      final assignedStyleOpId = styleOpId;
      if (assignedWorkerId == null || assignedStyleOpId == null) return;
      final row = ops.firstWhere((x) => x['id'] == assignedStyleOpId);
      await _orders.addAssignment(
        actor: actor,
        orderId: order.id,
        workerId: assignedWorkerId,
        styleOperationId: assignedStyleOpId,
        operationId: row['operation_id'] as String,
      );
      if (mounted) _load();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(friendlyError(e).message)),
        );
      }
    }
  }

  Future<void> _toggleOrder() async {
    final order = _order;
    if (order == null) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final closing = order.status == AppConstants.statusOpen;
    final next = closing ? AppConstants.statusClosed : AppConstants.statusOpen;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: closing ? l10n.close : l10n.reopen,
        message: closing
            ? l10n.closeOrderConfirm(order.orderNo)
            : l10n.reopenOrderConfirm(order.orderNo),
        cancelLabel: l10n.cancel,
        confirmLabel: closing ? l10n.close : l10n.reopen,
        onConfirm: () {},
      ),
    );
    if (confirm != true) return;
    try {
      await _orders.setOrderStatus(order.id, next, actor: actor);
      if (mounted) _load();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(friendlyError(e).message)),
        );
      }
    }
  }

  Future<void> _setAssignmentStatus(
    Map<String, Object?> row,
    String next,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    if (next == AppConstants.statusInactive) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => ConfirmDialog(
          title: l10n.deactivateAssignment,
          message: l10n.deactivateAssignmentConfirm,
          cancelLabel: l10n.cancel,
          confirmLabel: l10n.deactivateAssignment,
          onConfirm: () {},
        ),
      );
      if (confirm != true) return;
    }
    try {
      await _orders.setAssignmentStatus(
        row['id'] as String,
        next,
        actor: actor,
      );
      if (mounted) _load();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(friendlyError(e).message)),
        );
      }
    }
  }

  Future<void> _removeAssignment(Map<String, Object?> row) async {
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    try {
      await _orders.removeAssignment(row['id'] as String, actor: actor);
      if (mounted) _load();
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(friendlyError(e).message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    final l10n = AppLocalizations.of(context)!;
    final t = Theme.of(context);
    final orderQty = _order?.quantity ?? 0;
    final progressValue = orderQty > 0
        ? (_count(_progress['approved_pieces']) / orderQty)
              .clamp(0.0, 1.0)
              .toDouble()
        : 0.0;
    final operations = (_progress['operations'] as List?) ?? const [];
    final workers = (_progress['workers'] as List?) ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(_order?.orderNo ?? l10n.order),
        actions: [
          if (isManager && _order != null)
            IconButton(
              tooltip: l10n.editOrder,
              onPressed: _edit,
              icon: const Icon(Icons.edit_outlined),
            ),
          if (isManager && _order != null)
            TextButton(
              onPressed: _toggleOrder,
              child: Text(
                _order!.status == AppConstants.statusOpen
                    ? l10n.close
                    : l10n.reopen,
              ),
            ),
        ],
      ),
      floatingActionButton:
          isManager && _order?.status == AppConstants.statusOpen
          ? FloatingActionButton.extended(
              onPressed: _addAssignment,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(l10n.assign),
            )
          : null,
      body: _loading
          ? const LoadingView()
          : _error != null
          ? ErrorState(
              message: l10n.errorPrefix(_error!),
              retryLabel: l10n.retry,
              onRetry: _load,
            )
          : _order == null
          ? ErrorState(
              message: l10n.orderNotFound,
              retryLabel: l10n.retry,
              onRetry: _load,
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_order!.orderNo} • ${_order!.customerName}',
                        style: t.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.styleLabel(
                          '${_style?.code ?? ''} ${_style?.name ?? ''}'.trim(),
                        ),
                      ),
                      Text('${l10n.quantity}: ${_order!.quantity}'),
                      if (_order!.dueDate != null)
                        Text(l10n.dueDate('${_order!.dueDate}')),
                      const SizedBox(height: 8),
                      StatusChip(
                        label: _statusLabel(l10n, _order!.status),
                        color: _order!.status == AppConstants.statusOpen
                            ? Colors.blue
                            : Colors.grey,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionTitle(title: l10n.productionProgress),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(value: progressValue),
                      const SizedBox(height: 8),
                      Text(
                        '${l10n.assignedPieces}: ${_count(_progress['assigned_pieces'])}',
                      ),
                      Text(
                        '${l10n.submittedPieces}: ${_count(_progress['submitted_pieces'])}',
                      ),
                      Text(
                        '${l10n.approvedPieces}: ${_count(_progress['approved_pieces'])}',
                      ),
                      Text(
                        '${l10n.pendingPieces}: ${_count(_progress['pending_pieces'])}',
                      ),
                    ],
                  ),
                ),
                if (operations.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SectionTitle(title: l10n.operationProgress),
                  ...operations.map((dynamic op) {
                    final row = op as Map<String, Object?>;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: ListTile(
                          title: Text('${row['operation_name']}'),
                          subtitle: Text(
                            '${l10n.assignedPieces}: ${_count(row['assigned_pieces'])}  •  ${l10n.submittedPieces}: ${_count(row['submitted_pieces'])}  •  ${l10n.approvedPieces}: ${_count(row['approved_pieces'])}  •  ${l10n.pendingPieces}: ${_count(row['pending_pieces'])}',
                          ),
                        ),
                      ),
                    );
                  }),
                ],
                if (workers.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  SectionTitle(title: l10n.workerProgress),
                  ...workers.map((dynamic rowValue) {
                    final row = rowValue as Map<String, Object?>;
                    final exact = _count(row['exact_assigned_pieces']);
                    final shared = _count(row['shared_operation_count']);
                    final assignedText = exact > 0
                        ? '${l10n.assignedPieces}: $exact'
                        : '${l10n.sharedOperations}: $shared';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: ListTile(
                          title: Text('${row['worker_name']}'),
                          subtitle: Text(
                            '${l10n.assignedOperations}: ${_count(row['assigned_operations'])}  •  $assignedText\n'
                            '${l10n.submittedPieces}: ${_count(row['submitted_pieces'])}  •  ${l10n.approvedPieces}: ${_count(row['approved_pieces'])}  •  ${l10n.pendingPieces}: ${_count(row['pending_pieces'])}',
                          ),
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 16),
                SectionTitle(title: l10n.workerAssignments),
                if (_assignments.isEmpty)
                  EmptyState(
                    icon: Icons.group_outlined,
                    title: l10n.noAssignments,
                    message: l10n.noAssignmentsHint,
                  )
                else
                  ..._assignments.map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(
                            '${a['worker_name']} • ${a['operation_name']}',
                          ),
                          subtitle: Text(
                            '${l10n.ratePerPiece}: ${AppUtils.formatCurrency((a['rate_snapshot'] as num).toDouble())} ${l10n.perPiece}  •  ${l10n.qty('$orderQty')}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusChip(
                                label: _statusLabel(
                                  l10n,
                                  a['status'] as String,
                                ),
                                color: a['status'] == AppConstants.statusActive
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                              if (isManager)
                                PopupMenuButton<String>(
                                  onSelected: (action) {
                                    if (action == 'active') {
                                      _setAssignmentStatus(
                                        a,
                                        AppConstants.statusActive,
                                      );
                                    }
                                    if (action == 'inactive') {
                                      _setAssignmentStatus(
                                        a,
                                        AppConstants.statusInactive,
                                      );
                                    }
                                    if (action == 'remove') {
                                      _removeAssignment(a);
                                    }
                                  },
                                  itemBuilder: (ctx) => [
                                    if (a['status'] !=
                                        AppConstants.statusActive)
                                      PopupMenuItem(
                                        value: 'active',
                                        child: Text(l10n.activateAssignment),
                                      ),
                                    if (a['status'] !=
                                        AppConstants.statusInactive)
                                      PopupMenuItem(
                                        value: 'inactive',
                                        child: Text(l10n.deactivateAssignment),
                                      ),
                                    PopupMenuItem(
                                      value: 'remove',
                                      child: Text(l10n.delete),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
    );
  }
}
