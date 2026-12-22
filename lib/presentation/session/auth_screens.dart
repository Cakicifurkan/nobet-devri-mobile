// P-7.2 – E-01 Giriş, E-02 Kayıt, E-03 Onay bekliyor
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/di.dart';
import '../../core/failures.dart';
import '../../core/theme.dart';
import '../../domain/repositories/account_repository.dart';
import '../../domain/validation/limits.dart' as limits;
import '../shared/actions.dart';
import '../shared/views.dart';
import 'session_cubit.dart';

abstract final class AuthRoutes {
  static const splash = '/acilis';
  static const signIn = '/giris';
  static const register = '/kayit';
  static const waiting = '/onay-bekliyor';
  static const forbidden = '/yetkisiz';
  static const all = {splash, signIn, register, waiting};
}

/// Üç ekranın ortak düzeni.
class _AuthFrame extends StatelessWidget {
  const _AuthFrame({required this.title, required this.children, this.intro});

  final String title;
  final String? intro;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Gap.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.swap_horiz,
                            size: 28, color: context.scheme.primary),
                        const SizedBox(width: Gap.s),
                        Flexible(
                          child: Text('NöbetDevri',
                              style: context.text.titleMedium?.copyWith(
                                  color: context.scheme.primary,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: Gap.xxl),
                    Semantics(
                      header: true,
                      child: Text(title, style: context.text.headlineSmall),
                    ),
                    if (intro != null) ...[
                      const SizedBox(height: Gap.s),
                      Text(intro!,
                          style: TextStyle(color: context.colors.muted)),
                    ],
                    const SizedBox(height: Gap.xl),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await getIt<AuthRepository>()
          .signIn(email: _email.text, password: _password.text);
    } catch (error) {
      if (mounted) setState(() => _error = Failure.messageOf(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final email = TextEditingController(text: _email.text);
    await showFormSheet(
      context,
      title: 'Şifreni sıfırla',
      intro: 'E-posta adresini yaz. Bu adresle bir hesap varsa sıfırlama '
          'bağlantısı göndereceğiz.',
      submitLabel: 'Bağlantı gönder',
      success: 'Adres kayıtlıysa bağlantı gönderildi. '
          'Gereksiz klasörünü de kontrol et.',
      fields: (_, setState) => AppTextField(
        controller: email,
        label: 'E-posta',
        validator: limits.Limits.email,
        keyboard: TextInputType.emailAddress,
      ),
      onSubmit: () => getIt<AuthRepository>().sendPasswordReset(email.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final notice = session is SignedOut ? session.notice : null;
    return _AuthFrame(
      title: 'Giriş yap',
      children: [
        if (notice != null) ErrorNote(notice),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _email,
                  label: 'E-posta',
                  validator: limits.Limits.email,
                  keyboard: TextInputType.emailAddress,
                  autofill: const [AutofillHints.email],
                ),
                AppTextField(
                  controller: _password,
                  label: 'Şifre',
                  obscure: true,
                  validator: (v) =>
                      (v ?? '').isEmpty ? 'Şifreni yaz.' : null,
                  autofill: const [AutofillHints.password],
                ),
                if (_error != null) ErrorNote(_error!),
                SubmitButton(
                    label: 'Giriş yap', busy: _busy, onPressed: _submit),
              ],
            ),
          ),
        ),
        const SizedBox(height: Gap.s),
        TextButton(
            onPressed: _reset, child: const Text('Şifremi unuttum')),
        TextButton(
          onPressed: () => context.go(AuthRoutes.register),
          child: const Text('Hesabın yok mu? Kayıt ol'),
        ),
      ],
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await getIt<AuthRepository>().register(
        displayName: _name.text,
        email: _email.text,
        password: _password.text,
      );
    } catch (error) {
      if (mounted) setState(() => _error = Failure.messageOf(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthFrame(
        title: 'Kayıt ol',
        intro: 'Hesabını bir yönetici onaylayınca kullanmaya başlarsın. '
            'Rolünü ve ekibini o seçer.',
        children: [
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _name,
                  label: 'Ad soyad',
                  range: limits.Limits.displayName,
                  autofill: const [AutofillHints.name],
                ),
                AppTextField(
                  controller: _email,
                  label: 'E-posta',
                  validator: limits.Limits.email,
                  keyboard: TextInputType.emailAddress,
                  autofill: const [AutofillHints.email],
                ),
                AppTextField(
                  controller: _password,
                  label: 'Şifre',
                  obscure: true,
                  helper: 'En az 8 karakter, bir harf ve bir rakam.',
                  validator: limits.Limits.password,
                  autofill: const [AutofillHints.newPassword],
                ),
                if (_error != null) ErrorNote(_error!),
                SubmitButton(
                    label: 'Kayıt ol', busy: _busy, onPressed: _submit),
              ],
            ),
          ),
          const SizedBox(height: Gap.s),
          TextButton(
            onPressed: () => context.go(AuthRoutes.signIn),
            child: const Text('Hesabın var mı? Giriş yap'),
          ),
        ],
      );
}

class WaitingScreen extends StatelessWidget {
  const WaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final name =
        session is WaitingApproval ? session.user.displayName : '';
    return _AuthFrame(
      title: 'Hesabın onay bekliyor',
      intro: '$name, kaydın yöneticiye ulaştı. Onaylandığında bu ekran '
          'kendiliğinden açılır, yeniden giriş yapman gerekmez.',
      children: [
        ActionButton(
          label: 'Çıkış yap',
          kind: ButtonKind.outlined,
          onPressed: context.read<SessionCubit>().signOut,
        ),
      ],
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
            child: CircularProgressIndicator(semanticsLabel: 'Açılıyor')),
      );
}

/// FR-13
class ForbiddenScreen extends StatelessWidget {
  const ForbiddenScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: MessageView(
          icon: Icons.lock_outline,
          title: 'Bu ekran için yetkin yok',
          body: 'Görmen gerektiğini düşünüyorsan yöneticine başvur.',
          actionLabel: 'Panele dön',
          onAction: () => context.go('/'),
        ),
      );
}
