import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../l10n/app_localizations.dart';

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});
  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  final _repo = MasterRepository();
  final _search = TextEditingController();
  String _statusFilter = '';
  late Future<List<Operation>> _future;
  @override
  void initState() {
    super.initState();
    _future = _repo.listOperations();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() => setState(() => _future = _repo.listOperations());

  List<Operation> _visibleOperations(List<Operation> items) {
    final query = _search.text.trim().toLowerCase();
    return items.where((o) {
      if (_statusFilter == 'active' && !o.isActive) return false;
      if (_statusFilter == 'inactive' && o.isActive) return false;
      if (query.isEmpty) return true;
      return o.name.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _edit([Operation? op]) async {
    final l10n = AppLocalizations.of(context)!;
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
                  op == null ? l10n.addOperation : l10n.editOperation,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: name,
                  decoration: InputDecoration(
                    labelText: l10n.operationName,
                    helperText: l10n.operationExamples,
                    helperMaxLines: 2,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? l10n.invalidOperationName
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: rate,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: l10n.defaultRate),
                  validator: (v) {
                    final n = double.tryParse(v?.trim() ?? '');
                    if (n == null || !n.isFinite || n < 0) {
                      return l10n.enterValidRate;
                    }
                    return null;
                  },
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.active),
                  value: active,
                  onChanged: (v) => setS(() => active = v),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!form.currentState!.validate()) return;
                    final actor = context.read<AppState>().currentUser;
                    if (op != null && op.isActive && !active) {
                      final confirm = await showDialog<bool>(
                        context: ctx,
                        builder: (_) => ConfirmDialog(
                          title: l10n.deactivateOperation,
                          message: l10n.deactivateOperationConfirm(op.name),
                          cancelLabel: l10n.cancel,
                          confirmLabel: l10n.deactivateOperation,
                          onConfirm: () {},
                        ),
                      );
                      if (confirm != true) return;
                    }
                    try {
                      await _repo.saveOperation(
                        actor: actor,
                        id: op?.id,
                        name: name.text,
                        defaultRate: double.parse(rate.text.trim()),
                        isActive: active,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              l10n.couldNotSave(friendlyError(e).message),
                            ),
                          ),
                        );
                      }
                    }
                  },
                  child: Text(l10n.save),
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
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.operations)),
      floatingActionButton: isManager
          ? FloatingActionButton(
              onPressed: () => _edit(),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      labelText: l10n.searchOperations,
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _statusFilter,
                  items: [
                    DropdownMenuItem(value: '', child: Text(l10n.all)),
                    DropdownMenuItem(value: 'active', child: Text(l10n.active)),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text(l10n.inactive),
                    ),
                  ],
                  onChanged: (v) => setState(() => _statusFilter = v ?? ''),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Operation>>(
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
                final all = snap.data ?? [];
                final items = _visibleOperations(all);
                if (items.isEmpty) {
                  if (all.isEmpty) {
                    return EmptyState(
                      icon: Icons.build_outlined,
                      title: l10n.noOperations,
                      message: l10n.noOperationsHint,
                      actionLabel: isManager ? l10n.addOperation : null,
                      onAction: isManager ? () => _edit() : null,
                    );
                  }
                  return EmptyState(
                    icon: Icons.search_off,
                    title: l10n.noMatches,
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
                          '${l10n.ratePerPiece}: ${AppUtils.formatCurrency(o.defaultRate)} ${l10n.perPiece}',
                        ),
                        trailing: StatusChip(
                          label: o.isActive ? l10n.active : l10n.inactive,
                          color: o.isActive ? Colors.green : Colors.grey,
                        ),
                        onTap: isManager ? () => _edit(o) : null,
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
