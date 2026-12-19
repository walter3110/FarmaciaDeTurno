"""Cartel A4 con QR para promocionar Farmacias de Turno.

Uso: python3 -I cartel.py <generar.py> <carpeta_fuentes> <libs_segno> <salida_sin_extension>
           [subtítulo] [nombre en Google Play]
"""
import io
import sys

GENERAR, FUENTES, LIBS, SALIDA = sys.argv[1:5]
SUBTITULO = sys.argv[5] if len(sys.argv) > 5 else 'Almirante Brown'
NOMBRE = sys.argv[6] if len(sys.argv) > 6 else 'Farmacias de Turno Alte. Brown'
sys.path.insert(0, LIBS)
import segno  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

# Reusar el dibujo del ícono de la app (solo las funciones, no la parte que
# escribe archivos).
codigo = open(GENERAR, encoding='utf-8').read()
codigo = codigo[: codigo.index('os.makedirs(SALIDA')]
codigo = codigo.replace('SALIDA, RES, FUENTES = sys.argv[1], sys.argv[2], sys.argv[3]', '')
codigo = codigo.replace("SUBTITULO = sys.argv[4] if len(sys.argv) > 4 else 'Almirante Brown'", '')
ns = {}
exec(compile(codigo, 'generar.py', 'exec'), ns)
icono_cuadrado = ns['icono_cuadrado']
degradado_rapido = ns['degradado_rapido']

ENLACE = 'https://play.google.com/store/apps/details?id=com.wrctech.farmaciasdeturno'

VERDE = (26, 110, 89)
PETROLEO = (15, 76, 69)
MENTA = (241, 248, 245)
AGUA = (220, 241, 233)
SECUNDARIO = (84, 106, 99)
BORDE = (213, 232, 225)
BLANCO = (255, 255, 255)

W, H = 2480, 3508  # A4 a 300 ppp
M = 170            # margen


def fuente(nombre, tam):
    return ImageFont.truetype(f'{FUENTES}/Roboto-{nombre}.ttf', tam)


def centrado(d, y, texto, f, color):
    w = d.textlength(texto, font=f)
    d.text(((W - w) / 2, y), texto, font=f, fill=color)


im = degradado_rapido(W, H, MENTA, AGUA).convert('RGB')
d = ImageDraw.Draw(im)

# --- Encabezado: ícono + nombre ---
lado = 300
ic = icono_cuadrado(lado, redondeado=0.24)
titulo_f = fuente('Black', 118)
sub_f = fuente('Bold', 76)
tw = max(d.textlength('Farmacias de Turno', font=titulo_f),
         d.textlength(SUBTITULO, font=sub_f))
x0 = int((W - (lado + 60 + tw)) / 2)
y0 = 190
im.paste(ic, (x0, y0), ic)
d.text((x0 + lado + 60, y0 + 40), 'Farmacias de Turno', font=titulo_f, fill=PETROLEO)
d.text((x0 + lado + 60, y0 + 182), SUBTITULO, font=sub_f, fill=VERDE)

# --- Pregunta grande ---
y = 640
pregunta = fuente('Black', 150)
centrado(d, y, '¿Qué farmacia', pregunta, PETROLEO)
centrado(d, y + 175, 'está de turno hoy?', pregunta, PETROLEO)
centrado(d, y + 400, 'Descargá gratis la app y enterate al instante.',
         fuente('Regular', 70), SECUNDARIO)

# --- QR en una tarjeta blanca ---
qr = segno.make(ENLACE, error='m')
buf = io.BytesIO()
qr.save(buf, kind='png', scale=40, border=4, dark='#0F4C45', light='#FFFFFF')
qr_img = Image.open(io.BytesIO(buf.getvalue())).convert('RGB')
q = 1080
qr_img = qr_img.resize((q, q), Image.NEAREST)
tarjeta_w, tarjeta_h = q + 140, q + 270
tx, ty = (W - tarjeta_w) // 2, 1240
d.rounded_rectangle([tx + 10, ty + 22, tx + tarjeta_w + 10, ty + tarjeta_h + 22],
                    70, fill=(196, 222, 212))  # sombra suave
d.rounded_rectangle([tx, ty, tx + tarjeta_w, ty + tarjeta_h], 70,
                    fill=BLANCO, outline=BORDE, width=6)
im.paste(qr_img, (tx + 70, ty + 70))
escanea = fuente('Bold', 62)
centrado(d, ty + q + 120, 'Escaneá con la cámara de tu celular', escanea, VERDE)

# --- Qué tiene ---
y = ty + tarjeta_h + 150
items = [
    'La farmacia de turno de hoy, con dirección y teléfono',
    'Cómo llegar y las farmacias más cerca tuyo',
    'Los turnos de todo el mes, también sin internet',
]
item_f = fuente('Regular', 64)
ancho_items = max(d.textlength(t, font=item_f) for t in items) + 110
ix = int((W - ancho_items) / 2)
for t in items:
    cx, cy = ix + 32, y + 40
    d.ellipse([cx - 30, cy - 30, cx + 30, cy + 30], fill=VERDE)
    # tilde blanca
    d.line([(cx - 14, cy + 1), (cx - 3, cy + 13), (cx + 16, cy - 11)],
           fill=BLANCO, width=9, joint='curve')
    d.text((ix + 110, y), t, font=item_f, fill=(23, 49, 44))
    y += 115

# --- Pie ---
pie_y = H - 330
d.rounded_rectangle([M, pie_y, W - M, pie_y + 190], 95, fill=PETROLEO)
pie_f = fuente('Bold', 70)
centrado(d, pie_y + 52, 'Gratis en Google Play  ·  Android', pie_f, BLANCO)
centrado(d, H - 110, f'{NOMBRE} · WRC Tech', fuente('Medium', 46),
         SECUNDARIO)

im.save(SALIDA + '.png', dpi=(300, 300))
im.save(SALIDA + '.pdf', resolution=300)
print('listo')
