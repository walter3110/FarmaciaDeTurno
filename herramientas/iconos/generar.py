"""Genera los íconos de Farmacias de Turno.

Uso: python3 -I generar.py <carpeta_salida_play> <carpeta_res_android> <fuentes> [subtítulo]
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SALIDA, RES, FUENTES = sys.argv[1], sys.argv[2], sys.argv[3]
# Subtítulo del gráfico destacado (4.º argumento, opcional): "Claypole",
# "Almirante Brown", etc.
SUBTITULO = sys.argv[4] if len(sys.argv) > 4 else 'Almirante Brown'
SS = 4  # supersampling para bordes suaves

VERDE = (26, 110, 89)       # #1A6E59 botones
VERDE_CLARO = (36, 138, 110)
PETROLEO = (15, 76, 69)     # #0F4C45 títulos
MENTA = (241, 248, 245)     # #F1F8F5 fondo
AGUA = (220, 241, 233)      # #DCF1E9
SECUNDARIO = (84, 106, 99)  # #546A63
BLANCO = (255, 255, 255)


def degradado(w, h, c1, c2):
    """Degradado diagonal de c1 (arriba-izquierda) a c2 (abajo-derecha)."""
    g = Image.new('RGB', (w, h))
    px = g.load()
    for y in range(h):
        for x in range(w):
            t = (x + y) / (w + h - 2)
            px[x, y] = tuple(round(a + (b - a) * t) for a, b in zip(c1, c2))
    return g


def degradado_rapido(w, h, c1, c2):
    peq = degradado(64, 64, c1, c2)
    return peq.resize((w, h), Image.BICUBIC)


def cruz(lado, largo, grosor, color=BLANCO):
    """Cruz de farmacia con puntas redondeadas, centrada en un lienzo lado x lado."""
    im = Image.new('RGBA', (lado, lado), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = lado / 2
    r = grosor * 0.28
    d.rounded_rectangle(
        [c - grosor / 2, c - largo / 2, c + grosor / 2, c + largo / 2], r, fill=color)
    d.rounded_rectangle(
        [c - largo / 2, c - grosor / 2, c + largo / 2, c + grosor / 2], r, fill=color)
    return im


def con_sombra(capa, desplaz, radio, opacidad):
    sombra = Image.new('RGBA', capa.size, (0, 0, 0, 0))
    alfa = capa.getchannel('A').point(lambda a: a * opacidad)
    negro = Image.new('RGBA', capa.size, (5, 40, 35, 255))
    sombra.paste(negro, (0, desplaz), alfa)
    return sombra.filter(ImageFilter.GaussianBlur(radio))


def icono_cuadrado(tam, redondeado=0.0, fondo_transparente=False):
    """Ícono completo: degradado verde, halo suave y cruz blanca."""
    L = tam * SS
    base = degradado_rapido(L, L, VERDE_CLARO, PETROLEO).convert('RGBA')
    # Halo claro detrás de la cruz.
    halo = Image.new('RGBA', (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse(
        [L * 0.17, L * 0.17, L * 0.83, L * 0.83], fill=(255, 255, 255, 34))
    base = Image.alpha_composite(base, halo)
    c = cruz(L, L * 0.50, L * 0.17)
    base = Image.alpha_composite(base, con_sombra(c, int(L * 0.012), L * 0.02, 0.35))
    base = Image.alpha_composite(base, c)
    if redondeado:
        mascara = Image.new('L', (L, L), 0)
        ImageDraw.Draw(mascara).rounded_rectangle(
            [0, 0, L - 1, L - 1], L * redondeado, fill=255)
        recorte = Image.new('RGBA', (L, L), (0, 0, 0, 0))
        recorte.paste(base, (0, 0), mascara)
        base = recorte
    return base.resize((tam, tam), Image.LANCZOS)


def icono_redondo(tam):
    L = tam * SS
    cuadrado = icono_cuadrado(tam * SS // SS * SS // SS, 0)  # tamaño final
    cuadrado = icono_cuadrado(tam).resize((L, L), Image.LANCZOS)
    mascara = Image.new('L', (L, L), 0)
    ImageDraw.Draw(mascara).ellipse([0, 0, L - 1, L - 1], fill=255)
    res = Image.new('RGBA', (L, L), (0, 0, 0, 0))
    res.paste(cuadrado, (0, 0), mascara)
    return res.resize((tam, tam), Image.LANCZOS)


def primer_plano_adaptable(tam):
    """Capa de adelante del ícono adaptable: solo la cruz, dentro de la zona
    segura (el celular recorta el borde con su forma)."""
    L = tam * SS
    c = cruz(L, L * 0.36, L * 0.122)
    base = Image.new('RGBA', (L, L), (0, 0, 0, 0))
    base = Image.alpha_composite(base, con_sombra(c, int(L * 0.009), L * 0.015, 0.35))
    base = Image.alpha_composite(base, c)
    return base.resize((tam, tam), Image.LANCZOS)


def monocromo_adaptable(tam):
    L = tam * SS
    return cruz(L, L * 0.36, L * 0.122).resize((tam, tam), Image.LANCZOS)


def fondo_adaptable(tam):
    L = tam * SS
    base = degradado_rapido(L, L, VERDE_CLARO, PETROLEO).convert('RGBA')
    halo = Image.new('RGBA', (L, L), (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse(
        [L * 0.27, L * 0.27, L * 0.73, L * 0.73], fill=(255, 255, 255, 34))
    base = Image.alpha_composite(base, halo)
    return base.resize((tam, tam), Image.LANCZOS)


def grafico_destacado():
    W, H = 1024 * SS, 500 * SS
    im = degradado_rapido(W, H, MENTA, AGUA).convert('RGBA')
    d = ImageDraw.Draw(im)
    # Círculos decorativos suaves a la derecha.
    deco = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(deco)
    dd.ellipse([W * 0.62, -H * 0.35, W * 1.18, H * 0.85], fill=VERDE + (22,))
    dd.ellipse([W * 0.70, H * 0.45, W * 1.10, H * 1.45], fill=PETROLEO + (16,))
    im = Image.alpha_composite(im, deco)
    # Ícono a la derecha, con sombra.
    lado = int(H * 0.56)
    ic = icono_cuadrado(lado // SS, redondeado=0.24).resize((lado, lado), Image.LANCZOS)
    x0, y0 = int(W * 0.725), int((H - lado) / 2)
    sombra = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    sombra.paste(Image.new('RGBA', (lado, lado), (5, 40, 35, 90)),
                 (x0, y0 + int(H * 0.03)), ic.getchannel('A'))
    im = Image.alpha_composite(im, sombra.filter(ImageFilter.GaussianBlur(H * 0.03)))
    im.paste(ic, (x0, y0), ic)
    # Textos.
    f = lambda n, t: ImageFont.truetype(os.path.join(FUENTES, n), int(t * SS))
    d = ImageDraw.Draw(im)
    x = int(W * 0.065)
    d.text((x, H * 0.20), 'Farmacias de Turno', font=f('Roboto-Black.ttf', 64),
           fill=PETROLEO)
    d.text((x, H * 0.39), SUBTITULO, font=f('Roboto-Bold.ttf', 44),
           fill=VERDE)
    tag = f('Roboto-Regular.ttf', 27)
    d.text((x, H * 0.58), 'Qué farmacia está de turno hoy,', font=tag, fill=SECUNDARIO)
    d.text((x, H * 0.66), 'dónde queda y cómo llegar.', font=tag, fill=SECUNDARIO)
    # Píldora "WRC Tech".
    pf = f('Roboto-Bold.ttf', 20)
    txt = 'WRC Tech'
    tw = d.textlength(txt, font=pf)
    px0, py0 = x, int(H * 0.80)
    d.rounded_rectangle([px0, py0, px0 + tw + 36 * SS, py0 + 40 * SS], 20 * SS,
                        fill=(255, 255, 255, 200), outline=(213, 232, 225, 255),
                        width=2 * SS)
    d.text((px0 + 18 * SS, py0 + 8 * SS), txt, font=pf, fill=PETROLEO)
    return im.convert('RGB').resize((1024, 500), Image.LANCZOS)


os.makedirs(SALIDA, exist_ok=True)

# --- Google Play ---
icono_cuadrado(512).save(os.path.join(SALIDA, 'play_icono_512.png'))
grafico_destacado().save(os.path.join(SALIDA, 'play_grafico_destacado_1024x500.png'))

# --- Android: íconos del celular ---
densidades = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for nombre, f in densidades.items():
    carpeta = os.path.join(RES, f'mipmap-{nombre}')
    os.makedirs(carpeta, exist_ok=True)
    leg = round(48 * f)
    ad = round(108 * f)
    icono_cuadrado(leg, redondeado=0.22).save(os.path.join(carpeta, 'ic_launcher.png'))
    icono_redondo(leg).save(os.path.join(carpeta, 'ic_launcher_round.png'))
    primer_plano_adaptable(ad).save(os.path.join(carpeta, 'ic_launcher_foreground.png'))
    fondo_adaptable(ad).save(os.path.join(carpeta, 'ic_launcher_background.png'))
    monocromo_adaptable(ad).save(os.path.join(carpeta, 'ic_launcher_monochrome.png'))

anydpi = os.path.join(RES, 'mipmap-anydpi-v26')
os.makedirs(anydpi, exist_ok=True)
xml = '''<?xml version="1.0" encoding="utf-8"?>
<!-- Ícono adaptable (Android 8+): cada celular le aplica su forma. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <!-- Android 13+: ícono temático (monocromo) si el usuario lo activa. -->
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
'''
for n in ('ic_launcher.xml', 'ic_launcher_round.xml'):
    with open(os.path.join(anydpi, n), 'w', encoding='utf-8') as fh:
        fh.write(xml)
print('listo')
