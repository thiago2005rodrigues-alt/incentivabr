import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import '../../domain/cpf.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/mascot.dart';
import '../shell.dart';
import 'welcome_screen.dart';

/// Força da senha: 0 fraca, 1 ok, 2 forte. A regra mínima (8+ caracteres,
/// letras e números) é a mesma do servidor.
abstract final class PasswordRules {
  static String? problem(String s) {
    if (s.length < 8) return 'Use pelo menos 8 caracteres';
    if (s.length > 72) return 'Use no máximo 72 caracteres';
    if (!RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(s) || !RegExp(r'\d').hasMatch(s)) return 'Misture letras e números';
    return null;
  }

  static int strength(String s) {
    if (problem(s) != null) return 0;
    final extra = (RegExp(r'[A-Z]').hasMatch(s) ? 1 : 0) + (RegExp(r'[^A-Za-z0-9]').hasMatch(s) ? 1 : 0) + (s.length >= 12 ? 1 : 0);
    return extra >= 2 ? 2 : 1;
  }
}

final _cpfFormatter = TextInputFormatter.withFunction((old, value) {
  final f = Cpf.format(value.text);
  return TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
});

/// Abre a folha de cadastro. Devolve true se a conta foi criada e a pessoa entrou.
Future<bool> showSignUpSheet(BuildContext context) async =>
    await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (_) => const _SignUpSheet()) ?? false;

/// Abre a folha de entrada (CPF ou e-mail + senha).
Future<bool> showSignInSheet(BuildContext context) async =>
    await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (_) => const _SignInSheet()) ?? false;

/// Depois de entrar: vai para o app, sem voltar à tela de entrada.
void goToApp(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const AppShell()), (_) => false);
}

/// Sai da conta (com confirmação) e volta para a tela de entrada.
Future<void> confirmSignOut(BuildContext context) async {
  final state = AppScope.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(state.signedIn ? 'Sair da conta?' : 'Voltar para a entrada?', style: ts(20, weight: FontWeight.w800, display: true)),
      content: Text(
        state.signedIn
            ? 'Você precisará do CPF ou e-mail e da senha para entrar de novo.'
            : 'O que você fez no modo visitante não fica salvo.',
        style: ts(15, color: C.ink2, height: 1.4),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Ficar')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sair')),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final nav = Navigator.of(context, rootNavigator: true);
  await state.signOut();
  nav.pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()), (_) => false);
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.subtitle, required this.mood, required this.children});

  final String title;
  final String subtitle;
  final MascotMood mood;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AutofillGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Mascot(mood: mood, size: 56, alive: false),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: ts(23, weight: FontWeight.w800, display: true)),
                              Text(subtitle, style: ts(14, color: C.ink2)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.l),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Space.m),
      padding: const EdgeInsets.all(Space.m),
      decoration: BoxDecoration(color: C.erro.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(PhosphorIconsRegular.warningCircle, color: C.erro, size: 20),
          const SizedBox(width: Space.s),
          Expanded(child: Text(text, style: ts(14, color: C.ink, weight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({required this.controller, required this.label, this.newPassword = false, this.errorText, this.onSubmitted, this.onChanged});

  final TextEditingController controller;
  final String label;
  final bool newPassword;
  final String? errorText;
  final VoidCallback? onSubmitted;
  final VoidCallback? onChanged;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: !_show,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [widget.newPassword ? AutofillHints.newPassword : AutofillHints.password],
      onChanged: (_) => widget.onChanged?.call(),
      onSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        suffixIcon: IconButton(
          tooltip: _show ? 'Esconder senha' : 'Mostrar senha',
          onPressed: () => setState(() => _show = !_show),
          icon: Icon(_show ? PhosphorIconsRegular.eyeSlash : PhosphorIconsRegular.eye),
        ),
      ),
    );
  }
}

class _SignUpSheet extends StatefulWidget {
  const _SignUpSheet();

  @override
  State<_SignUpSheet> createState() => _SignUpSheetState();
}

