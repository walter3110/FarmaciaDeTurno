# Farmacias de Turno Alte. Brown

App Android gratuita de **WRC Tech** para que los vecinos de Almirante Brown
vean qué farmacia está de turno en su localidad, dónde queda y cómo llegar.

- Nombre en Google Play: **Farmacias de Turno Claypole** (mientras la app tenga
  solo Claypole; al sumar localidades se cambia a "Farmacias de Turno Alte.
  Brown" desde la ficha de Play Console, sin perder descargas ni reseñas)
- Nombre bajo el ícono: **Farmacias de Turno**
- ID del paquete (applicationId): `com.wrctech.farmaciasdeturno`

 Las farmacias pueden
pagar un **plan destacado** (foto del frente, sello "Destacada", servicios y
botón de WhatsApp). Tiene un **panel de administrador** escondido para cargar
farmacias, fotos y turnos desde el celular.

Esta guía es paso a paso, pensada para Windows y para alguien que recién
empieza. Los comandos se escriben en **PowerShell** (botón Inicio, escribí
"PowerShell" y abrilo), parado en la carpeta del proyecto.

---

## Pasar a la versión 1.0 (hacelo en este orden)

Si ya tenías la app de prueba ("Turnos Claypole") andando con Firebase, estos
son los pasos para pasar a la versión 1.0. **No se pierde ningún dato**: la
migración copia, no borra.

**1. Bajar el código nuevo** (en la carpeta del proyecto):

```bash
git pull
```

```bash
flutter pub get
```

**2. Registrar el ID nuevo en Firebase** (detalle en el paso
[4.1](#41-si-ya-la-tenías-configurada-con-el-id-viejo)). Contestá **no** a
"reusar los valores de firebase.json", elegí `turnos-claypole` y solo
**android**:

```bash
flutterfire configure
```

**3. Publicar las reglas nuevas** (permiten leer las localidades):

```bash
firebase deploy --only firestore:rules,storage --project turnos-claypole
```

Si todavía no activaste Storage (las fotos, plan Blaze), ese comando da error
en la parte de Storage. En ese caso publicá solo las de Firestore:

```bash
firebase deploy --only firestore:rules --project turnos-claypole
```

**4. Abrir la app** con el celular conectado por USB:

```bash
flutter run
```

Hasta que hagas la migración, la pantalla Hoy dice "Todavía no hay
localidades cargadas". Es normal.

**5. Entrar al admin:** mantené presionado el título **"Farmacias de Turno"**
y entrá con tu usuario de administrador.

**6. Migrar:** arriba del panel aparece un recuadro amarillo, "Hay datos de la
versión anterior". Tocá **Migrar datos a localidades** > **Migrar**. Al
terminar te dice cuántos turnos copió.

**7. Verificar:** volvé a la app y revisá que en **Hoy** y en **Calendario**
(diciembre de 2026) aparezcan las farmacias correctas de cada día.

**8. Recién cuando todo esté bien**, borrá la colección vieja a mano: Firebase
Console > Firestore Database > `turnos` > tres puntitos > **Eliminar
colección**. Ojo: borrá `turnos` (la de arriba de todo), **no** la que está
adentro de `localidades/claypole`.

**9.** Desinstalá del celular la app vieja "Turnos Claypole": con el ID nuevo
es otra app distinta.

---

## Índice

1. [Instalar lo necesario](#1-instalar-lo-necesario)
2. [Bajar las dependencias del proyecto](#2-bajar-las-dependencias-del-proyecto)
3. [Crear el proyecto en Firebase](#3-crear-el-proyecto-en-firebase)
4. [Conectar la app con Firebase (`flutterfire configure`)](#4-conectar-la-app-con-firebase)
5. [Crear el usuario administrador y publicar las reglas](#5-crear-el-usuario-administrador-y-publicar-las-reglas)
6. [Probar en el celular por USB](#6-probar-en-el-celular-por-usb)
7. [Cargar datos de ejemplo y después las farmacias reales](#7-cargar-datos)
8. [Generar el .aab firmado para Google Play](#8-generar-el-aab-firmado-para-google-play)
9. [Cómo está organizado el código](#9-cómo-está-organizado-el-código)
10. [Problemas comunes](#10-problemas-comunes)
11. [Sin internet](#11-sin-internet)
12. [Cuenta de revisión para Google Play](#12-cuenta-de-revisión-para-google-play)
13. [Panel web (usar el panel desde la PC)](#13-panel-web-usar-el-panel-desde-la-pc)
14. [Gestión comercial: estados y agenda de visitas](#14-gestión-comercial-estados-y-agenda-de-visitas)

---

## 1. Instalar lo necesario

Ya tenés Android Studio. Además necesitás:

1. **Flutter**: seguí la guía oficial para Windows
   (https://docs.flutter.dev/get-started/install/windows/mobile). Al final,
   en una PowerShell nueva, corré:

   ```bash
   flutter doctor
   ```

   Tiene que mostrar tildes verdes en *Flutter*, *Android toolchain* y
   *Android Studio*. Si dice que faltan licencias de Android:

   ```bash
   flutter doctor --android-licenses
   ```

   (contestá `y` a todo).

2. **Node.js** (versión LTS) desde https://nodejs.org. Hace falta para la
   herramienta de Firebase.

3. **Firebase CLI** y **FlutterFire CLI**:

   ```bash
   npm install -g firebase-tools
   ```

   ```bash
   dart pub global activate flutterfire_cli
   ```

   Si después `flutterfire` dice "no se reconoce como comando", agregá
   `%LOCALAPPDATA%\Pub\Cache\bin` al PATH de Windows (Inicio > "Editar las
   variables de entorno" > Path > Nuevo) y abrí una PowerShell nueva.

## 2. Bajar las dependencias del proyecto

Parate en la carpeta del proyecto (ejemplo, si está en Documentos):

```bash
cd $HOME\Documents\turnos_claypole
```

```bash
flutter pub get
```

## 3. Crear el proyecto en Firebase

1. Entrá a https://console.firebase.google.com con tu cuenta de Google y
   tocá **Crear un proyecto**. Nombre sugerido: `turnos-claypole`. Google
   Analytics no hace falta.
2. En el menú de la izquierda, **Compilación** (Build):
   - **Firestore Database** > Crear base de datos > ubicación
     `southamerica-east1 (São Paulo)` > modo **producción**.
   - **Storage** > Comenzar > misma ubicación > modo producción.
     (Storage puede pedir activar el plan Blaze, de pago por uso. Para una app
     de este tamaño el uso entra holgado en la cuota gratis, pero conviene
     poner una alerta de presupuesto en Google Cloud.)
   - **Authentication** > Comenzar > pestaña **Método de acceso** > activar
     **Correo electrónico/contraseña**.

## 4. Conectar la app con Firebase

Una sola vez, iniciá sesión con tu cuenta de Google:

```bash
firebase login
```

Después, en la carpeta del proyecto:

```bash
flutterfire configure
```

- Elegí el proyecto `turnos-claypole`.
- Cuando pregunte plataformas, marcá solo **android** (con la barra
  espaciadora) y Enter.

Esto reemplaza `lib/firebase_options.dart` (hoy es un archivo provisorio) y
crea `android/app/google-services.json`. Si abrís la app antes de este paso,
vas a ver la pantalla "Falta configurar Firebase".

### 4.1 Si ya la tenías configurada con el ID viejo

Hasta la versión de prueba, la app se llamaba "Turnos Claypole" y su ID era
`com.turnosclaypole.turnos_claypole`. Ahora el ID es
`com.wrctech.farmaciasdeturno`. Para Firebase es **otra app Android dentro del
mismo proyecto** `turnos-claypole`, así que hay que volver a correr:

```bash
flutterfire configure
```

- Si pregunta si querés **reusar** los valores de `firebase.json`: contestá
  **no** (`n`). Si no, se queda con el ID viejo.
- Elegí el proyecto `turnos-claypole` y solo **android**.
- Va a decir que la app `com.wrctech.farmaciasdeturno` no está registrada y la
  registra sola.
- Si pregunta si querés sobrescribir archivos: **yes**.

**No edites a mano** `lib/firebase_options.dart` ni
`android/app/google-services.json`: los arma este comando. Los datos
(farmacias y turnos) no se tocan: están en el proyecto, no en la app.

La app vieja (la de "Turnos Claypole") queda instalada en el celular como otra
app distinta: desinstalala para no confundirte.

## 5. Crear el usuario administrador y publicar las reglas

### Crear el admin

1. Firebase Console > **Authentication** > **Users** > **Agregar usuario**.
2. Poné tu email y una contraseña fuerte. Hay **un solo** administrador.
3. En la lista vas a ver la columna **UID del usuario** (algo como
   `kX3f9...`). Copialo.

### Poner el UID en las reglas

Abrí `firestore.rules` y `storage.rules` con cualquier editor (el Bloc de
notas sirve) y reemplazá `PEGAR_UID_DEL_ADMIN` por el UID que copiaste, en los
dos archivos.

### Publicar las reglas

```bash
firebase use --add
```

(elegí `turnos-claypole` y ponele de alias `default`)

```bash
firebase deploy --only firestore:rules,storage
```

Las reglas dicen: cualquiera puede **leer** farmacias, turnos y configuración;
solo el admin puede **escribir**. Para las fotos: lectura pública, escritura
solo del admin, solo imágenes y de menos de 2 MB.

## 6. Probar en el celular por USB

1. En el celular: **Ajustes > Acerca del teléfono** y tocá 7 veces
   **Número de compilación**. Se activan las "Opciones de desarrollador".
2. **Ajustes > Sistema > Opciones de desarrollador** > activá
   **Depuración por USB**.
3. Conectá el celular por USB y aceptá el cartel "¿Permitir depuración USB?".
4. Fijate que Flutter lo vea:

   ```bash
   flutter devices
   ```

5. Corré la app:

   ```bash
   flutter run
   ```

   La primera vez tarda varios minutos. Con la app abierta, en la consola
   podés apretar `r` para recargar cambios y `q` para salir.

> Si Windows no reconoce el celular, instalá el driver USB del fabricante
> (Samsung, Motorola, etc.) o probá otro cable (algunos solo cargan).

## 7. Cargar datos

### Entrar al panel de administrador

En la pantalla **Hoy**, **mantené presionado** el título "Farmacias de Turno"
(arriba a la izquierda). Se abre el login. Entrá con el email y la contraseña
del paso 5.

### Localidades

La app sirve para varias localidades de Almirante Brown. Arriba del panel hay
un **selector de localidad**: todo lo que ves y editás (farmacias, cambiar
turno, cargar mes) es de esa localidad.

Para sumar una localidad: menú de tres puntos > **Localidades** > **Agregar**.
Poné el nombre (por ejemplo "Burzaco"), el orden en que aparece en la lista y
si está **activa**. Dejala inactiva mientras cargás sus farmacias y turnos;
cuando esté lista, activala y ya aparece en la app.

Con una sola localidad activa, la app la elige sola. Con dos o más, la primera
vez pregunta "¿Dónde estás?", y después se cambia tocando el nombre de la
localidad en la pantalla Hoy.

### Datos de ejemplo (para probar)

En el panel, menú de tres puntos > **Cargar datos de ejemplo**. Crea la
"Localidad de ejemplo" (**inactiva**: el público no la ve) con "Farmacia
Ejemplo 1", "2" y "3" (direcciones inventadas) y turnos rotativos para este
mes y el siguiente. Los domingos hay dos farmacias de turno, para probar ese
caso. **No toca** las localidades ni los turnos reales.

Para verla en la app, activala un rato desde **Localidades** y elegila en la
pantalla Hoy. Después volvé a desactivarla.

### Farmacias reales

Panel > **+ Agregar**:

- **Nombre, localidad, dirección, teléfono.** La localidad es obligatoria:
  sin ella la farmacia no aparece en la app.
- **WhatsApp** (solo se muestra con plan destacado): con código de país y
  sin espacios, por ejemplo `5491123456789`.
- **Latitud y longitud**: en Google Maps, mantené presionado sobre la
  farmacia; arriba aparecen dos números (por ejemplo `-34.80123, -58.33456`).
  Tocalos para copiarlos y pegalos juntos en "Latitud": la app los separa
  sola. Si no las cargás, la app oculta el mapa y "Cómo llegar" busca por
  dirección.
- **Plan destacado**: activalo para las farmacias que pagan. Recién ahí se
  muestran la foto, el sello, los servicios y el WhatsApp.
- **Foto del frente**: "Sacar foto" o "Galería". Se achica sola a 1280 px.
- **Servicios**: escribí uno (ej. "Vacunación") y tocá **+**.
- **Horario de atención**: un renglón por día, por ejemplo `08:30-20:30`, o
  cortado `08:30-13:00, 16:30-20:30`. Vacío = cerrado ese día. Cargá el lunes
  y tocá **Copiar el lunes de martes a viernes**. Con el horario cargado, la
  pantalla **Farmacias cerca mío** muestra si cada farmacia está abierta o
  cerrada. Si lo dejás todo vacío, aparece como "Horario sin cargar".
- **Guardar cambios.**

### Farmacias cerca mío

En la pantalla Hoy, el ícono **Cerca mío** (al lado de la localidad) abre la
lista de **todas** las farmacias cargadas, de todas las localidades, ordenadas
de la más cercana a la más lejana. Primero aparecen las abiertas. El
interruptor **Solo abiertas ahora** deja solo las que están abiertas según su
horario (y la de turno): para que sirva, cargá el horario de cada farmacia.

### Turnos

- **Cargar mes**: elegí el mes con las flechas, tocá cada día y marcá la
  farmacia (o las farmacias, si ese día hay más de una) según el calendario
  oficial. Al final, **Guardar mes**.
- **Cambiar turno** (para cambios de último momento): elegí el día (por
  defecto, el vigente), marcá una o más farmacias y, si querés, editá el aviso
  que se muestra arriba ("Cambio de turno: hoy atiende Farmacia X"). Tocá
  **Confirmar cambio**. Los celulares lo ven al instante.

### Hora de cambio del turno

El turno cambia a las **08:00** y dura 24 horas. La app usa siempre la hora
de Argentina, aunque el celular tenga otra zona horaria configurada.

La hora se puede cambiar sin tocar el código: en Firebase Console >
Firestore > colección `config` > documento `general` > campo `horaCambio`
(texto, formato `"08:00"`). Si ese documento no existe, la app usa 08:00.

> Las versiones anteriores de "Cargar datos de ejemplo" guardaban `"08:30"`
> en ese campo. Si los usaste, cambialo a `"08:00"` o borrá el documento.

### Cómo se guarda todo en Firestore

```
localidades/{id}                       nombre, orden, activa
localidades/{id}/turnos/{yyyy-MM-dd}   farmaciaIds[], aviso  (ID = día en que EMPIEZA)
farmacias/{id}                         localidadId, nombre, direccion, telefono,
                                       whatsapp, lat, lng, destacada, fotoUrl,
                                       servicios[], horario
config/general                         horaCambio: "08:00"   (para todas)
turnos/{yyyy-MM-dd}                    VIEJA: solo para la migración
```

## 8. Generar el .aab firmado para Google Play

Google Play pide un archivo `.aab` firmado con **tu** clave. Esa clave es
única: **si la perdés no vas a poder actualizar la app nunca más**. Guardala
en un pendrive y en tu nube, junto con las contraseñas.

### 8.1 Crear la clave (una sola vez)

`keytool` viene con Android Studio. En el **Símbolo del sistema (cmd)**:

```bash
"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore %USERPROFILE%\farmaciasdeturno.jks -keyalg RSA -keysize 2048 -validity 10000 -alias farmacias
```

Te va a pedir una contraseña y algunos datos (nombre, ciudad). Queda el
archivo `farmaciasdeturno.jks` en tu carpeta de usuario (`C:\Users\TuUsuario`).

> La app usa **Firma de apps de Google Play**: Google guarda la clave
> definitiva y esta es tu **clave de subida**. Si algún día la perdés, se
> puede pedir a Google que la cambie (Play Console > Prueba y lanzamiento >
> Configuración > Integridad de la app), pero tarda días: guardala bien.

### 8.2 Decirle al proyecto dónde está la clave

Creá el archivo `android\key.properties` (dentro de la carpeta `android` del
proyecto) con este contenido, cambiando los datos:

```
storePassword=LA_CONTRASEÑA_QUE_PUSISTE
keyPassword=LA_CONTRASEÑA_QUE_PUSISTE
keyAlias=farmacias
storeFile=C:/Users/TuUsuario/farmaciasdeturno.jks
```

(Usá barras `/` en la ruta, no `\`.)

`key.properties` y los `.jks` ya están en `.gitignore`: **no se suben** al
repositorio. Nunca los compartas.

### 8.3 Subir la versión y compilar

Cada vez que publiques una actualización, aumentá la versión en
`pubspec.yaml`, por ejemplo de `version: 1.0.0+1` a `version: 1.0.1+2` (el
número después del `+` siempre tiene que subir).

```bash
flutter build appbundle --release
```

El archivo queda en `build\app\outputs\bundle\release\app-release.aab`. Ese
es el que se sube en Google Play Console (https://play.google.com/console).

Para comprobar que quedó firmado con tu clave (y no con la de prueba):

```bash
"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -J-Duser.language=en -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```

En `Owner:` tienen que aparecer tus datos. Si dice `CN=Android Debug`, no
encontró `android\key.properties`. (El `-J-Duser.language=en` evita un error
de `keytool` en español.)

> En Play Console completá también la política de privacidad (la app usa la
> ubicación solo en el teléfono para calcular la distancia; no la guarda ni
> la envía).

### 8.4 Íconos

- **Ícono de la app en el celular:** ya está en
  `android\app\src\main\res\mipmap-*` (ícono adaptable: cada celular le
  aplica su forma; en Android 13+ también tiene versión monocromo).
- **Para Google Play:** ícono de 512×512 y gráfico destacado de 1024×500.
- Todos salen de `herramientas\iconos\generar.py`. Para cambiar colores o el
  diseño, editá ese archivo y volvé a correrlo (necesita Python con Pillow).

## 9. Cómo está organizado el código

```
lib/
  main.dart               arranque, Firebase y caché sin internet
  models.dart             Farmacia, Localidad, Turno (farmaciaIds) y fechas en español
  preferencias.dart       lo que se guarda en el celular (localidad, última sincronización)
  compartir.dart          texto para compartir y enlaces de Google Maps / WhatsApp
  horario.dart, cercania.dart  horario de atención y orden por distancia
  turno_logic.dart        ÚNICO lugar que decide qué turno es "hoy" (cambio 08:00, hora de Argentina)
  datos.dart              datos en tiempo real compartidos por las pantallas
  repo.dart               Firestore/Storage, migración a localidades, datos de ejemplo
  ubicacion.dart          ubicación del usuario (opcional) y distancias
  acciones.dart           llamar, compartir, WhatsApp, abrir Google Maps
  theme.dart, widgets.dart colores y piezas visuales reutilizables
  screens/                Hoy, Mapa/Detalle, Calendario, Cerca mío, ¿Dónde estás?
  admin/                  login, panel, localidades, editar farmacia, cambiar turno, cargar mes
test/turno_logic_test.dart pruebas de la regla del turno (07:59, 08:00, 23:59, mes y año)
test/cuenta_regresiva_y_compartir_test.dart  reloj, hora de Argentina y mensaje de WhatsApp
test/pantalla_hoy_test.dart  pantalla Hoy: el reloj avanza y cambia de turno solo
test/localidades_test.dart   farmaciaIds (y el campo viejo), migración, localidades
test/sin_conexion_test.dart  sin internet, primera apertura, cuenta de solo lectura
firestore.rules, storage.rules, firebase.json
```

Antes de dar algo por terminado:

```bash
flutter analyze
```

```bash
flutter test
```

**Regla del turno:** el turno dura 24 h y cambia a la `horaCambio` (08:00),
no a medianoche. Antes de las 08:00 sigue de turno la farmacia del día
anterior. Está en `lib/turno_logic.dart` y probado en
`test/turno_logic_test.dart`.

El mapa usa OpenStreetMap (no necesita clave). Su política pide no hacer un
uso masivo de sus servidores; para una app local alcanza. Si algún día crece
mucho, conviene pasar a un proveedor de mapas con plan propio.

## 10. Problemas comunes

| Problema | Qué hacer |
|---|---|
| "Falta configurar Firebase" | Corré `flutterfire configure` (paso 4). |
| En el panel, al guardar: "Cuenta de solo lectura" | Entraste con un usuario que no es el admin (por ejemplo, el de revisión), o el UID en `firestore.rules` / `storage.rules` no coincide con el del admin, o no publicaste las reglas (paso 5). |
| "Todavía no hay localidades cargadas" | Falta migrar (ver "Pasar a la versión 1.0") o no hay ninguna localidad **activa** (panel > menú > Localidades). |
| "Todavía no está cargado el turno de hoy" | Falta el documento `localidades/{localidad}/turnos/AAAA-MM-DD` de hoy (o de ayer si son antes de las 8:00). Cargalo desde "Cargar mes". |
| No aparece una farmacia | Revisá que tenga **localidad** (en el panel figura en "Farmacias sin localidad"). |
| No aparece la distancia | El usuario no dio permiso de ubicación o tiene el GPS apagado. La app funciona igual. |
| El mapa queda gris | Sin internet, o la farmacia no tiene coordenadas. |
| `flutter devices` no muestra el celular | Revisá "Depuración por USB", aceptá el cartel en el teléfono, probá otro cable. |
| Error de Gradle al compilar | Corré `flutter clean` y después `flutter pub get`, y volvé a intentar. |

## 11. Sin internet

La app guarda en el celular lo que descarga (caché de Firestore sin límite):

- Al abrirla y al cambiar de localidad descarga **el mes actual y el
  siguiente completos** de la localidad elegida y **todas las farmacias**.
  Así funcionan sin internet aunque nunca se haya abierto el Calendario.
- Cuando no hay conexión, arriba aparece **"Sin conexión · datos guardados el
  02/12/2026 21:30"** con la fecha y hora de la última vez que bajó datos del
  servidor.
- **Llamar** y **Compartir** siguen funcionando. El mapa no se muestra (sus
  imágenes vienen de internet): en su lugar aparece la dirección.
- La primera vez hace falta internet: si se abre sin conexión y sin nada
  guardado, la app dice "Necesitás internet la primera vez para descargar los
  turnos", con un botón **Reintentar**.

## 12. Cuenta de revisión para Google Play

Google revisa la app antes de publicarla y pide una cuenta para entrar a las
partes con login (el panel). Hay que darle una cuenta que **pueda mirar pero
no cambiar nada**:

1. Firebase Console > **Authentication** > **Users** > **Agregar usuario**.
2. Email: por ejemplo `revisor@tudominio.com` (puede ser un mail inventado:
   Firebase no lo verifica). Contraseña: una nueva, que no uses en otro lado.
3. **No** pongas su UID en `firestore.rules` ni en `storage.rules`. Así entra
   al panel y ve todo, pero las reglas no lo dejan guardar. Si intenta
   guardar, la app muestra "Cuenta de solo lectura: no tiene permisos para
   modificar datos".
4. En Google Play Console > tu app > **Contenido de la app** > **Acceso a la
   app**, elegí "Toda la funcionalidad o parte de ella está restringida" y
   cargá ese email y contraseña, con esta instrucción:

   > El panel de administración está oculto. En la pantalla de inicio,
   > mantené presionado el título "Farmacias de Turno" durante un segundo
   > para abrir el inicio de sesión. Esta cuenta es de solo lectura.

Cuando termine la revisión podés dejarla (no puede modificar nada) o
deshabilitarla desde Authentication.

## 13. Panel web (usar el panel desde la PC)

El panel de administrador también funciona en el **navegador**: es el mismo
código, compilado para web (`lib/main_panel.dart`) y publicado gratis en
**Firebase Hosting**. Queda en:

```
https://turnos-claypole.web.app
```

Entrás con el mismo mail y contraseña de admin, y ves y editás lo mismo que en
el celular: farmacias, cambiar turno, cargar mes, localidades y el **mapa de
farmacias**. Aunque cualquiera pueda abrir la página, **solo tu usuario puede
guardar**: lo controlan las mismas reglas de Firestore. La página no aparece
en Google (tiene `noindex`).

### Publicarlo la primera vez

En la carpeta del proyecto (Símbolo del sistema):

1. Bajá lo último:

```bash
git pull
```

```bash
flutter pub get
```

2. Registrá la **web** en Firebase. Contestá **no** a "reusar los valores de
   firebase.json", elegí `turnos-claypole` y marcá **android** y **web** (con
   la barra espaciadora):

```bash
flutterfire configure
```

3. Compilá el panel para web:

```bash
flutter build web -t lib/main_panel.dart --release --no-web-resources-cdn
```

(`--no-web-resources-cdn` incluye el motor gráfico de Flutter en la página,
así no depende de un servidor externo.)

4. Publicalo:

```bash
firebase deploy --only hosting --project turnos-claypole
```

Al final muestra la dirección (`Hosting URL: https://turnos-claypole.web.app`).
Abrila, entrá con tu usuario y listo. Guardala en favoritos.

### Cuando cambie el panel

Cada vez que actualicemos el código del panel, repetí los pasos **3 y 4**. La
web se actualiza al instante, **sin pasar por Google Play**.

### Mapa de farmacias

En el panel (celular o web): botón **Mapa de farmacias y turnos** o menú >
**Mapa de farmacias**. Muestra las farmacias de la localidad elegida:

- **Sin día elegido:** cada pin tiene el número de turnos de ese mes.
- **Tocando un día:** las de turno ese día en verde con la cruz; el resto en
  gris.
- **Lista:** los días de turno de cada farmacia, cuántos días del mes faltan
  cargar y cuáles no tienen coordenadas (no figuran en el mapa).
- En la PC, mapa y lista quedan lado a lado.

### Instalarlo como programa en la PC

Con el panel web abierto en **Chrome** o **Edge**, tocá el ícono **Instalar**
en la barra de direcciones (o menú ⋮ > **Instalar Panel Farmacias**). Queda un
ícono en el escritorio y se abre en su propia ventana, como cualquier programa.
Se actualiza solo cada vez que publicás cambios.

## 14. Gestión comercial: estados y agenda de visitas

En el panel (celular o web): botón **Gestión comercial: estados y visitas** o
menú > **Gestión comercial**. Es para tu trabajo de venta con las farmacias de
la localidad elegida. **Es privada**: solo tu usuario la puede leer (ni el
público ni la cuenta de revisión).

- **Agenda de visitas:** las **atrasadas** (en rojo), las de **hoy** y las de
  **esta semana**.
- **Estados:** cuántas farmacias hay en cada uno, con filtro: Sin visitar,
  Cartel pegado, Interesada, Destacada (mes gratis), Destacada (paga) y No le
  interesa.
- **Ficha de cada farmacia** (tocándola): estado, contacto (nombre y teléfono,
  con botón para llamar), **próxima visita** (con atajos "Mañana", "En 3 días",
  "En una semana") y **Guardar ficha**.
- **Registrar visita:** fecha, qué pasó, cómo quedó y cuándo volver. Queda en
  el **historial** de la farmacia y actualiza la agenda.

**Importante:** la primera vez hay que publicar las reglas nuevas, que son las
que la hacen privada:

```bash
firebase deploy --only firestore:rules --project turnos-claypole
```

Se guarda en Firestore en `gestion/{farmacia}` y `gestion/{farmacia}/visitas`.
