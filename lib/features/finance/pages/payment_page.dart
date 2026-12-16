import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/errors/error_cause.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/models/entities.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/ui.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../models/payment.dart';
import '../providers/payment_providers.dart';
import '../repositories/payment_repository.dart';

String _money(AppLocalizations l, int amount) => NumberFormat.currency(
  locale: l.localeName,
  symbol: 'Rp ',
  decimalDigits: 0,
).format(amount);

class TuitionLink extends ConsumerWidget {
  const TuitionLink({super.key, this.paidOnly = false});
  final bool paidOnly;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final List<Bill> bills;
    try {
      bills = ref.watch(paymentSummaryProvider);
    } catch (e) {
      if (!causedBy<PaymentIssue>(e) && !causedBy<FeatureUnavailable>(e)) {
        rethrow;
      }
      return const SizedBox.shrink();
    }
    final bill =
        bills.where((b) => b.status != 'paid').firstOrNull ?? bills.firstOrNull;
    if (paidOnly && bill?.status != 'paid') return const SizedBox.shrink();
    return AppCard(
      onTap: () => context.go('/finance'),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const ServiceIcon(Icons.receipt_long),
        title: Text(l.finance),
        subtitle: Text(
          bill == null
              ? l.payEmpty
              : '${_money(l, bill.totalAmount)} · ${bill.status == 'paid' ? l.payPaid : l.payUnpaid}',
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class PaymentPage extends ConsumerStatefulWidget {
  const PaymentPage({super.key});
  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  Timer? _timer;
  Method _method = Method.va;
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _status(AppLocalizations l, PaymentStatus status) => switch (status) {
    PaymentStatus.pending => l.payPending,
    PaymentStatus.success => l.paySuccess,
    PaymentStatus.failed => l.payFailed,
    PaymentStatus.expired => l.payExpired,
    PaymentStatus.cancelled => l.payCancelled,
  };

  Future<void> _act(String? confirm, void Function() action) async {
    final l = AppLocalizations.of(context);
    if (confirm != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(confirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
      );
      if (!mounted || ok != true) return;
    }
    try {
      action();
      ref.invalidate(paymentSummaryProvider);
      ref.invalidate(studentSummaryProvider);
    } on PaymentIssue {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.payError)));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final PaymentRepository repo;
    final List<Bill> bills;
    final List<Payment> history;
    try {
      repo = ref.watch(paymentRepositoryProvider);
      bills = repo.bills();
      history = repo.history();
    } catch (e) {
      if (causedBy<FeatureUnavailable>(e)) return const NotConnectedView();
      if (!causedBy<PaymentIssue>(e)) rethrow;
      return Center(child: Text(l.payError));
    }
    final simulator = switch (repo) {
      MockPaymentRepository mock => mock,
      _ => null,
    };
    final pending = history.any((p) => p.status == PaymentStatus.pending);
    if (pending) {
      _timer ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
    final date = DateFormat.yMMMd(l.localeName);
    final timestamp = DateFormat.yMMMd(l.localeName).add_Hm();
    final now = ref.read(paymentClockProvider)();
    String method(Method m) => m == Method.va ? l.payVa : l.payQris;
    return CampusPage(
      title: l.finance,
      subtitle: l.payDemo,
      children: [
        if (bills.isEmpty) AppCard(child: Text(l.payEmpty)),
        CardGrid(
          maxColumns: 2,
          children: [
            for (final bill in bills)
              AppCard(
                color: AppColors.blue,
                child: DefaultTextStyle(
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${l.payBill} · ${bill.semesterId.replaceFirst('sm-', 'Semester ')}',
                      ),
                      Text(
                        _money(l, bill.totalAmount),
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('${l.payDue} · ${date.format(bill.dueDate)}'),
                      Text(
                        bill.status == 'paid' ? l.payPaid : l.payUnpaid,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (bill.status != 'paid' &&
                          !history.any(
                            (p) =>
                                p.billId == bill.id &&
                                p.status == PaymentStatus.pending,
                          )) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<Method>(
                          isExpanded: true,
                          initialValue: _method,
                          items: [
                            for (final m in Method.values)
                              DropdownMenuItem(
                                value: m,
                                child: Text(
                                  method(m),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (m) =>
                              setState(() => _method = m ?? Method.va),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.blue,
                          ),
                          onPressed: () => _act(
                            l.payConfirm,
                            () => repo.start(bill.id, _method),
                          ),
                          child: Text(l.pay),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
        SectionTitle(l.payHistory),
        if (history.isEmpty) Text(l.payNoHistory),
        CardGrid(
          maxColumns: 2,
          children: [
            for (final p in history)
              AppCard(
                child: ExpansionTile(
                  key: PageStorageKey(p.id),
                  initiallyExpanded: p.status == PaymentStatus.pending,
                  tilePadding: EdgeInsets.zero,
                  title: Text(_money(l, p.amount)),
                  subtitle: Text(
                    '${_status(l, p.status)} · ${timestamp.format(p.created)}',
                  ),
                  children: [
                    if (p.status == PaymentStatus.success)
                      Text(
                        l.payReceipt,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    // Keep the editable text's scroll offset separate from
                    // the expansion flag stored under the transaction key.
                    SelectableText(
                      p.id,
                      key: const PageStorageKey('payment-reference-scroll'),
                    ),
                    Text('${method(p.method)} · ${p.billId}'),
                    if (p.finished != null) Text(timestamp.format(p.finished!)),
                    if (p.status == PaymentStatus.pending) ...[
                      Text(p.method == Method.va ? l.payVaHelp : l.payQrHelp),
                      Text(
                        '${l.attSession} · ${p.expires.difference(now).inSeconds.clamp(0, 900) ~/ 60}:${(p.expires.difference(now).inSeconds.clamp(0, 900) % 60).toString().padLeft(2, '0')}',
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => _act(null, () => repo.check(p.id)),
                            child: Text(l.payCheck),
                          ),
                          TextButton(
                            onPressed: () => _act(
                              l.payCancelConfirm,
                              () => repo.cancel(p.id),
                            ),
                            child: Text(l.payCancel),
                          ),
                          if (simulator != null) ...[
                            FilledButton(
                              onPressed: () => _act(
                                null,
                                () => simulator.simulate(
                                  p.id,
                                  PaymentStatus.success,
                                ),
                              ),
                              child: Text(l.paySuccessDemo),
                            ),
                            TextButton(
                              onPressed: () => _act(
                                null,
                                () => simulator.simulate(
                                  p.id,
                                  PaymentStatus.failed,
                                ),
                              ),
                              child: Text(l.payFailDemo),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
