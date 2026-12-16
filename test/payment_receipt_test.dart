import 'package:campus_app/features/finance/models/payment.dart';
import 'package:campus_app/features/finance/pages/payment_page.dart';
import 'package:campus_app/features/finance/providers/payment_providers.dart';
import 'package:campus_app/features/finance/repositories/payment_repository.dart';
import 'package:campus_app/features/finance/services/payment_gateway.dart';
import 'package:campus_app/l10n/app_localizations.dart';
import 'package:campus_app/shared/mock/mock_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final outcome in PaymentStatus.values.where(
    (s) => s != PaymentStatus.pending,
  )) {
    testWidgets('checkout and reopen ${outcome.name} transaction', (
      tester,
    ) async {
      final db = MockDatabase();
      var now = DateTime.utc(2026, 12, 15);
      final repo = MockPaymentRepository(
        db,
        'pr-student',
        MockPaymentGateway(),
        () => now,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            paymentRepositoryProvider.overrideWithValue(repo),
            paymentClockProvider.overrideWithValue(() => now),
          ],
          child: const MaterialApp(
            locale: Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: PaymentPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(tester.element(find.byType(PaymentPage)));
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.widgetWithText(FilledButton, l.pay));
      await tap(
        find.widgetWithText(
          FilledButton,
          MaterialLocalizations.of(
            tester.element(find.byType(AlertDialog)),
          ).okButtonLabel,
        ),
      );
      final payment = (await repo.history()).single;
      expect(payment.status, PaymentStatus.pending);
      expect(find.text(payment.id), findsOneWidget);
      switch (outcome) {
        case PaymentStatus.success:
          await tap(find.text(l.paySuccessDemo));
        case PaymentStatus.failed:
          await tap(find.text(l.payFailDemo));
        case PaymentStatus.expired:
          now = payment.expires;
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();
        case PaymentStatus.cancelled:
          await tap(find.text(l.payCancel));
          await tap(
            find.widgetWithText(
              FilledButton,
              MaterialLocalizations.of(
                tester.element(find.byType(AlertDialog)),
              ).okButtonLabel,
            ),
          );
        case PaymentStatus.pending:
          fail('Expected a terminal outcome');
      }
      final tile = find
          .descendant(
            of: find.byType(ExpansionTile),
            matching: find.byType(ListTile),
          )
          .first;
      if (find.text(payment.id).evaluate().isNotEmpty) await tap(tile);
      await tap(tile);
      expect(tester.takeException(), isNull);
      expect(find.text(payment.id), findsOneWidget);
      expect(find.byType(ErrorWidget), findsNothing);
      expect(
        find.text(l.payReceipt),
        outcome == PaymentStatus.success ? findsOneWidget : findsNothing,
      );
      expect((await repo.history()).single.status, outcome);
      expect(
        (await repo.bills()).single.status,
        outcome == PaymentStatus.success ? 'paid' : 'unpaid',
      );
    });
  }
}
