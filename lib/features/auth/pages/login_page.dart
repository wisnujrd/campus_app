import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ui.dart';
import '../../../shared/mock/mock_database.dart';
import '../../../shared/models/user_role.dart';
import '../../../shared/providers/app_providers.dart';
import '../repositories/auth_repository.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true, _busy = false;
  AuthFailureReason? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .signIn(_email.text, _password.text);
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _failure = failure.reason);
    } on Exception {
      if (mounted) setState(() => _failure = AuthFailureReason.unexpected);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mode = ref.watch(authModeProvider);
    final demo = mode == AuthMode.demo;
    final canSignIn = mode != AuthMode.unavailable;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
    );
    String name(UserRole r) => switch (r) {
      UserRole.student => l.student,
      UserRole.lecturer => l.lecturer,
      UserRole.admin => l.admin,
    };
    final phone = MediaQuery.sizeOf(context).width < AppBreakpoints.tablet;
    final switchLanguage = TextButton.icon(
      style: TextButton.styleFrom(backgroundColor: theme.colorScheme.surface),
      icon: const Icon(Icons.language, size: 17),
      label: const Text('ID / EN'),
      onPressed: () => ref
          .read(localeProvider.notifier)
          .set(ref.read(localeProvider).languageCode == 'id' ? 'en' : 'id'),
    );
    Widget panel(Widget form) => phone ? form : AppCard(child: form);
    return Scaffold(
      backgroundColor: phone ? theme.colorScheme.surface : null,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _LoginBackdrop(theme.colorScheme.primary),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 76, 20, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 424),
                  child: panel(
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.blue,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.card,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.shield_outlined,
                                  color: Colors.white,
                                  size: 36,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              l.appName,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Text(l.tagline, textAlign: TextAlign.center),
                            const SizedBox(height: AppSpacing.xl),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: l.email,
                                prefixIcon: const Icon(
                                  Icons.mail_outline_rounded,
                                ),
                                border: border,
                              ),
                              validator: (v) =>
                                  RegExp(
                                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                  ).hasMatch(v?.trim() ?? '')
                                  ? null
                                  : l.emailInvalid,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _password,
                              obscureText: _hidden,
                              onFieldSubmitted: canSignIn
                                  ? (_) => _submit()
                                  : null,
                              decoration: InputDecoration(
                                labelText: l.password,
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _hidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () =>
                                      setState(() => _hidden = !_hidden),
                                ),
                                border: border,
                              ),
                              validator: (v) =>
                                  (v ?? '').isEmpty ? l.passwordRequired : null,
                            ),
                            if (_failure case final failure?)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.sm,
                                ),
                                child: Text(
                                  switch (failure) {
                                    AuthFailureReason.invalidCredentials =>
                                      l.loginFailed,
                                    AuthFailureReason.accountUnavailable =>
                                      l.loginAccountUnavailable,
                                    AuthFailureReason.academicIdentityMissing =>
                                      l.loginAcademicIdentityMissing,
                                    AuthFailureReason.invalidRole =>
                                      l.loginInvalidRole,
                                    AuthFailureReason.rateLimited =>
                                      l.loginRateLimited,
                                    AuthFailureReason.network =>
                                      l.loginNetworkError,
                                    AuthFailureReason.unexpected =>
                                      l.loginUnexpectedError,
                                  },
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                            const SizedBox(height: AppSpacing.md),
                            FilledButton(
                              onPressed: canSignIn && !_busy ? _submit : null,
                              child: Text(l.login),
                            ),
                            if (mode != AuthMode.supabase) ...[
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                demo
                                    ? l.demoAccounts
                                    : l.authLocalConfigRequired,
                                textAlign: TextAlign.center,
                              ),
                            ],
                            if (demo)
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: AppSpacing.sm,
                                children: [
                                  for (final entry
                                      in MockDatabase.accounts.entries)
                                    ActionChip(
                                      label: Text(name(entry.key)),
                                      onPressed: () {
                                        _email.text = entry.value;
                                        _password.text =
                                            MockDatabase.demoPassword;
                                      },
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 16,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: switchLanguage,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginBackdrop extends CustomPainter {
  const _LoginBackdrop(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = (size.height * .18).clamp(90.0, 180.0);
    final path = Path()
      ..lineTo(0, h)
      ..cubicTo(w * .34, h * .48, w * .54, h * 1.4, w, h * .84)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: .06));
    canvas.clipPath(path);
    final paint = Paint()..color = color.withValues(alpha: .04);
    canvas.drawCircle(Offset(w * .12, h * .58), h * .18, paint);
    canvas.drawCircle(Offset(w * .87, h * .19), h * .46, paint);
  }

  @override
  bool shouldRepaint(_LoginBackdrop oldDelegate) => oldDelegate.color != color;
}
