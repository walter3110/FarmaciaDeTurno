"""Folleto A4 para ofrecer la app a las farmacias (plan Básico y Destacada).

Uso: python3 -I folleto.py <generar.py> <carpeta_fuentes> <libs_segno> <salida_sin_extension>
          [localidad] [nombre de contacto]

Solo describe lo que la app ya tiene. El precio y el teléfono quedan en blanco
para completar a mano.
"""
import io
import sys

GENERAR, FUENTES, LIBS, SALIDA = sys.argv[1:5]
LOCALIDAD = sys.argv[5] if len(sys.argv) > 5 else 'Claypole'
CONTACTO = sys.argv[6] if len(sys.argv) > 6 else 'Walter · WRC Tech'
sys.path.insert(0, LIBS)
import segno  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

# Reusar el dibujo del ícono de la app.
codigo = open(GENERAR, encoding='utf-8').read()
codigo = codigo[: codigo.index('os.makedirs(SALIDA')]
codigo = codigo.replace('SALIDA, RES, FUENTES = sys.argv[1], sys.argv[2], sys.argv[3]', '')
codigo = codigo.replace(
    "SUBTITULO = sys.argv[4] if len(sys.argv) > 4 else 'Almirante Brown'", '')
ns = {}
exec(compile(codigo, 'generar.py', 'exec'), ns)
icono_cuadrado = ns['icono_cuadrado']
degradado_rapido = ns['degradado_rapido']

ENLACE = 'https://play.google.com/store/apps/details?id=com.wrctech.farmaciasdeturno'

VERDE = (26, 110, 89)
PETROLEO = (15, 76, 69)
MENTA = (241, 248, 245)
AGUA = (220, 241, 233)
TEXTO = (23, 49, 44)
SECUNDARIO = (84, 106, 99)
BORDE = (213, 232, 225)
BLANCO = (255, 255, 255)
DORADO = (183, 121, 31)
DORADO_CLARO = (251, 240, 220)

W, H = 2480, 3508  # A4 a 300 ppp
M = 150


def fuente(nombre, tam):
    return ImageFont.truetype(f'{FUENTES}/Roboto-{nombre}.ttf', tam)


def centrado(d, y, texto, f, color, x0=0, x1=W):
    w = d.textlength(texto, font=f)
    d.text((x0 + (x1 - x0 - w) / 2, y), texto, font=f, fill=color)


def partir(d, texto, f, ancho):
    """Corta el texto en renglones que entren en [ancho]."""
    renglones, actual = [], ''
    for palabra in texto.split():
        prueba = f'{actual} {palabra}'.strip()
        if d.textlength(prueba, font=f) <= ancho:
            actual = prueba
        else:
            renglones.append(actual)
            actual = palabra
    if actual:
        renglones.append(actual)
    return renglones


def tilde(d, cx, cy, r, fondo, color=BLANCO):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fondo)
    k = r / 30
    d.line([(cx - 14 * k, cy + 1 * k), (cx - 3 * k, cy + 13 * k), (cx + 16 * k, cy - 11 * k)],
           fill=color, width=max(3, int(9 * k)), joint='curve')


def lista(d, x, y, items, f, ancho, color_tilde, interlinea=72, separacion=26):
    for t in items:
        renglones = partir(d, t, f, ancho - 90)
        tilde(d, x + 26, y + 34, 26, color_tilde)
        for i, r in enumerate(renglones):
            d.text((x + 80, y + i * interlinea), r, font=f, fill=TEXTO)
        y += len(renglones) * interlinea + separacion
    return y


im = degradado_rapido(W, H, MENTA, AGUA).convert('RGB')
d = ImageDraw.Draw(im)

# --- Encabezado ---
lado = 230
ic = icono_cuadrado(lado, redondeado=0.24)
im.paste(ic, (M, 150), ic)
d.text((M + lado + 50, 165), 'Farmacias de Turno', font=fuente('Black', 96), fill=PETROLEO)
d.text((M + lado + 50, 285), LOCALIDAD, font=fuente('Bold', 64), fill=VERDE)
# Píldora "Para farmacias" a la derecha.
pf = fuente('Bold', 46)
txt = 'Para farmacias'
tw = d.textlength(txt, font=pf)
px1 = W - M
px0 = px1 - tw - 80
d.rounded_rectangle([px0, 200, px1, 290], 45, fill=PETROLEO)
d.text((px0 + 40, 218), txt, font=pf, fill=BLANCO)

# --- Título ---
y = 520
titulo = fuente('Black', 112)
centrado(d, y, 'Que los vecinos te encuentren', titulo, PETROLEO)
centrado(d, y + 130, 'cuando te necesitan', titulo, PETROLEO)
intro = fuente('Regular', 56)
y = y + 320
for r in partir(d, f'Una app gratuita que muestra qué farmacia está de turno en {LOCALIDAD}, '
                   'cómo llegar y las farmacias más cercanas, a cualquier hora.', intro, W - 2 * M - 200):
    centrado(d, y, r, intro, SECUNDARIO)
    y += 74

# --- Dos planes ---
top = y + 70
gap = 70
col_w = (W - 2 * M - gap) // 2
alto = 1210
xb, xd = M, M + col_w + gap
item_f = fuente('Regular', 52)
nombre_f = fuente('Black', 84)

