import 'package:flutter/material.dart';
import '../theme/phosphor.dart';

/// Ícone em dois tons (traço + preenchimento suave), da família Phosphor.
/// Usado nos destaques: ações rápidas, banners, menu.
class DuoIcon extends StatelessWidget {
  const DuoIcon(this.icon, {super.key, required this.color, this.size = 24, this.fillOpacity = 0.22, this.label});

  final IconData icon;
  final Color color;
  final double size;
  final double fillOpacity;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final fill = phosphorDuotoneFill[icon.codePoint];
    final stroke = Icon(icon, size: size, color: color, semanticLabel: label);
    if (fill == null) return stroke;
    return Stack(
      alignment: Alignment.center,
      children: [
        // Cor com transparência em vez de Opacity: não cria camada extra (mais leve no navegador).
        Icon(fill, size: size, color: color.withValues(alpha: color.a * fillOpacity)),
        stroke,
      ],
    );
  }
}

/// Bolha redonda com ícone em dois tons: o padrão das ações do app.
class IconBubble extends StatelessWidget {
  const IconBubble(
    this.icon, {
    super.key,
    required this.color,
    required this.background,
    this.size = 52,
    this.iconSize = 26,
    this.border,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;
  final double iconSize;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: border == null ? null : Border.all(color: border!, width: 1),
      ),
      alignment: Alignment.center,
      child: DuoIcon(icon, color: color, size: iconSize),
    );
  }
}
