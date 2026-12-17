import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/errors/error_cause.dart';
import '../../../core/errors/feature_unavailable.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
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
    // Hidden while loading, for other roles and when bills cannot be read.
    final bills = ref.watch(paymentSummaryProvider).value;
    if (bills == null) return const SizedBox.shrink();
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

  /// Lapsed transactions already handed to the gateway to record.
  final _lapsed = <String>{};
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

  void _reload() {
    ref.invalidate(paymentSummaryProvider);
    ref.invalidate(paymentHistoryProvider);
    ref.invalidate(paymentSandboxProvider);
    ref.invalidate(studentSummaryProvider);
  }

  /// Keeps the countdown moving while a transaction is pending. Once one runs
  /// out, the gateway is asked to record it as expired and the page reloads.
  void _watch(bool live, List<Payment> history) {
    // Lapsed before the page saw it pending: shown expired, not yet recorded.
    final stale = [
      for (final p in history)
        if (live &&
            p.status == PaymentStatus.expired &&
            p.finished == null &&
            _lapsed.add(p.id))
          p.id,
    ];
    if (stale.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _expire(stale));
    }
    if (!live || !history.any((p) => p.status == PaymentStatus.pending)) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = ref.read(paymentClockProvider)();
      final history = ref.read(paymentHistoryProvider).value ?? const [];
      final lapsed = [
        for (final p in history)
          if (p.status == PaymentStatus.pending &&
              !now.isBefore(p.expires) &&
              _lapsed.add(p.id))
            p.id,
      ];
      if (lapsed.isNotEmpty) unawaited(_expire(lapsed));
      setState(() {});
    });
  }

  /// The gateway decides by its own clock; a refusal leaves the transaction
  /// for the next check or checkout to record.
  Future<void> _expire(List<String> ids) async {
    if (!mounted) return;
    final repo = ref.read(paymentRepositoryProvider);
    for (final id in ids) {
      try {
        await repo.check(id);
      } catch (_) {}
    }
    if (mounted) _reload();
  }

  Future<void> _act(String? confirm, Future<Object?> Function() action) async {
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
    Object? failure;
    try {
      await action();
    } catch (e) {
      failure = e;
    }
    if (!mounted) return;
    if (failure != null) {
      // Never the server's text, only what the refusal stands for.
      final message = switch (failure) {
        PaymentIssue.unavailable => l.actionFailed,
        PaymentIssue.sandboxOff => l.paySandboxOff,
        _ => l.payError,
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
    // A refusal may mean the transaction changed meanwhile: reload either way.
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final PaymentRepository repo;
    try {
      repo = ref.watch(paymentRepositoryProvider);
    } catch (e) {
      if (causedBy<FeatureUnavailable>(e)) return const NotConnectedView();
      if (!causedBy<PaymentIssue>(e)) rethrow;
      return Center(child: Text(l.payError));
    }
    final billsValue = ref.watch(paymentSummaryProvider);
    final historyValue = ref.watch(paymentHistoryProvider);
    for (final value in [billsValue, historyValue]) {
      if (value.hasError && !value.hasValue) {
        if (causedBy<PaymentIssue>(value.error!)) {
          return Center(child: Text(l.payError));
        }
        return ErrorStateView(error: value.error!, onRetry: _reload);
      }
    }
    final bills = billsValue.value;
    final history = historyValue.value;
    if (bills == null || history == null) return const LoadingView();
    final demo = repo is MockPaymentRepository;
    final live = repo.transactions;
    _watch(live, history);
    // The demo gateway always takes simulated outcomes. The server takes
    // them only while it says its sandbox is on.
    final sandbox =
        live &&
        history.any((p) => p.status == PaymentStatus.pending) &&
        (demo || (ref.watch(paymentSandboxProvider).value ?? false));
    String semester(String code) => code.replaceFirst('sm-', 'Semester ');
    String billOf(String id) =>
        bills
            .where((b) => b.id == id)
            .map((b) => semester(b.semesterId))
            .firstOrNull ??
        id;
    final date = DateFormat.yMMMd(l.localeName);
    final timestamp = DateFormat.yMMMd(l.localeName).add_Hm();
    final now = ref.read(paymentClockProvider)();
    String method(Method m) => m == Method.va ? l.payVa : l.payQris;
    return CampusPage(
      title: l.finance,
      subtitle: !live
          ? l.payServer
          : demo
          ? l.payDemo
          : l.payOnline,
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
                      Text('${l.payBill} · ${semester(bill.semesterId)}'),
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
                      if (live &&
                          bill.status != 'paid' &&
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
                      p.reference ?? p.id,
                      key: const PageStorageKey('payment-reference-scroll'),
                    ),
                    Text('${method(p.method)} · ${billOf(p.billId)}'),
                    if (p.finished != null) Text(timestamp.format(p.finished!)),
                    if (live && p.status == PaymentStatus.pending) ...[
                      Text(switch ((demo, p.method)) {
                        (true, Method.va) => l.payVaHelp,
                        (true, Method.qris) => l.payQrHelp,
                        (false, Method.va) => l.payVaServer,
                        (false, Method.qris) => l.payQrServer,
                      }),
                      // The deadline comes from the gateway's expires_at.
                      Text(
                        '${l.attSession} · ${p.expires.difference(now).inSeconds.clamp(0, 900) ~/ 60}:${(p.expires.difference(now).inSeconds.clamp(0, 900) % 60).toString().padLeft(2, '0')}',
                      ),
                      if (sandbox && !demo) Text(l.paySandboxNote),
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
                          if (sandbox) ...[
                            FilledButton(
                              onPressed: () => _act(
                                null,
                                () => repo.settle(p.id, PaymentStatus.success),
                              ),
                              child: Text(
                                demo ? l.paySuccessDemo : l.paySandboxSuccess,
                              ),
                            ),
                            TextButton(
                              onPressed: () => _act(
                                null,
                                () => repo.settle(p.id, PaymentStatus.failed),
                              ),
                              child: Text(
                                demo ? l.payFailDemo : l.paySandboxFail,
                              ),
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
