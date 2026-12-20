import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Cartão em forma de janela do macOS: barra de título com os três botões
/// (fechar, minimizar, ampliar) e o conteúdo embaixo. Usado na entrada para
/// mostrar os benefícios como "apps abertos".
class MacWindow extends StatelessWidget {
  const MacWindow({super.key, required this.title, required this.child, this.width, this.accent, this.expand = false});

  final String title;
  final Widget child;
  final double? width;

  /// Cor do ícone na barra de título.
  final Color? accent;

  /// Ocupa toda a altura disponível (o conteúdo pode usar Spacer).
  final bool expand;

  static const _close = Color(0xFFFF5F57);
  static const _min = Color(0xFFFEBC2E);
  static const _max = Color(0xFF28C840);

  @override
  Widget build(BuildContext context) {
    final dark = C.palette.dark;
    final bar = dark ? const Color(0xFF2A2F2D) : const Color(0xFFECEDEB);
    final body = dark ? const Color(0xFF1E2321) : Colors.white;
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: body,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dark ? const Color(0xFF3A403D) : const Color(0xFFD9DCD9), width: 0.8),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.45 : 0.14), blurRadius: 28, offset: const Offset(0, 14)),
          BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.3 : 0.06), blurRadius: 4, offset: const Offset(0, 1)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: bar,
              border: Border(bottom: BorderSide(color: dark ? const Color(0xFF3A403D) : const Color(0xFFD9DCD9), width: 0.8)),
            ),
            child: Row(
              children: [
                for (final c in const [_close, _min, _max]) ...[
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black.withValues(alpha: 0.12), width: 0.5),
                    ),
                  ),
                  const SizedBox(width: 7),
                ],
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(12.5, weight: FontWeight.w600, color: dark ? Colors.white70 : const Color(0xFF4A4F4C)),
                  ),
                ),
                const SizedBox(width: 54),
              ],
            ),
          ),
          if (expand)
            Expanded(child: Padding(padding: const EdgeInsets.all(16), child: child))
          else
            Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }
}
