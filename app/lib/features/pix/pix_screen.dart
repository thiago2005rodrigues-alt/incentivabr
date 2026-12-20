import 'dart:math';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'spend_reason.dart';

class PixScreen extends StatelessWidget {
  const PixScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: Text('Pix', style: ts(24, weight: FontWeight.w800, display: true))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Saldo disponível: ${state.money(state.balanceCents)}', style: ts(15, color: C.ink2)),
                const SizedBox(height: Space.l),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: Space.m,
                  crossAxisSpacing: Space.m,
                  childAspectRatio: 1.6,
                  children: [
                    _PixAction(icon: PhosphorIconsRegular.arrowUpRight, label: 'Enviar', onTap: () => push(const PixSendScreen())),
                    _PixAction(icon: PhosphorIconsRegular.qrCode, label: 'Receber', onTap: () => push(const PixReceiveScreen())),
                    _PixAction(icon: PhosphorIconsRegular.scan, label: 'Ler QR code', onTap: () => _soon(context)),
                    _PixAction(icon: PhosphorIconsRegular.key, label: 'Minhas chaves', onTap: () => _soon(context)),
                  ],
                ),
                const SectionHeader('Contatos frequentes'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Column(
                    children: [
                      for (final c in AppState.contacts)
                        ListTile(
                          onTap: () => push(PixSendScreen(contact: c)),
                          leading: CircleAvatar(
                            backgroundColor: C.mataSoft,
                            child: Text(c.initials, style: ts(14, weight: FontWeight.w700, color: C.mata)),
                          ),
                          title: Text(c.name, style: ts(15, weight: FontWeight.w600)),
                          subtitle: Text('${c.key} · ${c.bank}', style: ts(13, color: C.ink3)),
                          trailing: Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _soon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Disponível na fase 2, com a câmera e o parceiro Pix.')),
    );
  }
}

class _PixAction extends StatelessWidget {
  const _PixAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: C.mata, size: 28),
          Text(label, style: ts(16, weight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class PixSendScreen extends StatefulWidget {
  const PixSendScreen({super.key, this.contact});

  final PixContact? contact;

  @override
  State<PixSendScreen> createState() => _PixSendScreenState();
}

class _PixSendScreenState extends State<PixSendScreen> {
  late PixContact? _to = widget.contact;
  String _digits = '';

  /// Evita envio duplicado com toque duplo.
  bool _busy = false;

  int get _cents => _digits.isEmpty ? 0 : int.parse(_digits);

  void _tap(String k) {
    setState(() {
      if (k == '⌫') {
        if (_digits.isNotEmpty) _digits = _digits.substring(0, _digits.length - 1);
      } else if (_digits.length < 8) {
        _digits = (_digits + k).replaceFirst(RegExp(r'^0+'), '');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final error = _cents == 0 ? null : state.pixError(_cents);
    final over = error != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Enviar Pix')),
      body: SafeArea(
        child: Constrained(
          maxWidth: 480,
          child: Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_to == null)
                  DropdownButtonFormField<PixContact>(
                    decoration: const InputDecoration(labelText: 'Para quem'),
                    items: [
                      for (final c in AppState.contacts)
                        DropdownMenuItem(value: c, child: Text(c.name)),
                    ],
                    onChanged: (c) => setState(() => _to = c),
                  )
                else
                  AppCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: C.mataSoft,
                          child: Text(_to!.initials, style: ts(14, weight: FontWeight.w700, color: C.mata)),
                        ),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_to!.name, style: ts(16, weight: FontWeight.w700)),
                              Text('${_to!.key} · ${_to!.bank}', style: ts(13, color: C.ink3)),
                            ],
                          ),
                        ),
                        TextButton(onPressed: () => setState(() => _to = null), child: const Text('Trocar')),
                      ],
                    ),
                  ),
                const Spacer(),
                Center(
                  child: Text(
                    formatBRL(_cents),
                    style: ts(44, weight: FontWeight.w800, display: true, tabular: true, color: over ? C.erro : C.ink),
                  ),
                ),
                Center(
                  child: Text(
                    error ?? 'Saldo: ${state.money(state.balanceCents)}',
                    style: ts(14, color: over ? C.erro : C.ink3),
                  ),
                ),
                const Spacer(),
                _Keypad(onTap: _tap),
                const SizedBox(height: Space.m),
                FilledButton(
                  onPressed: _to == null || _cents == 0 || over || _busy ? null : () => _confirm(state),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  child: const Text('Revisar e enviar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirm(AppState state) async {
    final to = _to!;
    final cents = _cents;
    final reason = await showReasonSheet(context, cents: cents, to: to.name);
    if (reason == null || !mounted) return;
    if (reason.needsSecondChance) {
      final result = await Navigator.of(context).push<SecondChanceResult>(
        MaterialPageRoute(builder: (_) => SecondChanceScreen(reason: reason, cents: cents, to: to.name)),
      );
      if (!mounted) return;
      if (result == null) return;
      if (result != SecondChanceResult.send) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(SnackBar(
          content: Text(result == SecondChanceResult.saved
              ? 'Boa! ${formatBRL(cents)} foram para o cofrinho. Seu eu do futuro agradece.'
              : 'Você segurou ${formatBRL(cents)}. Isso é força de vontade!'),
        ));
        return;
      }
    }
    if (!mounted) return;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Enviar ${formatBRL(_cents)} para ${to.name}?', style: ts(22, weight: FontWeight.w800, display: true)),
            const SizedBox(height: Space.s),
            Text('Chave ${to.key} · ${to.bank}', style: ts(15, color: C.ink2)),
            const SizedBox(height: Space.s),
            Row(
              children: [
                Icon(reason.icon, size: 18, color: C.ink3),
                const SizedBox(width: 6),
                Text('Motivo: ${reason.label}', style: ts(14, color: C.ink3)),
              ],
            ),
            const SizedBox(height: Space.xl),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              icon: const Icon(PhosphorIconsRegular.fingerprint),
              label: const Text('Confirmar com biometria'),
            ),
            const SizedBox(height: Space.s),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted || _busy) return;
    setState(() => _busy = true);
    final sent = state.sendPix(to, cents, reason: reason);
    final messenger = ScaffoldMessenger.of(context);
    if (!sent) {
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(state.pixError(cents) ?? 'Não foi possível enviar agora.')));
      return;
    }
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text('Pix de ${formatBRL(cents)} enviado para ${to.name}.')));
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onTap});

  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.4,
      children: [
        for (final k in keys)
          k.isEmpty
              ? const SizedBox.shrink()
              : Semantics(
                  label: k == '⌫' ? 'Apagar' : k,
                  button: true,
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onTap(k),
                    child: Center(
                      child: k == '⌫'
                          ? Icon(PhosphorIconsRegular.backspace, color: C.ink2)
                          : Text(k, style: ts(24, weight: FontWeight.w600, display: true)),
                    ),
                  ),
                ),
      ],
    );
  }
}