# Básico
d.rounded_rectangle([xb, top, xb + col_w, top + alto], 60, fill=BLANCO, outline=BORDE, width=6)
d.text((xb + 70, top + 70), 'Básico', font=nombre_f, fill=PETROLEO)
d.text((xb + 70, top + 180), 'Gratis', font=fuente('Bold', 66), fill=VERDE)
lista(d, xb + 70, top + 320, [
    'Aparecés cuando estás de turno, arriba de todo',
    'Dirección, teléfono y botones "Llamar" y "Cómo llegar"',
    'En "Farmacias cerca mío", a cualquier hora, con tu horario de atención',
    'Tus turnos se comparten por WhatsApp con tu nombre y dirección',
], item_f, col_w - 140, VERDE)

# Destacada
d.rounded_rectangle([xd - 6, top - 6, xd + col_w + 6, top + alto + 6], 66, fill=DORADO)
d.rounded_rectangle([xd, top, xd + col_w, top + alto], 60, fill=BLANCO)
d.text((xd + 70, top + 70), 'Destacada', font=nombre_f, fill=PETROLEO)
# Sello
sf = fuente('Bold', 40)
st = 'Recomendado'
sw = d.textlength(st, font=sf)
d.rounded_rectangle([xd + col_w - sw - 130, top + 88, xd + col_w - 60, top + 158], 35,
                    fill=DORADO_CLARO)
d.text((xd + col_w - sw - 95, top + 100), st, font=sf, fill=DORADO)
# Precio para completar a mano.
pf = fuente('Bold', 66)
d.text((xd + 70, top + 180), '$', font=pf, fill=VERDE)
d.line([(xd + 130, top + 250), (xd + col_w - 330, top + 250)], fill=SECUNDARIO, width=4)
d.text((xd + col_w - 300, top + 195), 'por mes', font=fuente('Regular', 52), fill=SECUNDARIO)
yy = lista(d, xd + 70, top + 320, [
    'Todo lo del plan Básico',
    'Foto del frente de tu farmacia',
    'Sello "Destacada" que te diferencia',
    'Botón de WhatsApp directo a tu farmacia',
    'Tus servicios: vacunación, obras sociales, perfumería, delivery y más',
], item_f, col_w - 140, DORADO)
# Primer mes gratis
d.rounded_rectangle([xd + 70, top + alto - 190, xd + col_w - 70, top + alto - 70], 60,
                    fill=VERDE)
centrado(d, top + alto - 168, 'Primer mes gratis', fuente('Bold', 60), BLANCO,
         xd + 70, xd + col_w - 70)

# --- Cómo empezar + QR ---
y = top + alto + 120
d.text((M, y), 'Cómo empezar', font=fuente('Black', 72), fill=PETROLEO)
pasos = [
    'Te visitamos y cargamos tus datos. No tenés que hacer nada.',
    'Sacamos la foto del frente y elegís tus servicios.',
    'Listo: ya aparecés destacada en la app.',
]
paso_f = fuente('Regular', 52)
py = y + 130
ancho_pasos = W - 2 * M - 760
for i, t in enumerate(pasos, 1):
    cx, cy = M + 40, py + 34
    d.ellipse([cx - 40, cy - 40, cx + 40, cy + 40], fill=VERDE)
    centrado(d, cy - 32, str(i), fuente('Bold', 54), BLANCO, cx - 40, cx + 40)
    renglones = partir(d, t, paso_f, ancho_pasos)
    for j, r in enumerate(renglones):
        d.text((M + 120, py + j * 70), r, font=paso_f, fill=TEXTO)
    py += len(renglones) * 70 + 40

# QR
qr = segno.make(ENLACE, error='m')
buf = io.BytesIO()
qr.save(buf, kind='png', scale=30, border=3, dark='#0F4C45', light='#FFFFFF')
q = 520
qr_img = Image.open(io.BytesIO(buf.getvalue())).convert('RGB').resize((q, q), Image.NEAREST)
qx, qy = W - M - q - 60, y + 10
d.rounded_rectangle([qx - 40, qy - 40, qx + q + 40, qy + q + 130], 50,
                    fill=BLANCO, outline=BORDE, width=5)
im.paste(qr_img, (qx, qy))
centrado(d, qy + q + 20, 'Mirá tu farmacia en la app', fuente('Bold', 40), VERDE,
         qx - 40, qx + q + 40)

# --- Contacto ---
cy = H - 360
d.rounded_rectangle([M, cy, W - M, cy + 220], 110, fill=PETROLEO)
cf = fuente('Bold', 62)
d.text((M + 90, cy + 75), CONTACTO, font=cf, fill=BLANCO)
etiqueta = 'WhatsApp:'
ef = fuente('Regular', 58)
ex = W // 2 + 60
d.text((ex, cy + 78), etiqueta, font=ef, fill=AGUA)
lx0 = ex + d.textlength(etiqueta, font=ef) + 30
d.line([(lx0, cy + 145), (W - M - 90, cy + 145)], fill=AGUA, width=4)
centrado(d, H - 110, 'Farmacias de Turno · App gratuita para Android en Google Play',
         fuente('Medium', 42), SECUNDARIO)

im.save(SALIDA + '.png', dpi=(300, 300))
im.save(SALIDA + '.pdf', resolution=300)
print('listo')
