"""Jaguá, a onça do Incentiva BR. Desenho definido como dados (espaço 0..1),
renderizado aqui com cairo e convertido em código Dart para o app."""
import math

OUT = '#3B2411'
FUR = '#F0A53A'
FUR2 = '#E08E28'
CREAM = '#FFF3DC'
SPOT = '#4A2C12'
EAR_IN = '#F6C2A0'
SHIRT = '#0F5A43'
SHIRT2 = '#0B4433'
BAND = '#F4B000'
BAND2 = '#D99A00'
EYE = '#24170B'
WHITE = '#FFFFFF'
BLUSH = '#F2836B'
LEAF = '#2FBF8A'
TONGUE = '#E5626A'
MOUTH = '#5A2A16'
SW = 0.013


def E(cx, cy, rx, ry, fill=None, stroke=None, sw=SW, alpha=1.0):
    return ('e', cx, cy, rx, ry, fill, stroke, sw, alpha)


def P(cmds, fill=None, stroke=None, sw=SW, alpha=1.0):
    return ('p', cmds, fill, stroke, sw, alpha)


def head_path():
    return [('M', .5, .12), ('C', .71, .12, .87, .27, .86, .45), ('C', .87, .63, .71, .77, .5, .77),
            ('C', .29, .77, .13, .63, .14, .45), ('C', .13, .27, .29, .12, .5, .12), ('Z',)]


def rosette(cx, cy, r):
    # pinta em forma de moedinha: anel aberto + ponto
    return [P([('M', cx - r, cy + r * .15), ('C', cx - r, cy - r * 1.05, cx + r * .9, cy - r * 1.1, cx + r, cy - r * .05)],
              stroke=SPOT, sw=.011),
            P([('M', cx + r * .85, cy + r * .45), ('C', cx + r * .5, cy + r * 1.05, cx - r * .5, cy + r * 1.05, cx - r * .8, cy + r * .6)],
              stroke=SPOT, sw=.011),
            E(cx, cy, r * .28, r * .28, fill=SPOT)]


def base(paw=False):
    s = []
    # Ombros e camiseta (largos: força)
    s.append(P([('M', .06, 1.02), ('C', .07, .86, .2, .79, .34, .77), ('L', .66, .77),
                ('C', .8, .79, .93, .86, .94, 1.02), ('Z',)], fill=SHIRT, stroke=OUT))
    s.append(P([('M', .38, .775), ('Q', .5, .9, .62, .775), ('Z',)], fill=CREAM, stroke=OUT))  # gola em V com pelo
    s.append(P([('M', .2, .86), ('Q', .25, .92, .24, 1.0)], stroke=SHIRT2, sw=.012))
    s.append(P([('M', .8, .86), ('Q', .75, .92, .76, 1.0)], stroke=SHIRT2, sw=.012))
    # Emblema no peito: moeda com broto
    s.append(E(.67, .9, .04, .04, fill=BAND, stroke=OUT, sw=.008))
    s.append(P([('M', .67, .915), ('L', .67, .885)], stroke=OUT, sw=.008))
    s.append(P([('M', .67, .89), ('Q', .65, .87, .64, .875), ('Q', .655, .895, .67, .89), ('Z',)], fill=LEAF))
    s.append(P([('M', .67, .885), ('Q', .69, .865, .70, .87), ('Q', .685, .89, .67, .885), ('Z',)], fill=LEAF))
    # Orelhas
    for x in (.255, .745):
        s.append(E(x, .2, .088, .088, fill=FUR, stroke=OUT))
        s.append(E(x, .21, .046, .046, fill=EAR_IN))
    # Cabeça
    s.append(P(head_path(), fill=FUR, stroke=OUT))
    # Tufos das bochechas
    s.append(P([('M', .145, .5), ('L', .095, .52), ('L', .15, .55), ('L', .11, .585), ('L', .18, .6)], fill=FUR, stroke=OUT))
    s.append(P([('M', .855, .5), ('L', .905, .52), ('L', .85, .55), ('L', .89, .585), ('L', .82, .6)], fill=FUR, stroke=OUT))
    # Pintas (moedinhas)
    for cx, cy, r in ((.5, .175, .03), (.37, .2, .022), (.63, .2, .022), (.215, .46, .024), (.25, .56, .02),
                      (.785, .46, .024), (.75, .56, .02)):
        s += rosette(cx, cy, r)
    # Faixa de atleta
    s.append(P([('M', .155, .335), ('Q', .5, .2, .845, .335), ('L', .855, .4), ('Q', .5, .27, .145, .4), ('Z',)],
               fill=BAND, stroke=OUT))
    s.append(P([('M', .2, .375), ('Q', .5, .26, .8, .375)], stroke=BAND2, sw=.008))
    # Pontas do nó da faixa
    s.append(P([('M', .85, .35), ('Q', .93, .31, .97, .35), ('Q', .93, .38, .855, .385), ('Z',)], fill=BAND, stroke=OUT))
    s.append(P([('M', .85, .37), ('Q', .92, .4, .945, .45), ('Q', .9, .45, .852, .395), ('Z',)], fill=BAND, stroke=OUT))
    # Broto no meio da faixa
    s.append(P([('M', .5, .315), ('Q', .47, .27, .44, .285), ('Q', .46, .315, .5, .315), ('Z',)], fill=LEAF, stroke=OUT, sw=.007))
    s.append(P([('M', .5, .315), ('Q', .53, .27, .56, .285), ('Q', .54, .315, .5, .315), ('Z',)], fill=LEAF, stroke=OUT, sw=.007))
    # Focinho
    s.append(P([('M', .5, .5), ('C', .6, .5, .69, .55, .68, .62), ('C', .67, .68, .58, .7, .5, .69),
                ('C', .42, .7, .33, .68, .32, .62), ('C', .31, .55, .4, .5, .5, .5), ('Z',)], fill=CREAM))
    # Bochechas rosadas
    s.append(E(.29, .555, .036, .022, fill=BLUSH, alpha=.45))
    s.append(E(.71, .555, .036, .022, fill=BLUSH, alpha=.45))
    # Pontinhos dos bigodes
    for x, y in ((.4, .6), (.38, .63), (.42, .635), (.6, .6), (.62, .63), (.58, .635)):
        s.append(E(x, y, .0065, .0065, fill=SPOT))
    # Nariz
    s.append(P([('M', .458, .535), ('Q', .5, .52, .542, .535), ('Q', .54, .565, .5, .582), ('Q', .46, .565, .458, .535), ('Z',)],
               fill=OUT))
    s.append(E(.488, .538, .012, .006, fill=WHITE, alpha=.5))
    if paw:
        # braço erguido acenando
        s.append(P([('M', .74, .8), ('C', .81, .72, .84, .62, .84, .53), ('L', .91, .53), ('C', .92, .64, .88, .77, .81, .86), ('Z',)],
                   fill=FUR, stroke=OUT))
        s.append(E(.875, .475, .072, .068, fill=FUR, stroke=OUT))
        s.append(E(.875, .49, .031, .025, fill=EAR_IN))
        for dx, dy in ((-.038, -.028), (-.013, -.047), (.014, -.047), (.039, -.028)):
            s.append(E(.875 + dx, .475 + dy, .0115, .0115, fill=EAR_IN))
    return s


