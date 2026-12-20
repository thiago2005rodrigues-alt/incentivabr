"""Juba, o leão do Incentiva BR. Desenho definido como dados (espaço 0..1),
renderizado com cairo e convertido em código Dart para o app.

Paleta curta de propósito (4 cores + branco do brilho do olho):
  INK   verde quase preto (traço)      GOLD  dourado da juba (o sol da manhã)
  CREAM rosto e focinho                 GREEN verde Mata da marca (moletom)
A juba é um anel de pétalas redondas: lembra um sol nascendo e uma moeda.
"""
import math

INK = '#123A2D'
GOLD = '#F2A81D'
CREAM = '#FFE9C2'
GREEN = '#0F5A43'
WHITE = '#FFFFFF'
SW = 0.014

CX, CY = .5, .45  # centro da cabeça


def E(cx, cy, rx, ry, fill=None, stroke=None, sw=SW, alpha=1.0):
    return ('e', cx, cy, rx, ry, fill, stroke, sw, alpha)


def P(cmds, fill=None, stroke=None, sw=SW, alpha=1.0):
    return ('p', cmds, fill, stroke, sw, alpha)


def mane(cx=CX, cy=CY, ring=.305, petal=.095, n=12, stroke=INK, sw=SW):
    s = [E(cx, cy, ring + .02, ring + .02, fill=GOLD)]
    for i in range(n):
        a = -math.pi / 2 + i * 2 * math.pi / n
        s.append(E(cx + ring * math.cos(a), cy + ring * math.sin(a), petal, petal, fill=GOLD, stroke=stroke, sw=sw))
    s.append(E(cx, cy, ring + .005, ring + .005, fill=GOLD))  # cobre os traços internos das pétalas
    return s


def face_path():
    # rosto levemente mais largo embaixo (bochechas fortes)
    return [('M', .5, .24), ('C', .64, .24, .74, .33, .74, .46), ('C', .74, .6, .63, .68, .5, .68),
            ('C', .37, .68, .26, .6, .26, .46), ('C', .26, .33, .36, .24, .5, .24), ('Z',)]


def base(paw=False):
    s = []
    # Ombros: moletom verde da marca com gola creme
    s.append(P([('M', .08, 1.02), ('C', .09, .87, .22, .8, .36, .78), ('L', .64, .78),
                ('C', .78, .8, .91, .87, .92, 1.02), ('Z',)], fill=GREEN, stroke=INK))
    s.append(P([('M', .4, .785), ('Q', .5, .89, .6, .785), ('Z',)], fill=CREAM, stroke=INK))
    # Emblema: moedinha dourada
    s.append(E(.68, .9, .038, .038, fill=GOLD, stroke=INK, sw=.009))
    s.append(P([('M', .68, .878), ('L', .68, .922)], stroke=INK, sw=.008))
    # Juba
    s += mane()
    # Orelhas por cima da juba
    for x in (.33, .67):
        s.append(E(x, .245, .062, .058, fill=CREAM, stroke=INK))
        s.append(E(x, .25, .03, .028, fill=GOLD))
    # Rosto
    s.append(P(face_path(), fill=CREAM, stroke=INK))
    # Focinho (dois lóbulos)
    s.append(E(.455, .575, .062, .05, fill=WHITE, alpha=.55))
    s.append(E(.545, .575, .062, .05, fill=WHITE, alpha=.55))
    # Nariz
    s.append(P([('M', .45, .515), ('Q', .5, .5, .55, .515), ('Q', .55, .545, .5, .565), ('Q', .45, .545, .45, .515), ('Z',)],
               fill=INK))
    s.append(E(.485, .52, .012, .006, fill=WHITE, alpha=.55))
    # Pontinhos dos bigodes
    for x, y in ((.425, .585), (.405, .61), (.575, .585), (.595, .61)):
        s.append(E(x, y, .0065, .0065, fill=INK))
    if paw:
        # braço erguido acenando (manga verde, pata creme)
        s.append(P([('M', .73, .81), ('C', .8, .73, .84, .63, .845, .54), ('L', .915, .54),
                    ('C', .925, .65, .885, .78, .815, .87), ('Z',)], fill=GREEN, stroke=INK))
        s.append(E(.88, .48, .07, .066, fill=CREAM, stroke=INK))
        s.append(E(.88, .495, .03, .024, fill=GOLD))
        for dx, dy in ((-.037, -.027), (-.012, -.045), (.014, -.045), (.038, -.027)):
            s.append(E(.88 + dx, .48 + dy, .011, .011, fill=GOLD))
    return s


