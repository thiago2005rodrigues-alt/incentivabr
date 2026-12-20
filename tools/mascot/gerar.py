"""Gera o mascote Juba (leão) e o símbolo da marca a partir de tools/mascot/juba.py.

  python3 tools/mascot/gerar.py      (precisa de: pip install cairocffi pillow)

Saídas:
  app/lib/widgets/mascot_data.dart        formas do mascote e do símbolo (não edite à mão)
  marca/juba-<humor>.svg e .png (1024 px), marca/simbolo.svg e .png
  app/web/favicon.png, app/web/icons/*     favicon e ícones do app (PWA)
"""
import pathlib
import sys

import cairocffi as cairo

here = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(here))
import juba  # noqa: E402

root = here.parent.parent


def col(h):
    return f'Color(0xFF{h[1:].upper()})'


def num(v):
    return f'{v:.4f}'.rstrip('0').rstrip('.') if v % 1 else f'{int(v)}.0'


OPS = {'M': 0, 'L': 1, 'C': 2, 'Q': 3, 'Z': 4}


def dart_list(name, shapes):
    out = [f'const {name} = <_Sh>[']
    for sh in shapes:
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
        if stroke and sw != juba.SW: named.append(f'sw: {num(sw)}')
        if a != 1.0: named.append(f'alpha: {num(a)}')
        out.append(f'  _Sh.{kind}({", ".join(args + named)}),')
    out.append('];\n')
    return out


lines = ['// GERADO por tools/mascot/gerar.py. Não edite à mão.', '', "part of 'mascot.dart';", '']
for mood, fn in juba.MOODS.items():
    lines += dart_list(f'_{mood}', fn())
lines += dart_list('_symbol', juba.symbol())
(root / 'app/lib/widgets/mascot_data.dart').write_text('\n'.join(lines))


def png(shapes, size, path):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    juba.render_cairo(cairo.Context(s), shapes, size)
    s.write_to_png(str(path))


def svg(shapes, path):
    s = cairo.SVGSurface(str(path), 512, 512)
    juba.render_cairo(cairo.Context(s), shapes, 512)
    s.finish()


marca = root / 'marca'
for old in marca.glob('jagua-*'):
    old.unlink()
for mood, fn in juba.MOODS.items():
    svg(fn(), marca / f'juba-{mood}.svg')
    png(fn(), 1024, marca / f'juba-{mood}.png')
svg(juba.symbol(), marca / 'simbolo.svg')
png(juba.symbol(), 1024, marca / 'simbolo.png')

web = root / 'app/web'
(web / 'icons').mkdir(parents=True, exist_ok=True)
png(juba.symbol(), 64, web / 'favicon.png')
png(juba.symbol(), 192, web / 'icons/Icon-192.png')
png(juba.symbol(), 512, web / 'icons/Icon-512.png')
png(juba.symbol(), 180, web / 'icons/apple-touch-icon.png')
# Maskable: o símbolo com folga, sobre fundo verde que preenche o quadrado.
for size in (192, 512):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    ctx = cairo.Context(s)
    ctx.set_source_rgb(0x0F / 255, 0x5A / 255, 0x43 / 255)
    ctx.paint()
    ctx.translate(size * .1, size * .1)
    juba.render_cairo(ctx, juba.symbol(), size * .8)
    s.write_to_png(str(web / f'icons/Icon-maskable-{size}.png'))
print('ok')
