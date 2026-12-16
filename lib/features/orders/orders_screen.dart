import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../data/repositories/work_repositories.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _repo = OrderRepository();
  late Future<List<Map<String, Object?>>> _future;
  @override
  void initState() {
    super.initState();
    _future = _repo.listOrders();
  }

  void _reload() => setState(() => _future = _repo.listOrders());

  Future<void> _create() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const OrderFormScreen()),
    );
    if (ok == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      floatingActionButton: isManager
          ? FloatingActionButton(
              onPressed: _create,
              child: const Icon(Icons.add),
            )
          : null,
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.assignment_outlined,
              title: 'No orders yet',
              message: 'Create an order, then assign operations to workers.',
              actionLabel: isManager ? 'Create order' : null,
              onAction: isManager ? _create : null,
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
                  title: Text('${o['order_no']} Ã¢â‚¬Â¢ ${o['customer_name']}'),
                  subtitle: Text(
                    '${o['style_code']} ${o['style_name']}  Ã¢â‚¬Â¢  Qty ${o['quantity']}  Ã¢â‚¬Â¢  ${(o['assignment_count'] as num).toInt()} assignments',
                  ),
                  trailing: StatusChip(
                    label: status == 'open' ? 'Open' : 'Closed',
                    color: status == 'open' ? Colors.blue : Colors.grey,
                  ),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            OrderDetailScreen(orderId: o['id'] as String),
                      ),
                    );
                    _reload();
                  },
                ),
              );
            },
          );
        },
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
  DateTime? _due;
  bool _saving = false;
  List<GarmentStyle> _styles = [];
  final _master = MasterRepository();
  final _orders = OrderRepository();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final styles = await _master.listStyles(includeInactive: false);
    if (!mounted) return;
    setState(() => _styles = styles);
  }

  @override
  void dispose() {
    _orderNo.dispose();
    _customer.dispose();
    _qty.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_styleId == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Select a style')));
      return;
    }
    setState(() => _saving = true);
    try {
      await _orders.saveOrder(
        actor: context.read<AppState>().currentUser,
        orderNo: _orderNo.text,
        customerName: _customer.text,
        styleId: _styleId!,
        quantity: int.parse(_qty.text.trim()),
        status: 'open',
        dueDate: _due == null ? null : AppUtils.dateKey(_due!),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save order: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New order')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _orderNo,
                  decoration: const InputDecoration(labelText: 'Order number'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customer,
                  decoration: const InputDecoration(labelText: 'Customer name'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _styleId,
                  decoration: const InputDecoration(labelText: 'Garment style'),
                  items: _styles
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text('${s.code} Ã¢â‚¬Â¢ ${s.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _styleId = v),
                  validator: (v) => v == null ? 'Select a style' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _qty,
                  decoration: const InputDecoration(
                    labelText: 'Order quantity (pieces)',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    final n = int.tryParse(v?.trim() ?? '');
                    if (n == null || n <= 0) return 'Enter a valid quantity';
                    return null;
                  },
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
                        ? 'Due date (optional)'
                        : 'Due: ${AppUtils.formatDate(_due!)}',
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving...' : 'Create order'),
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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final order = await _orders.getOrder(widget.orderId);
    GarmentStyle? style;
    if (order != null) {
      final styles = await _master.listStyles();
      style = styles.where((s) => s.id == order.styleId).firstOrNull;
    }
    final assignments = await _orders.listAssignments(widget.orderId);
    if (!mounted) return;
    setState(() {
      _order = order;
      _style = style;
      _assignments = assignments;
      _loading = false;
    });
  }

  Future<void> _addAssignment() async {
    if (_order == null) return;
    final workers = (await _master.listWorkers(includeInactive: false));
    final ops = await _master.listStyleOperations(_order!.styleId);
    if (!mounted) return;
    if (workers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add active workers first.')),
      );
      return;
    }
    if (ops.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Map operations to this style first.')),
      );
      return;
    }
    String? workerId = workers.first.id;
    String? styleOpId = ops.first['id'] as String;
    double rate = (ops.first['rate'] as num).toDouble();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Assign operation to worker'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: workerId,
                decoration: const InputDecoration(labelText: 'Worker'),
                items: workers
                    .map(
                      (w) => DropdownMenuItem(value: w.id, child: Text(w.name)),
                    )
                    .toList(),
                onChanged: (v) => setS(() => workerId = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: styleOpId,
                decoration: const InputDecoration(labelText: 'Operation'),
                items: ops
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
                    final row = ops.firstWhere((x) => x['id'] == v);
                    rate = (row['rate'] as num).toDouble();
                  });
                },
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Rate snapshot: ${AppUtils.formatCurrency(rate)} / piece',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && workerId != null && styleOpId != null) {
      final actor = context.read<AppState>().currentUser;
      final row = ops.firstWhere((x) => x['id'] == styleOpId);
      await _orders.addAssignment(
        actor: actor,
        orderId: _order!.id,
        workerId: workerId!,
        styleOperationId: styleOpId!,
        operationId: row['operation_id'] as String,
        rateSnapshot: (row['rate'] as num).toDouble(),
      );
      _load();
    }
  }

  Future<void> _toggleOrder() async {
    if (_order == null) return;
    final next = _order!.status == 'open' ? 'closed' : 'open';
    await _orders.saveOrder(
      actor: context.read<AppState>().currentUser,
      id: _order!.id,
      orderNo: _order!.orderNo,
      customerName: _order!.customerName,
      styleId: _order!.styleId,
      quantity: _order!.quantity,
      status: next,
      dueDate: _order!.dueDate,
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_order?.orderNo ?? 'Order'),
        actions: [
          if (isManager && _order != null)
            TextButton(
              onPressed: _toggleOrder,
              child: Text(_order!.status == 'open' ? 'Close' : 'Reopen'),
            ),
        ],
      ),
      floatingActionButton: isManager
          ? FloatingActionButton.extended(
              onPressed: _addAssignment,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Assign'),
            )
          : null,
      body: _loading
          ? const LoadingView()
          : _order == null
          ? const Center(child: Text('Order not found'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_order!.orderNo} Ã¢â‚¬Â¢ ${_order!.customerName}',
                        style: t.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Style: ${_style?.code ?? ''} ${_style?.name ?? ''}',
                      ),
                      Text('Quantity: ${_order!.quantity}'),
                      if (_order!.dueDate != null)
                        Text('Due: ${_order!.dueDate}'),
                      const SizedBox(height: 8),
                      StatusChip(
                        label: _order!.status == 'open' ? 'Open' : 'Closed',
                        color: _order!.status == 'open'
                            ? Colors.blue
                            : Colors.grey,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Worker assignments', style: t.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_assignments.isEmpty)
                  const EmptyState(
                    icon: Icons.group_outlined,
                    title: 'No assignments',
                    message: 'Assign operations to workers for this order.',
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
                            '${a['worker_name']} Ã¢â‚¬Â¢ ${a['operation_name']}',
                          ),
                          subtitle: Text(
                            'Rate: ${AppUtils.formatCurrency((a['rate_snapshot'] as num).toDouble())} / piece  Ã¢â‚¬Â¢  ${a['status']}',
                          ),
                          trailing: isManager
                              ? IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () async {
                                    final messenger = ScaffoldMessenger.of(
                                      context,
                                    );
                                    try {
                                      await _orders.removeAssignment(
                                        actor: context
                                            .read<AppState>()
                                            .currentUser,
                                        a['id'] as String,
                                      );
                                      _load();
                                    } catch (e) {
                                      if (!mounted) return;
                                      messenger.showSnackBar(
                                        SnackBar(content: Text('$e')),
                                      );
                                    }
                                  },
                                )
                              : null,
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