def eyes_open():
    s = []
    for x in (.415, .585):
        s.append(E(x, .44, .036, .044, fill=INK))
        s.append(E(x + .012, .424, .013, .013, fill=WHITE))
    s.append(P([('M', .37, .385), ('Q', .405, .37, .45, .382)], stroke=INK, sw=.014))
    s.append(P([('M', .63, .385), ('Q', .595, .37, .55, .382)], stroke=INK, sw=.014))
    return s


def eyes_closed():
    return [P([('M', .375, .445), ('Q', .415, .41, .455, .445)], stroke=INK, sw=.016),
            P([('M', .545, .445), ('Q', .585, .41, .625, .445)], stroke=INK, sw=.016)]


def eyes_calm():
    return [P([('M', .375, .44), ('Q', .415, .47, .455, .44)], stroke=INK, sw=.016),
            P([('M', .545, .44), ('Q', .585, .47, .625, .44)], stroke=INK, sw=.016)]


def mouth_smile():
    return [P([('M', .5, .565), ('L', .5, .59)], stroke=INK, sw=.011),
            P([('M', .44, .59), ('Q', .47, .628, .5, .59), ('Q', .53, .628, .56, .59)], stroke=INK, sw=.012)]


def mouth_open():
    return [P([('M', .5, .565), ('L', .5, .585)], stroke=INK, sw=.011),
            P([('M', .44, .588), ('Q', .5, .598, .56, .588), ('Q', .555, .665, .5, .668), ('Q', .445, .665, .44, .588), ('Z',)],
              fill=INK)]


def mouth_soft():
    return [P([('M', .5, .565), ('L', .5, .588)], stroke=INK, sw=.011),
            P([('M', .465, .598), ('Q', .5, .618, .535, .598)], stroke=INK, sw=.012)]


MOODS = {
    'happy': lambda: base() + eyes_open() + mouth_smile(),
    'cheer': lambda: base(paw=True) + eyes_closed() + mouth_open(),
    'calm': lambda: base() + eyes_calm() + mouth_soft(),
    'proud': lambda: base() + eyes_closed() + mouth_smile(),
}


def symbol(bg=GREEN):
    """Símbolo da marca: cabeça do leão num círculo verde. Feito para ler bem
    em 16 px (favicon): poucas pétalas, sem bigodes nem brilhos."""
    s = [E(.5, .5, .5, .5, fill=bg)]
    s += mane(.5, .52, ring=.27, petal=.085, n=10, stroke=None)
    for x in (.38, .62):
        s.append(E(x, .33, .055, .052, fill=CREAM))
    s.append(P([('M', .5, .34), ('C', .62, .34, .7, .42, .7, .53), ('C', .7, .65, .61, .72, .5, .72),
                ('C', .39, .72, .3, .65, .3, .53), ('C', .3, .42, .38, .34, .5, .34), ('Z',)], fill=CREAM))
    for x in (.43, .57):
        s.append(E(x, .5, .03, .036, fill=INK))
    s.append(P([('M', .455, .585), ('Q', .5, .572, .545, .585), ('Q', .54, .61, .5, .628), ('Q', .46, .61, .455, .585), ('Z',)],
               fill=INK))
    return s


def render_cairo(ctx, shapes, size):
    def rgb(h):
        return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
    for sh in shapes:
        ctx.new_path()
        if sh[0] == 'e':
            _, cx, cy, rx, ry, fill, stroke, sw, a = sh
            ctx.save(); ctx.translate(cx * size, cy * size); ctx.scale(rx * size, ry * size)
            ctx.arc(0, 0, 1, 0, 2 * math.pi); ctx.restore()
        else:
            _, cmds, fill, stroke, sw, a = sh
            for c in cmds:
                if c[0] == 'M': ctx.move_to(c[1] * size, c[2] * size)
                elif c[0] == 'L': ctx.line_to(c[1] * size, c[2] * size)
                elif c[0] == 'C': ctx.curve_to(*[v * size for v in c[1:]])
                elif c[0] == 'Q':
                    x0, y0 = ctx.get_current_point(); qx, qy, x, y = [v * size for v in c[1:]]
                    ctx.curve_to(x0 + 2 / 3 * (qx - x0), y0 + 2 / 3 * (qy - y0), x + 2 / 3 * (qx - x), y + 2 / 3 * (qy - y), x, y)
                elif c[0] == 'Z': ctx.close_path()
        if fill:
            ctx.set_source_rgba(*rgb(fill), a)
            ctx.fill_preserve() if stroke else ctx.fill()
        if stroke:
            ctx.set_source_rgba(*rgb(stroke), a); ctx.set_line_width(sw * size)
            ctx.set_line_cap(1); ctx.set_line_join(1); ctx.stroke()
