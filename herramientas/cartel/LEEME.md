# Cartel con QR

`cartel.py` arma un cartel A4 (300 ppp, PNG y PDF) para promocionar la app en
las farmacias. El QR lleva a la ficha de Google Play
(`com.wrctech.farmaciasdeturno`). Reusa el ícono de `../iconos/generar.py`.

Necesita Python con Pillow, el paquete `segno` (QR) y la fuente Roboto:

    pip install --target libs segno
    python3 cartel.py ../iconos/generar.py <carpeta con Roboto-*.ttf> libs cartel

Antes de imprimir, probá el QR con la cámara de un celular.
