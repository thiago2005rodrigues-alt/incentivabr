"""Gera o mascote Jaguá para o app e para a marca a partir de tools/mascot/jagua.py.

  python3 tools/mascot/gerar.py      (precisa de: pip install cairocffi)

Saídas:
  app/lib/widgets/mascot_data.dart   formas do mascote (não edite à mão)
  marca/jagua-<humor>.svg e .png (1024 px)
"""
import pathlib
import sys

import cairocffi as cairo

here = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(here))
import jagua  # noqa: E402

root = here.parent.parent


def col(h):
    return f'Color(0xFF{h[1:].upper()})'


def num(v):
    return f'{v:.4f}'.rstrip('0').rstrip('.') if v % 1 else f'{int(v)}.0'


OPS = {'M': 0, 'L': 1, 'C': 2, 'Q': 3, 'Z': 4}
lines = ['// GERADO por tools/mascot/gerar.py. Não edite à mão.', '', "part of 'mascot.dart';", '']
for mood, fn in jagua.MOODS.items():
    lines.append(f'const _{mood} = <_Sh>[')
    for sh in fn():
        if sh[0] == 'e':
            _, cx, cy, rx, ry, fill, stroke, sw, a = sh
            args = [num(cx), num(cy), num(rx), num(ry)]
        else:
            _, cmds, fill, stroke, sw, a = sh
            flat = []
            for c in cmds:
                flat.append(str(OPS[c[0]]) + '.0')
                flat += [num(v) for v in c[1:]]
            args = ['[' + ', '.join(flat) + ']']
        kind = 'e' if sh[0] == 'e' else 'p'
        named = []
        if fill: named.append(f'fill: {col(fill)}')
        if stroke: named.append(f'stroke: {col(stroke)}')
        if stroke and sw != jagua.SW: named.append(f'sw: {num(sw)}')
        if a != 1.0: named.append(f'alpha: {num(a)}')
        lines.append(f'  _Sh.{kind}({", ".join(args + named)}),')
    lines.append('];\n')
(root / 'app/lib/widgets/mascot_data.dart').write_text('\n'.join(lines))

for mood, fn in jagua.MOODS.items():
    svg = cairo.SVGSurface(str(root / f'marca/jagua-{mood}.svg'), 512, 512)
    jagua.render_cairo(cairo.Context(svg), fn(), 512)
    svg.finish()
    png = cairo.ImageSurface(cairo.FORMAT_ARGB32, 1024, 1024)
    jagua.render_cairo(cairo.Context(png), fn(), 1024)
    png.write_to_png(str(root / f'marca/jagua-{mood}.png'))
print('ok')
