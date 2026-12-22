# Folleto para farmacias

`folleto.py` arma un folleto A4 (300 ppp, PNG y PDF) para ofrecer la app a las
farmacias: plan Básico (gratis) y plan Destacada, cómo empezar y un QR a la
app. Solo describe funciones que la app ya tiene. El precio y el WhatsApp de
contacto quedan en blanco para completar a mano.

Necesita Python con Pillow, el paquete `segno` (QR) y la fuente Roboto:

    pip install --target libs segno
    python3 folleto.py ../iconos/generar.py <carpeta con Roboto-*.ttf> libs folleto \
        Claypole "Walter · WRC Tech"

Los dos últimos datos son la localidad y el nombre de contacto.
Si se suman funciones al plan Destacada, agregalas en la lista del script.
