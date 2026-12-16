import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});
  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  final _repo = MasterRepository();
  late Future<List<Operation>> _future;
  @override
  void initState() {
    super.initState();
    _future = _repo.listOperations();
  }

  void _reload() => setState(() => _future = _repo.listOperations());

  Future<void> _edit([Operation? op]) async {
    final form = GlobalKey<FormState>();
    final name = TextEditingController(text: op?.name ?? '');
    final rate = TextEditingController(
      text: op?.defaultRate.toStringAsFixed(2) ?? '',
    );
    bool active = op?.isActive ?? true;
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
                  op == null ? 'Add operation' : 'Edit operation',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'Operation name (e.g. Sleeve attach)',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: rate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Default rate per piece (â‚¹)',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v?.trim() ?? '');
                    if (n == null || n < 0) return 'Enter a valid rate';
                    return null;
                  },
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: active,
                  onChanged: (v) => setS(() => active = v),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!form.currentState!.validate()) return;
                    try {
                      await _repo.saveOperation(
                        actor: context.read<AppState>().currentUser,
                        id: op?.id,
                        name: name.text,
                        defaultRate: double.parse(rate.text.trim()),
                        isActive: active,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Could not save: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    return Scaffold(
      appBar: AppBar(title: const Text('Operations')),
      floatingActionButton: isManager
          ? FloatingActionButton(
              onPressed: () => _edit(),
              child: const Icon(Icons.add),
            )
          : null,
      body: FutureBuilder<List<Operation>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.build_outlined,
              title: 'No operations yet',
              message: 'Add reusable stitching operations with default rates.',
              actionLabel: isManager ? 'Add operation' : null,
              onAction: isManager ? () => _edit() : null,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final o = items[i];
              return AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  title: Text(o.name),
                  subtitle: Text(
                    'Default: ${AppUtils.formatCurrency(o.defaultRate)} / piece',
                  ),
                  trailing: StatusChip(
                    label: o.isActive ? 'Active' : 'Inactive',
                    color: o.isActive ? Colors.green : Colors.grey,
                  ),
                  onTap: isManager ? () => _edit(o) : null,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
