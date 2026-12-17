import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../finance/models/payment.dart';
import '../models/admin_models.dart';
import '../providers/billing_providers.dart';
import '../repositories/supabase_billing_admin_repository.dart';

class BackendBillingPage extends ConsumerStatefulWidget {
  const BackendBillingPage({super.key});
  @override
  ConsumerState<BackendBillingPage> createState() => _BackendBillingPageState();
}

class _BackendBillingPageState extends ConsumerState<BackendBillingPage> {
  String query = '';
  String? filter;
  String? selected;

  void _reload() {
    ref.invalidate(adminBillsProvider);
    ref.invalidate(adminBillStudentsProvider);
    ref.invalidate(adminBillSemestersProvider);
    if (selected != null) ref.invalidate(adminBillPaymentsProvider(selected!));
  }

  String _money(AppLocalizations l, int amount) => NumberFormat.currency(
    locale: l.localeName,
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(amount);

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    List<AdminOption> students,
    List<AdminOption> semesters, [
    AdminBillRow? row,
  ]) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(billingAdminRepositoryProvider);
    if (repo == null) return;
    var student = row?.bill.studentId ?? students.firstOrNull?.id ?? '';
    var semester = row?.bill.semesterId ?? semesters.firstOrNull?.id ?? '';
    var amount = row?.bill.totalAmount.toString() ?? '';
    var due = row?.bill.dueDate ?? DateTime.now().add(const Duration(days: 14));
    String? error;
    var busy = false;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, refresh) => AlertDialog(
          scrollable: true,
          title: Text(row == null ? l.learnAdd : l.learnEdit),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: student,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.student),
                  items: [
                    for (final option in students)
                      DropdownMenuItem(
                        value: option.id,
                        child: Text(
                          option.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => refresh(() => student = value ?? ''),
                ),
                DropdownButtonFormField<String>(
                  initialValue: semester,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.profileTerm),
                  items: [
                    for (final option in semesters)
                      DropdownMenuItem(
                        value: option.id,
                        child: Text(option.label),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (value) => refresh(() => semester = value ?? ''),
                ),
                TextFormField(
                  initialValue: amount,
                  keyboardType: TextInputType.number,
                  enabled: !busy,
                  decoration: InputDecoration(labelText: l.adminAmount),
                  onChanged: (value) => amount = value,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final date = await showDatePicker(
                              context: dialog,
                              initialDate: due,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (date != null) refresh(() => due = date);
                          },
                    child: Text(
                      '${l.payDue} · ${DateFormat.yMMMd(l.localeName).format(due)}',
                    ),
                  ),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(color: Theme.of(dialog).colorScheme.error),
                  ),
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
                        await repo.saveBill(
                          id: row?.bill.id,
                          student: student,
                          semester: semester,
                          amount: int.tryParse(amount) ?? 0,
                          due: due,
                        );
                        if (dialog.mounted) Navigator.pop(dialog, true);
                      } on AdminIssue catch (issue) {
                        if (dialog.mounted) {
                          refresh(() {
                            busy = false;
                            error = switch (issue) {
                              AdminIssue.duplicate => l.adminError,
                              AdminIssue.inUse => l.adminError,
                              _ => l.adminError,
                            };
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
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _settle(
    BuildContext context,
    Payment payment,
    PaymentStatus outcome,
  ) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(billingAdminRepositoryProvider);
    if (repo == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: Text(l.adminSettleConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(MaterialLocalizations.of(dialog).okButtonLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await repo.settle(payment.id, outcome);
      _reload();
    } on AdminIssue {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.adminError)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.adminError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bills = ref.watch(adminBillsProvider);
    final students = ref.watch(adminBillStudentsProvider);
    final semesters = ref.watch(adminBillSemestersProvider);
    if (bills.isLoading || students.isLoading || semesters.isLoading) {
      return const LoadingView();
    }
    if (bills.hasError || students.hasError || semesters.hasError) {
      return MessageView(
        icon: Icons.error_outline,
        message: l.adminError,
        action: TextButton(onPressed: _reload, child: Text(l.accountRefresh)),
      );
    }
    final billRows = bills.requireValue;
    final visible = billRows.where((row) {
      final haystack = '${row.studentName} ${row.bill.id} ${row.semesterCode}'
          .toLowerCase();
      return haystack.contains(query) &&
          (filter == null || row.bill.status == filter);
    }).toList();
    final selectedRow = billRows
        .where((row) => row.bill.id == selected)
        .firstOrNull;
    final payments = selected == null
        ? null
        : ref.watch(adminBillPaymentsProvider(selected!));
    final date = DateFormat.yMMMd(l.localeName);
    final timestamp = DateFormat.yMMMd(l.localeName).add_Hm();
    String status(PaymentStatus value) => switch (value) {
      PaymentStatus.pending => l.payPending,
      PaymentStatus.success => l.paySuccess,
      PaymentStatus.failed => l.payFailed,
      PaymentStatus.expired => l.payExpired,
      PaymentStatus.cancelled => l.payCancelled,
    };
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        SectionTitle(l.finance),
        Text(l.adminBillingNote),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            hintText: l.adminFilter,
            prefixIcon: const Icon(Icons.search),
          ),
          onChanged: (value) =>
              setState(() => query = value.trim().toLowerCase()),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(l.noticeAll),
              selected: filter == null,
              onSelected: (_) => setState(() => filter = null),
            ),
            ChoiceChip(
              label: Text(l.payUnpaid),
              selected: filter == 'unpaid',
              onSelected: (_) => setState(() => filter = 'unpaid'),
            ),
            ChoiceChip(
              label: Text(l.payPaid),
              selected: filter == 'paid',
              onSelected: (_) => setState(() => filter = 'paid'),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => _edit(
              context,
              ref,
              students.requireValue,
              semesters.requireValue,
            ),
            icon: const Icon(Icons.add),
            label: Text(l.learnAdd),
          ),
        ),
        if (visible.isEmpty) Text(l.learnEmpty),
        for (final row in visible)
          AppCard(
            child: ListTile(
              title: Text(row.studentName),
              subtitle: Text(
                '${row.semesterCode} · ${_money(l, row.bill.totalAmount)} · '
                '${row.bill.status == 'paid' ? l.payPaid : l.payUnpaid}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => setState(() => selected = row.bill.id),
            ),
          ),
        if (selectedRow != null) ...[
          SectionTitle(
            '${selectedRow.studentName} · ${selectedRow.semesterCode}',
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _edit(
                  context,
                  ref,
                  students.requireValue,
                  semesters.requireValue,
                  selectedRow,
                ),
                child: Text(l.learnEdit),
              ),
              Text(
                '${_money(l, selectedRow.bill.totalAmount)} · '
                '${l.payDue} ${date.format(selectedRow.bill.dueDate)}',
              ),
            ],
          ),
          SectionTitle(l.payHistory),
          if (payments == null || payments.isLoading)
            const LoadingView()
          else if (payments.hasError)
            MessageView(
              icon: Icons.error_outline,
              message: l.adminError,
              action: TextButton(
                onPressed: _reload,
                child: Text(l.accountRefresh),
              ),
            )
          else if (payments.requireValue.isEmpty)
            Text(l.payNoHistory)
          else
            for (final payment in payments.requireValue)
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_money(l, payment.amount)} · ${status(payment.status)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${payment.method.name.toUpperCase()} · '
                      '${timestamp.format(payment.created)}',
                    ),
                    SelectableText(payment.id),
                    if (payment.finished != null)
                      Text(timestamp.format(payment.finished!)),
                    if (payment.status == PaymentStatus.pending)
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => _settle(
                              context,
                              payment,
                              PaymentStatus.success,
                            ),
                            child: Text(l.adminMarkPaid),
                          ),
                          TextButton(
                            onPressed: () =>
                                _settle(context, payment, PaymentStatus.failed),
                            child: Text(l.adminMarkFailed),
                          ),
                          TextButton(
                            onPressed: () => _settle(
                              context,
                              payment,
                              PaymentStatus.cancelled,
                            ),
                            child: Text(l.adminMarkCancelled),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
        ],
      ],
    );
  }
}