def eyes_open():
    s = []
    for x in (.385, .615):
        s.append(E(x, .45, .047, .056, fill=EYE))
        s.append(E(x + .015, .43, .016, .016, fill=WHITE))
        s.append(E(x - .012, .472, .007, .007, fill=WHITE, alpha=.8))
    # sobrancelhas firmes
    s.append(P([('M', .335, .39), ('Q', .37, .375, .42, .385)], stroke=OUT, sw=.014))
    s.append(P([('M', .665, .39), ('Q', .63, .375, .58, .385)], stroke=OUT, sw=.014))
    return s


def eyes_closed():
    return [P([('M', .34, .455), ('Q', .385, .42, .43, .455)], stroke=EYE, sw=.016),
            P([('M', .57, .455), ('Q', .615, .42, .66, .455)], stroke=EYE, sw=.016)]


def eyes_calm():
    return [P([('M', .34, .45), ('Q', .385, .48, .43, .45)], stroke=EYE, sw=.016),
            P([('M', .57, .45), ('Q', .615, .48, .66, .45)], stroke=EYE, sw=.016)]


def mouth_smile():
    return [P([('M', .5, .582), ('L', .5, .605)], stroke=OUT, sw=.011),
            P([('M', .43, .6), ('Q', .465, .645, .5, .605), ('Q', .535, .645, .57, .6)], stroke=OUT, sw=.012)]


def mouth_open():
    return [P([('M', .5, .582), ('L', .5, .6)], stroke=OUT, sw=.011),
            P([('M', .43, .6), ('Q', .5, .61, .57, .6), ('Q', .565, .69, .5, .695), ('Q', .435, .69, .43, .6), ('Z',)],
              fill=MOUTH, stroke=OUT, sw=.011),
            P([('M', .46, .67), ('Q', .5, .64, .54, .67), ('Q', .5, .695, .46, .67), ('Z',)], fill=TONGUE)]


def mouth_soft():
    return [P([('M', .5, .582), ('L', .5, .6)], stroke=OUT, sw=.011),
            P([('M', .46, .61), ('Q', .5, .635, .54, .61)], stroke=OUT, sw=.012)]


MOODS = {
    'happy': lambda: base() + eyes_open() + mouth_smile(),
    'cheer': lambda: base(paw=True) + eyes_closed() + mouth_open(),
    'calm': lambda: base() + eyes_calm() + mouth_soft(),
    'proud': lambda: base() + eyes_closed() + mouth_smile(),
}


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