class PixReceiveScreen extends StatelessWidget {
  const PixReceiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Receber Pix')),
      body: ListView(
        padding: const EdgeInsets.all(Space.xl),
        children: [
          Constrained(
            maxWidth: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(
                    children: [
                      Semantics(
                        label: 'QR code de exemplo para receber Pix',
                        image: true,
                        child: const AspectRatio(aspectRatio: 1, child: CustomPaint(painter: _FakeQrPainter())),
                      ),
                      const SizedBox(height: Space.l),
                      Text(state.userFullName, style: ts(17, weight: FontWeight.w700)),
                      Text('CPF ${state.userCpfMasked}', style: ts(14, color: C.ink3)),
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Código Pix copiado (exemplo).')),
                  ),
                  icon: const Icon(PhosphorIconsRegular.copy),
                  label: const Text('Copiar código Pix'),
                ),
                const SizedBox(height: Space.m),
                Text(
                  'Mockup: este QR é ilustrativo. Na fase 2 o código vem do parceiro (Asaas) com valor e identificador.',
                  style: ts(13, color: C.ink3, height: 1.4),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Desenha um padrão com cara de QR code (não é um QR válido).
class _FakeQrPainter extends CustomPainter {
  const _FakeQrPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const n = 29;
    final cell = size.width / n;
    final dark = Paint()..color = C.ink;
    final rnd = Random(42);
    bool inFinder(int x, int y) {
      bool box(int ox, int oy) => x >= ox && x < ox + 7 && y >= oy && y < oy + 7;
      return box(0, 0) || box(n - 7, 0) || box(0, n - 7);
    }

    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (inFinder(x, y)) continue;
        if (rnd.nextDouble() < 0.47) {
          canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), dark);
        }
      }
    }
    void finder(int ox, int oy) {
      final o = Offset(ox * cell, oy * cell);
      canvas.drawRect(o & Size(cell * 7, cell * 7), dark);
      canvas.drawRect((o + Offset(cell, cell)) & Size(cell * 5, cell * 5), Paint()..color = C.surface);
      canvas.drawRect((o + Offset(cell * 2, cell * 2)) & Size(cell * 3, cell * 3), dark);
    }

    finder(0, 0);
    finder(n - 7, 0);
    finder(0, n - 7);

    // Selo no centro.
    final c = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(c, cell * 3.2, Paint()..color = C.surface);
    canvas.drawCircle(c, cell * 2.5, Paint()..color = C.mata);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
