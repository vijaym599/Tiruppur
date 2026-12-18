import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/utils/app_exception.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../l10n/app_localizations.dart';

class WorkersScreen extends StatefulWidget {
  const WorkersScreen({super.key});
  @override
  State<WorkersScreen> createState() => _WorkersScreenState();
}

class _WorkersScreenState extends State<WorkersScreen> {
  final _repo = MasterRepository();
  final _auth = AuthRepository();
  final _search = TextEditingController();
  String _statusFilter = '';
  late Future<List<Worker>> _future;

  @override
  void initState() {
    super.initState();
    _future = _repo.listWorkers(actor: context.read<AppState>().currentUser);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    final actor = context.read<AppState>().currentUser;
    setState(() => _future = _repo.listWorkers(actor: actor));
  }

  List<Worker> _visibleWorkers(List<Worker> items) {
    final query = _search.text.trim().toLowerCase();
    return items.where((w) {
      if (_statusFilter == 'active' && !w.isActive) return false;
      if (_statusFilter == 'inactive' && w.isActive) return false;
      if (query.isEmpty) return true;
      return w.name.toLowerCase().contains(query) ||
          (w.phone ?? '').contains(query) ||
          (w.skill ?? '').toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _edit([Worker? w]) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final form = GlobalKey<FormState>();
    final name = TextEditingController(text: w?.name ?? '');
    final phone = TextEditingController(text: w?.phone ?? '');
    final skill = TextEditingController(text: w?.skill ?? '');
    final username = TextEditingController();
    final password = TextEditingController();
    bool active = w?.isActive ?? true;
    bool createLogin = w == null;

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final sheetL10n = AppLocalizations.of(ctx)!;
        return StatefulBuilder(
          builder: (ctx, setS) => Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Form(
              key: form,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      w == null ? sheetL10n.addWorker : sheetL10n.editWorker,
                      style: Theme.of(ctx).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: name,
                      decoration: InputDecoration(
                        labelText: sheetL10n.workerName,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? sheetL10n.invalidWorkerName
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: phone,
                      decoration: InputDecoration(
                        labelText: sheetL10n.phoneOptional,
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                        if (digits.isNotEmpty &&
                            (digits.length < 7 || digits.length > 15)) {
                          return sheetL10n.invalidPhone;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: skill,
                      decoration: InputDecoration(
                        labelText: sheetL10n.skillOptional,
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(sheetL10n.active),
                      value: active,
                      onChanged: (v) => setS(() => active = v),
                    ),
                    if (w == null)
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(sheetL10n.createLogin),
                        subtitle: Text(sheetL10n.createLoginHint),
                        value: createLogin,
                        onChanged: (v) => setS(() => createLogin = v),
                      ),
                    if (createLogin && w == null) ...[
                      TextFormField(
                        controller: username,
                        decoration: InputDecoration(
                          labelText: sheetL10n.loginUsername,
                        ),
                        validator: (v) =>
                            (createLogin && (v == null || v.trim().length < 3))
                            ? sheetL10n.invalidUsername
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: password,
                        decoration: InputDecoration(
                          labelText: sheetL10n.temporaryPassword,
                        ),
                        validator: (v) =>
                            (createLogin &&
                                (v == null ||
                                    v.length <
                                        AuthRepository.minPasswordLength))
                            ? sheetL10n.minCharacters(
                                AuthRepository.minPasswordLength,
                              )
                            : null,
                      ),
                    ],
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () async {
                        if (!form.currentState!.validate()) return;
                        final sheetMessenger = ScaffoldMessenger.of(ctx);
                        if (w != null && w.isActive && !active) {
                          final confirm = await showDialog<bool>(
                            context: ctx,
                            builder: (dialogCtx) => ConfirmDialog(
                              title: AppLocalizations.of(dialogCtx)!
                                  .deactivateWorker,
                              message: AppLocalizations.of(dialogCtx)!
                                  .deactivateWorkerConfirm(w.name),
                              cancelLabel: AppLocalizations.of(dialogCtx)!
                                  .cancel,
                              confirmLabel: AppLocalizations.of(dialogCtx)!
                                  .deactivateWorker,
                              onConfirm: () {},
                            ),
                          );
                          if (confirm != true) return;
                        }
                        try {
                          if (w == null &&
                              createLogin &&
                              await _auth.usernameExists(
                                username.text,
                                actor: actor,
                              )) {
                            throw const AppException(
                              'Username already exists. Please choose a different username.',
                              code: 'dup_username',
                            );
                          }
                          final saved = await _repo.saveWorker(
                            actor: actor,
                            id: w?.id,
                            name: name.text,
                            phone: phone.text,
                            skill: skill.text,
                            isActive: active,
                          );
                          if (w == null && createLogin) {
                            await _auth.createWorkerUser(
                              actor: actor,
                              name: name.text,
                              username: username.text,
                              password: password.text,
                              workerId: saved.id,
                            );
                          } else if (!saved.isActive) {
                            // Deactivation disables login; reactivating a
                            // profile leaves login access for the dedicated
                            // login toggle so manager intent is preserved.
                            await _auth.setWorkerLoginActive(
                              saved.id,
                              actor: actor,
                              isActive: false,
                            );
                          }
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          if (ctx.mounted) {
                            sheetMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  sheetL10n.couldNotSave(
                                    friendlyError(e).message,
                                  ),
                                ),
                              ),
                            );
                          }
                        }
                      },
                      child: Text(sheetL10n.save),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    if (ok == true && mounted) {
      _reload();
      messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
    }
  }

  Future<void> _setActive(Worker worker, bool isActive) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    if (!isActive) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => ConfirmDialog(
          title: AppLocalizations.of(ctx)!.deactivateWorker,
          message: AppLocalizations.of(ctx)!
              .deactivateWorkerConfirm(worker.name),
          cancelLabel: AppLocalizations.of(ctx)!.cancel,
          confirmLabel: AppLocalizations.of(ctx)!.deactivateWorker,
          onConfirm: () {},
        ),
      );
      if (ok != true) return;
    }
    try {
      await _repo.setWorkerActive(worker.id, actor: actor, isActive: isActive);
      if (!isActive) {
        // Deactivation disables access; reactivation does not silently
        // re-enable a login the manager had turned off.
        await _auth.setWorkerLoginActive(
          worker.id,
          actor: actor,
          isActive: false,
        );
      }
      _reload();
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(friendlyError(e).message)),
        );
      }
    }
  }

  Future<void> _resetPassword(Worker worker) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    final password = TextEditingController();
    final confirm = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dl10n = AppLocalizations.of(ctx)!;
        return AlertDialog(
          title: Text(dl10n.resetPasswordFor(worker.name)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: password,
                obscureText: true,
                decoration: InputDecoration(labelText: dl10n.newPassword),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: InputDecoration(labelText: dl10n.confirmPassword),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(dl10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(dl10n.save),
            ),
          ],
        );
      },
    );
    if (ok != true) return;
    if (password.text != confirm.text) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.passwordsDoNotMatch)),
        );
      }
      return;
    }
    try {
      await _auth.resetWorkerPassword(
        actor: actor,
        workerId: worker.id,
        newPassword: password.text,
      );
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.passwordChanged)));
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(friendlyError(e).message)),
        );
      }
    }
  }

  Future<void> _toggleLogin(Worker worker) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final actor = context.read<AppState>().currentUser;
    try {
      final logins = await _auth.listWorkerLogins(actor: actor);
      final row = logins.firstWhere(
        (r) => r['worker_id'] == worker.id,
        orElse: () => <String, Object?>{},
      );
      if (row.isEmpty) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.workerLoginMissing)),
          );
        }
        return;
      }
      final currentlyActive = (row['is_active'] as int) == 1;
      await _auth.setWorkerLoginActive(
        worker.id,
        actor: actor,
        isActive: !currentlyActive,
      );
      _reload();
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              currentlyActive ? l10n.loginDisabled : l10n.loginEnabled,
            ),
          ),
        );
      }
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.workers)),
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
                      labelText: l10n.searchWorkers,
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
            child: FutureBuilder<List<Worker>>(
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
                final items = _visibleWorkers(all);
                if (items.isEmpty) {
                  if (all.isEmpty) {
                    return EmptyState(
                      icon: Icons.groups_outlined,
                      title: l10n.noWorkers,
                      message: l10n.noWorkersHint,
                      actionLabel: isManager ? l10n.addWorker : null,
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
                    final w = items[i];
                    final details = [
                      if (w.skill?.isNotEmpty == true) w.skill!,
                      if (w.phone?.isNotEmpty == true) w.phone!,
                    ].join(' • ');
                    return AppCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            w.name.isNotEmpty ? w.name[0].toUpperCase() : '?',
                          ),
                        ),
                        title: Text(w.name),
                        subtitle: Text(
                          details.isEmpty ? l10n.noDetails : details,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusChip(
                              label: w.isActive ? l10n.active : l10n.inactive,
                              color: w.isActive ? Colors.green : Colors.grey,
                            ),
                            if (isManager)
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'reset') {
                                    _resetPassword(w);
                                  }
                                  if (action == 'toggle') {
                                    _toggleLogin(w);
                                  }
                                  if (action == 'active') {
                                    _setActive(w, !w.isActive);
                                  }
                                },
                                itemBuilder: (ctx) {
                                  final ml10n = AppLocalizations.of(ctx)!;
                                  return [
                                    PopupMenuItem(
                                      value: 'reset',
                                      child: Text(ml10n.resetWorkerPassword),
                                    ),
                                    PopupMenuItem(
                                      value: 'active',
                                      child: Text(
                                        w.isActive
                                            ? ml10n.deactivateWorker
                                            : ml10n.activateWorker,
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'toggle',
                                      child: Text(
                                        w.isActive
                                            ? ml10n.deactivateLogin
                                            : ml10n.activateLogin,
                                      ),
                                    ),
                                  ];
                                },
                              ),
                          ],
                        ),
                        onTap: isManager ? () => _edit(w) : null,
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
