import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_utils.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

class StylesScreen extends StatefulWidget {
  const StylesScreen({super.key});
  @override
  State<StylesScreen> createState() => _StylesScreenState();
}

class _StylesScreenState extends State<StylesScreen> {
  final _repo = MasterRepository();
  late Future<List<GarmentStyle>> _future;
  @override
  void initState() {
    super.initState();
    _future = _repo.listStyles();
  }

  void _reload() => setState(() => _future = _repo.listStyles());

  Future<void> _addOrEdit([GarmentStyle? style]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StyleForm(style: style),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    return Scaffold(
      appBar: AppBar(title: const Text('Garment Styles')),
      floatingActionButton: isManager
          ? FloatingActionButton(
              onPressed: () => _addOrEdit(),
              child: const Icon(Icons.add),
            )
          : null,
      body: FutureBuilder<List<GarmentStyle>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.checkroom_outlined,
              title: 'No styles yet',
              message: 'Add a garment style to start creating orders.',
              actionLabel: isManager ? 'Add style' : null,
              onAction: isManager ? () => _addOrEdit() : null,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final s = items[i];
              return AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  title: Text('${s.code} Ã¢â‚¬Â¢ ${s.name}'),
                  subtitle: Text(
                    s.description?.isNotEmpty == true
                        ? s.description!
                        : (s.isActive ? 'Active' : 'Inactive'),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StatusChip(
                        label: s.isActive ? 'Active' : 'Inactive',
                        color: s.isActive ? Colors.green : Colors.grey,
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StyleDetailScreen(styleId: s.id),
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

class _StyleForm extends StatefulWidget {
  final GarmentStyle? style;
  const _StyleForm({this.style});
  @override
  State<_StyleForm> createState() => _StyleFormState();
}

class _StyleFormState extends State<_StyleForm> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  bool _active = true;
  bool _saving = false;
  final _repo = MasterRepository();

  @override
  void initState() {
    super.initState();
    final s = widget.style;
    if (s != null) {
      _code.text = s.code;
      _name.text = s.name;
      _desc.text = s.description ?? '';
      _active = s.isActive;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _repo.saveStyle(
        actor: context.read<AppState>().currentUser,
        id: widget.style?.id,
        code: _code.text,
        name: _name.text,
        description: _desc.text,
        isActive: _active,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.style == null ? 'Add style' : 'Edit style',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _code,
              decoration: const InputDecoration(
                labelText: 'Style code (e.g. ST-101)',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Style name'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _desc,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class StyleDetailScreen extends StatefulWidget {
  final String styleId;
  const StyleDetailScreen({super.key, required this.styleId});
  @override
  State<StyleDetailScreen> createState() => _StyleDetailScreenState();
}

class _StyleDetailScreenState extends State<StyleDetailScreen> {
  final _repo = MasterRepository();
  GarmentStyle? _style;
  List<Map<String, Object?>> _ops = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final styles = await _repo.listStyles();
    final style = styles.where((s) => s.id == widget.styleId).firstOrNull;
    final ops = await _repo.listStyleOperations(widget.styleId);
    if (!mounted) return;
    setState(() {
      _style = style;
      _ops = ops;
      _loading = false;
    });
  }

  Future<void> _addOperation() async {
    final allOps = await _repo.listOperations();
    final available = allOps.where((o) => o.isActive).toList();
    if (!mounted) return;
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create an operation first.')),
      );
      return;
    }
    Operation? selected = available.first;
    final rateCtrl = TextEditingController(
      text: available.first.defaultRate.toStringAsFixed(2),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Add operation to style'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Operation>(
                initialValue: selected,
                items: available
                    .map((o) => DropdownMenuItem(value: o, child: Text(o.name)))
                    .toList(),
                onChanged: (v) {
                  setS(() {
                    selected = v;
                    rateCtrl.text = (v?.defaultRate ?? 0).toStringAsFixed(2);
                  });
                },
                decoration: const InputDecoration(labelText: 'Operation'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: rateCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Rate per piece (Ã¢â€šÂ¹)',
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
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && selected != null) {
      final rate =
          double.tryParse(rateCtrl.text.trim()) ?? selected!.defaultRate;
      await _repo.upsertStyleOperation(
        actor: context.read<AppState>().currentUser,
        styleId: widget.styleId,
        operationId: selected!.id,
        rate: rate,
      );
      _load();
    }
  }

  Future<void> _edit() async {
    if (_style == null) return;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StyleForm(style: _style),
    );
    if (saved == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final isManager = context.watch<AppState>().isManager;
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_style?.name ?? 'Style'),
        actions: [
          if (isManager)
            IconButton(onPressed: _edit, icon: const Icon(Icons.edit_outlined)),
        ],
      ),
      floatingActionButton: isManager
          ? FloatingActionButton.extended(
              onPressed: _addOperation,
              icon: const Icon(Icons.add),
              label: const Text('Add operation'),
            )
          : null,
      body: _loading
          ? const LoadingView()
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_style != null)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_style!.code} Ã¢â‚¬Â¢ ${_style!.name}',
                          style: t.textTheme.titleMedium,
                        ),
                        if (_style!.description != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _style!.description!,
                            style: t.textTheme.bodyMedium?.copyWith(
                              color: t.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        StatusChip(
                          label: _style!.isActive ? 'Active' : 'Inactive',
                          color: _style!.isActive ? Colors.green : Colors.grey,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Text('Operations & rates', style: t.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_ops.isEmpty)
                  const EmptyState(
                    icon: Icons.build_outlined,
                    title: 'No operations mapped',
                    message: 'Add stitching operations and their piece rates for this style.',
                  )
                else
                  ..._ops.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: ListTile(
                          title: Text(r['operation_name'] as String),
                          subtitle: Text(
                            'Rate: ${AppUtils.formatCurrency((r['rate'] as num).toDouble())} / piece',
                          ),
                          trailing: isManager
                              ? IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () async {
                                    await _repo.deleteStyleOperation(
                                      actor: context
                                          .read<AppState>()
                                          .currentUser,
                                      r['id'] as String,
                                    );
                                    _load();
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