class _SignUpSheetState extends State<_SignUpSheet> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _cpf = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _accepted = false;
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _cpf, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _nameErr => _name.text.trim().split(RegExp(r'\s+')).length < 2 ? 'Nome e sobrenome' : null;
  String? get _emailErr => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim()) ? null : 'E-mail inválido';
  String? get _cpfErr => Cpf.isValid(_cpf.text) ? null : 'CPF inválido';
  String? get _passErr => PasswordRules.problem(_pass.text);
  String? get _pass2Err => _pass2.text == _pass.text ? null : 'As senhas não são iguais';

  Future<void> _submit() async {
    setState(() {
      _tried = true;
      _error = null;
    });
    if ([_nameErr, _emailErr, _cpfErr, _passErr, _pass2Err].any((e) => e != null)) return;
    if (!_accepted) {
      setState(() => _error = 'Para abrir a conta, aceite os termos e a política de privacidade.');
      return;
    }
    final state = AppScope.of(context);
    setState(() => _busy = true);
    final r = await state.backend.signUp(name: _name.text.trim(), email: _email.text.trim(), cpf: _cpf.text, password: _pass.text);
    if (!mounted) return;
    if (!r.ok) {
      setState(() {
        _busy = false;
        _error = r.error;
      });
      return;
    }
    TextInput.finishAutofillContext();
    await state.onSignedIn(r.account!);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final cpfTyped = Cpf.digits(_cpf.text).length == 11;
    final strength = PasswordRules.strength(_pass.text);
    return _SheetFrame(
      title: 'Abrir minha conta',
      subtitle: 'Leva menos de um minuto. É grátis.',
      mood: MascotMood.cheer,
      children: [
        if (_error != null) _ErrorBox(_error!),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: 'Nome completo', errorText: _tried ? _nameErr : null),
        ),
        const SizedBox(height: Space.m),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.email, AutofillHints.username],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: 'E-mail', errorText: _tried ? _emailErr : null),
        ),
        const SizedBox(height: Space.m),
        TextField(
          controller: _cpf,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11), _cpfFormatter],
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'CPF',
            hintText: '000.000.000-00',
            helperText: 'Guardamos só um código protegido do CPF, nunca o número.',
            helperMaxLines: 2,
            errorText: (_tried || cpfTyped) ? _cpfErr : null,
            suffixIcon: cpfTyped && _cpfErr == null ? Icon(PhosphorIconsRegular.checkCircle, color: C.mata) : null,
          ),
        ),
        const SizedBox(height: Space.m),
        _PasswordField(
          controller: _pass,
          label: 'Crie uma senha',
          newPassword: true,
          errorText: _tried ? _passErr : null,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: Space.s),
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: _pass.text.isEmpty
                        ? C.line
                        : (i <= strength ? [C.erro, C.ipe, C.mata][strength] : C.line),
                  ),
                ),
              ),
            const SizedBox(width: Space.s),
            Flexible(
              flex: 2,
              child: Text(
                _pass.text.isEmpty ? '8+ caracteres, letras e números' : ['Fraca', 'Boa', 'Forte'][strength],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(12, color: C.ink3, weight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        _PasswordField(
          controller: _pass2,
          label: 'Repita a senha',
          newPassword: true,
          errorText: _tried ? _pass2Err : null,
          onChanged: () => setState(() {}),
          onSubmitted: _submit,
        ),
        const SizedBox(height: Space.s),
        CheckboxListTile(
          value: _accepted,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: (v) => setState(() => _accepted = v ?? false),
          title: Text('Li e aceito os termos de uso e a política de privacidade.', style: ts(14)),
        ),
        const SizedBox(height: Space.s),
        FilledButton(
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
              : const Text('Abrir minha conta'),
        ),
        const SizedBox(height: Space.s),
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Agora não'),
        ),
      ],
    );
  }
}

class _SignInSheet extends StatefulWidget {
  const _SignInSheet();

  @override
  State<_SignInSheet> createState() => _SignInSheetState();
}

class _SignInSheetState extends State<_SignInSheet> {
  final _login = TextEditingController();
  final _pass = TextEditingController();
  bool _tried = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _login.dispose();
    _pass.dispose();
    super.dispose();
  }

  bool get _isEmail => _login.text.contains('@');
  String? get _loginErr {
    final t = _login.text.trim();
    if (t.isEmpty) return 'Informe CPF ou e-mail';
    if (_isEmail) return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(t) ? null : 'E-mail inválido';
    return Cpf.isValid(t) ? null : 'CPF inválido';
  }

  Future<void> _submit() async {
    setState(() {
      _tried = true;
      _error = null;
    });
    if (_loginErr != null || _pass.text.isEmpty) return;
    final state = AppScope.of(context);
    setState(() => _busy = true);
    final r = await state.backend.signIn(login: _login.text, password: _pass.text);
    if (!mounted) return;
    if (!r.ok) {
      setState(() {
        _busy = false;
        _error = r.error;
      });
      return;
    }
    TextInput.finishAutofillContext();
    await state.onSignedIn(r.account!);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Que bom te ver de novo',
      subtitle: 'Entre com CPF ou e-mail e a sua senha.',
      mood: MascotMood.happy,
      children: [
        if (_error != null) _ErrorBox(_error!),
        TextField(
          controller: _login,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          onChanged: (v) {
            // Só números: formata como CPF enquanto digita.
            if (RegExp(r'^[\d.\-]+$').hasMatch(v)) {
              final f = Cpf.format(v);
              if (f != v) _login.value = TextEditingValue(text: f, selection: TextSelection.collapsed(offset: f.length));
            }
            setState(() {});
          },
          decoration: InputDecoration(
            labelText: 'CPF ou e-mail',
            prefixIcon: Icon(_isEmail ? PhosphorIconsRegular.envelopeSimple : PhosphorIconsRegular.identificationCard),
            errorText: _tried ? _loginErr : null,
          ),
        ),
        const SizedBox(height: Space.m),
        _PasswordField(
          controller: _pass,
          label: 'Senha',
          errorText: _tried && _pass.text.isEmpty ? 'Digite sua senha' : null,
          onSubmitted: _submit,
        ),
        const SizedBox(height: Space.l),
        FilledButton(
          onPressed: _busy ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
              : const Text('Entrar'),
        ),
        const SizedBox(height: Space.s),
        Row(
          children: [
            Icon(PhosphorIconsRegular.lockSimple, size: 15, color: C.ink3),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Depois de 5 tentativas erradas, a entrada trava por 15 minutos.', style: ts(12.5, color: C.ink3)),
            ),
          ],
        ),
      ],
    );
  }
}
