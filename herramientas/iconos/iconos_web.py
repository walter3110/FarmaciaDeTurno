"""Íconos del panel web (carpeta web/), con el mismo diseño que la app.

Uso: python3 -I iconos_web.py <generar.py> <carpeta web>
"""
import os
import sys

GENERAR, WEB = sys.argv[1], sys.argv[2]
codigo = open(GENERAR, encoding='utf-8').read()
codigo = codigo[: codigo.index('os.makedirs(SALIDA')]
codigo = codigo.replace('SALIDA, RES, FUENTES = sys.argv[1], sys.argv[2], sys.argv[3]', '')
codigo = codigo.replace(
    "SUBTITULO = sys.argv[4] if len(sys.argv) > 4 else 'Almirante Brown'", '')
ns = {}
exec(compile(codigo, 'generar.py', 'exec'), ns)

iconos = os.path.join(WEB, 'icons')
os.makedirs(iconos, exist_ok=True)
for t in (192, 512):
    # Normal: con esquinas redondeadas. Maskable: cuadrado completo (el
    # sistema le aplica su forma).
    ns['icono_cuadrado'](t, redondeado=0.22).save(os.path.join(iconos, f'Icon-{t}.png'))
    ns['icono_cuadrado'](t).save(os.path.join(iconos, f'Icon-maskable-{t}.png'))
ns['icono_cuadrado'](32, redondeado=0.22).save(os.path.join(WEB, 'favicon.png'))
print('listo')
