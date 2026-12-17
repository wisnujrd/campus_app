import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../repositories/account_repository.dart';

class BackendAccountsPage extends ConsumerWidget {
  const BackendAccountsPage({super.key});

  static String _requestId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    Map<String, String> programs, {
    CampusAccount? account,
  }) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(accountRepositoryProvider);
    final requestId = _requestId();
    var role = account?.role ?? 'student';
    var name = account?.name ?? '';
    var identifier = account?.identifier ?? '';
    var program = account?.program;
    var cohort = account?.cohort?.toString() ?? '';
    var email = '';
    var password = '';
    String? error;
    var busy = false;
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, refresh) {
          Widget field(
            String label,
            String value,
            ValueChanged<String> changed, {
            bool obscure = false,
          }) {
            return TextFormField(
              initialValue: value,
              enabled: !busy,
              obscureText: obscure,
              autocorrect: !obscure,
              enableSuggestions: !obscure,
              decoration: InputDecoration(labelText: label),
              onChanged: changed,
            );
          }

          return AlertDialog(
            scrollable: true,
            title: Text(account == null ? l.accountCreate : l.accountEdit),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (account == null)
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      items: [
                        DropdownMenuItem(
                          value: 'student',
                          child: Text(l.student),
                        ),
                        DropdownMenuItem(
                          value: 'lecturer',
                          child: Text(l.lecturer),
                        ),
                      ],
                      onChanged: busy
                          ? null
                          : (value) => refresh(() => role = value!),
                    ),
                  field(l.accountName, name, (value) => name = value),
                  if (account == null) ...[
                    field(l.email, email, (value) => email = value),
                    field(
                      l.accountInitialPassword,
                      '',
                      (value) => password = value,
                      obscure: true,
                    ),
                  ],
                  field(
                    role == 'student' ? 'NIM' : 'NIDN',
                    identifier,
                    (value) => identifier = value,
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: program,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.accountProgram),
                    items: [
                      for (final entry in programs.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: busy ? null : (value) => program = value,
                  ),
                  if (role == 'student')
                    field(l.accountCohort, cohort, (value) => cohort = value),
                  if (error != null) Text(error!),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(dialog),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        refresh(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          await repo.update({
                            'operation': account == null ? 'create' : 'edit',
                            if (account == null) ...{
                              'requestId': requestId,
                              'email': email,
                              'password': password,
                              'role': role,
                            } else
                              'id': account.id,
                            'name': name,
                            'program': program,
                            'identifier': identifier,
                            'cohort': role == 'student'
                                ? int.tryParse(cohort)
                                : null,
                          });
                          if (dialog.mounted) Navigator.pop(dialog, true);
                        } on FunctionException catch (failure) {
                          if (dialog.mounted) {
                            refresh(() {
                              busy = false;
                              error = failure.status == 409
                                  ? l.accountDuplicate
                                  : l.adminError;
                            });
                          }
                        } catch (_) {
                          if (dialog.mounted) {
                            refresh(() {
                              busy = false;
                              error = l.adminError;
                            });
                          }
                        }
                      },
                child: Text(l.accountSave),
              ),
            ],
          );
        },
      ),
    );
    if (created == true && context.mounted) ref.invalidate(accountsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final programs = ref.watch(accountProgramsProvider);
    final accounts = ref.watch(accountsProvider);
    if (accounts.isLoading || programs.isLoading) return const LoadingView();
    if (accounts.hasError || programs.hasError) {
      return MessageView(
        icon: Icons.error_outline,
        message: l.adminError,
        action: TextButton(
          onPressed: () {
            ref.invalidate(accountsProvider);
            ref.invalidate(accountProgramsProvider);
          },
          child: Text(l.accountRefresh),
        ),
      );
    }
    final programNames = programs.requireValue;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SectionTitle(l.adminUsers),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: () => _edit(context, ref, programNames),
            child: Text(l.accountCreate),
          ),
        ),
        const SizedBox(height: 16),
        for (final account in accounts.requireValue)
          AppCard(
            child: ListTile(
              title: Text(account.name),
              subtitle: Text(
                '${account.identifier} · ${programNames[account.program] ?? ''}',
              ),
              onTap: () => _edit(context, ref, programNames, account: account),
              trailing: Switch(
                value: account.active,
                onChanged: (active) async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (dialog) => AlertDialog(
                      title: Text(l.adminConfirm),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialog),
                          child: Text(l.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(dialog, true),
                          child: Text(l.accountSave),
                        ),
                      ],
                    ),
                  );
                  if (confirm != true || !context.mounted) return;
                  try {
                    await ref.read(accountRepositoryProvider).update({
                      'operation': 'status',
                      'id': account.id,
                      'active': active,
                    });
                    if (context.mounted) ref.invalidate(accountsProvider);
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(l.adminError)));
                    }
                  }
                },
              ),
            ),
          ),
      ],
    );
  }
}
