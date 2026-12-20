"""Gera app/lib/theme/phosphor.dart a partir do repositório phosphor-icons/flutter (MIT).

Uso:
  git clone --depth 1 https://github.com/phosphor-icons/flutter /tmp/ph
  python3 tools/gen_phosphor.py /tmp/ph

Copia também as fontes para app/assets/fonts. O mapa de duotone inclui só os
ícones PhosphorIconsDuotone.* usados no app (a fonte web fica enxuta).
"""
import pathlib
import re
import shutil
import sys

ph = pathlib.Path(sys.argv[1])
app = pathlib.Path(__file__).resolve().parent.parent / 'app'
src = ph / 'lib' / 'src'
fonts = app / 'assets' / 'fonts'
shutil.copy(ph / 'lib' / 'fonts' / 'Phosphor.ttf', fonts / 'Phosphor-Regular.ttf')
shutil.copy(ph / 'lib' / 'fonts' / 'Phosphor-Fill.ttf', fonts / 'Phosphor-Fill.ttf')
shutil.copy(ph / 'lib' / 'fonts' / 'Phosphor-Duotone.ttf', fonts / 'Phosphor-Duotone.ttf')
shutil.copy(ph / 'LICENSE', fonts / 'LICENSE-Phosphor.txt')


def flat(fn, style):
    s = (src / fn).read_text()
    return re.findall(r"static const (\w+) = PhosphorFlatIconData\((0x[0-9a-f]+), '" + style + r"'\)", s)


reg = flat('phosphor_icons_regular.dart', 'Regular')
fill = flat('phosphor_icons_fill.dart', 'Fill')
duo = re.findall(
    r"static const (\w+) = PhosphorDuotoneIconData\(\s*(0x[0-9a-f]+),\s*PhosphorIconData\((0x[0-9a-f]+), 'Duotone'\),?\s*\);",
    (src / 'phosphor_icons_duotone.dart').read_text(),
)
used = set()
for f in (app / 'lib').rglob('*.dart'):
    if f.name != 'phosphor.dart':
        used |= set(re.findall(r'PhosphorIconsDuotone\.(\w+)', f.read_text()))

out = [
    '// GERADO por tools/gen_phosphor.py a partir de phosphor-icons/flutter (licença MIT,',
    '// ver assets/fonts/LICENSE-Phosphor.txt). O pacote original não compila no Flutter',
    '// atual (IconData virou `final`). Não edite à mão: rode o gerador de novo.',
    '// ignore_for_file: constant_identifier_names',
    '',
    "import 'package:flutter/widgets.dart';",
    '',
]


def cls(name, fam, items):
    out.append(f'abstract final class {name} {{')
    out.extend(f"  static const {n} = IconData({c}, fontFamily: '{fam}');" for n, c in items)
    out.append('}\n')


cls('PhosphorIconsRegular', 'PhosphorRegular', reg)
cls('PhosphorIconsFill', 'PhosphorFill', fill)
cls('PhosphorIconsDuotone', 'PhosphorDuotone', [(n, p) for n, p, _ in duo])
out.append('/// Camada de fundo (preenchimento suave) de cada ícone duotone usado no app,')
out.append('/// pelo codePoint do traço.')
out.append('const phosphorDuotoneFill = <int, IconData>{')
out.extend(f"  {p}: IconData({sec}, fontFamily: 'PhosphorDuotone')," for n, p, sec in duo if n in used)
out.append('};')
(app / 'lib' / 'theme' / 'phosphor.dart').write_text('\n'.join(out) + '\n')
print(f'{len(reg)} regular, {len(fill)} fill, {len(duo)} duotone ({len(used)} usados)')
