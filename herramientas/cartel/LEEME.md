# Cartel con QR

`cartel.py` arma un cartel A4 (300 ppp, PNG y PDF) para promocionar la app en
las farmacias. El QR lleva a la ficha de Google Play
(`com.wrctech.farmaciasdeturno`). Reusa el ícono de `../iconos/generar.py`.

Necesita Python con Pillow, el paquete `segno` (QR) y la fuente Roboto:

    pip install --target libs segno
    python3 cartel.py ../iconos/generar.py <carpeta con Roboto-*.ttf> libs cartel \
        Claypole "Farmacias de Turno Claypole"

Los dos últimos datos son el subtítulo y el nombre de la app en Google Play
(si no se ponen: "Almirante Brown" y "Farmacias de Turno Alte. Brown").
El gráfico destacado de Play sale de `../iconos/generar.py`, con el mismo
subtítulo como 4.º dato.

Antes de imprimir, probá el QR con la cámara de un celular.
