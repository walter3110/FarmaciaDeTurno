# Farmacias de Turno Alte. Brown – App de farmacias de turno

Marca: **WRC Tech**. ID del paquete: `com.wrctech.farmaciasdeturno`. Nombre corto bajo el ícono: "Farmacias de Turno". Nombre completo (`MaterialApp.title`): "Farmacias de Turno Alte. Brown". Nombre en Google Play por ahora: "Farmacias de Turno Claypole" (solo Claypole cargado); al sumar localidades se cambia en la ficha. La política de privacidad (`docs/privacidad.html`), el gráfico destacado y el cartel usan el mismo nombre que la ficha.

Instrucciones para el agente de código. Leé todo antes de empezar.

## Qué es

App Android gratuita (Flutter) para que los vecinos de **Almirante Brown (Buenos Aires)** vean qué farmacia está de turno hoy en su localidad (Claypole, Burzaco, Adrogué, Longchamps, Rafael Calzada, etc.), dónde queda y cómo llegar. El negocio es un **plan destacado** pago para las farmacias (foto del frente, sello "Destacada", servicios y botón de WhatsApp). Incluye un **panel de administrador** dentro de la misma app para que el dueño cargue fotos y cambie turnos desde el celular.

- Idioma de toda la interfaz: español rioplatense.
- Desarrollador en **Windows**, con Android Studio y un celular Android por USB.
- Primero Android. Más adelante, quizás iOS (por eso Flutter).
- Cuando la app esté terminada se publicará en Google Play.

## Stack

- **Flutter** (Dart, null safety, Material 3).
- **Firebase**: Firestore (datos), Storage (fotos), Auth (login del admin con email y contraseña). Configurar con `flutterfire configure`.
- **Mapa:** `flutter_map` + `latlong2` con tiles de OpenStreetMap (no requiere API key). Definir `userAgentPackageName` con el applicationId.
- `url_launcher` (llamar, WhatsApp, abrir navegación en Google Maps), `share_plus` (compartir el turno; si falla, `https://wa.me/?text=...`), `shared_preferences` (localidad elegida y última sincronización), `geolocator` (distancia al usuario; la app debe funcionar igual si niega el permiso), `image_picker` (foto del frente en el admin).
- Agregar dependencias con `flutter pub add` para obtener versiones actuales y compatibles.
- Evitar `intl` para fechas: ya hay helpers propios en `lib/models.dart`.

## Lo que ya existe

- `lib/models.dart`: clases `Farmacia` y `Turno` (con `fromDoc`/`toMap`) y helpers de fechas en español (`idDeFecha`, `fechaDesdeId`, `diaCorto`, `fechaLarga`, `mesAnio`). Usalo y ajustalo si hace falta.
- El proyecto Flutter ya existe. El paquete Dart se sigue llamando `turnos_claypole` (los imports usan `package:turnos_claypole/...`); el ID de Android es `com.wrctech.farmaciasdeturno`.

## Modelo de datos (Firestore)

```
localidades/{localidadId}          // ej. "claypole", "burzaco"
  nombre: string                   // "Claypole"
  orden: number                    // para ordenar la lista
  activa: bool                     // solo las activas se muestran al público

localidades/{localidadId}/turnos/{yyyy-MM-dd}   // ID = fecha en que EMPIEZA el turno
  farmaciaIds: string[]            // una o más farmacias de turno ese día
  aviso: string                    // opcional, ej. "Cambio de turno: hoy atiende Farmacia X"
  // Al leer, aceptar también el campo viejo farmaciaId (string) como lista de uno.

farmacias/{id}
  localidadId: string     // obligatorio en el panel
  nombre: string
  direccion: string
  telefono: string
  whatsapp: string        // solo se muestra con plan destacado
  lat: number | null
  lng: number | null
  destacada: bool         // plan pago
  fotoUrl: string | null  // URL de Firebase Storage
  servicios: string[]     // ej. "Vacunación", "Obras sociales", "Perfumería"
  horario: map            // opcional. { lun: "08:30-13:00, 16:30-20:30", ..., dom: "" }
                          // "" = cerrado ese día; sin el campo = horario sin cargar

config/general
  horaCambio: "08:00"     // global: hora en que cambia el turno (hora de Argentina)

turnos/{yyyy-MM-dd}       // VIEJA (antes de las localidades): solo lectura, la usa la migración
  farmaciaId: string
  aviso: string
```

- La consulta de turnos por rango de `documentId` (fecha) sigue igual, pero dentro de la subcolección de la localidad.
- **Migración** (panel > "Migrar datos a localidades", visible solo si existe la colección vieja `turnos` y no existe `localidades/claypole`): crea `localidades/claypole`, pone `localidadId: "claypole"` a las farmacias sin localidad y copia cada `turnos/{fecha}` a `localidades/claypole/turnos/{fecha}` con `farmaciaIds: [farmaciaId]`. **No borra** la colección vieja: el admin la borra a mano después de verificar.
- "Cargar datos de ejemplo" escribe en `localidades/ejemplo` (inactiva), nunca en una localidad real.
- La localidad elegida por el público se guarda en el celular (`shared_preferences`).

Los turnos se cargan **mes a mes** (vienen así del calendario oficial).

## Regla clave: qué turno es "hoy"

El turno dura 24 h y cambia a la `horaCambio` (por defecto 08:00, hora de Argentina UTC-3), **no a medianoche**. Si ahora es antes de las 08:00, la farmacia de turno es la del documento del **día anterior**. Esta lógica tiene que estar en un solo lugar y tener tests unitarios (casos: 07:59, 08:00, 23:59, cambio de mes y de año).

## Pantallas públicas (barra inferior: Hoy · Mapa · Calendario)

Estilo (paleta verde claro, en `lib/theme.dart`): fondo verde menta `#F1F8F5`, verde agua `#DCF1E9` para chips y elementos secundarios, verde `#1A6E59` para botones, verde petróleo `#0F4C45` para títulos, texto `#17312C`, secundario `#546A63`, bordes sutiles `#D5E8E1`, tarjetas blancas con bordes redondeados (16–20 px), tipografía Inter o la del sistema. Botones de al menos 48 px de alto. Nada de emojis.

1. **Hoy (inicio)**
   - Encabezado verde con cruz de farmacia, "Farmacias de Turno", la fecha larga ("Jueves 12 de noviembre") y el título "Farmacia de turno hoy".
   - Debajo del título, la localidad elegida ("Claypole ▾"): un toque abre la lista para cambiarla. Al lado, el ícono "Cerca mío" (abre "Farmacias cerca mío"); si no entran en una línea, el ícono pasa abajo.
   - Primera apertura: si hay más de una localidad activa, pantalla "¿Dónde estás?" con la lista; si hay una sola, se elige sola.
   - Tarjeta principal (una por farmacia si hay varias ese día, ordenadas por distancia si hay ubicación) superpuesta al encabezado: foto del frente (**solo si `destacada` y hay `fotoUrl`**), chip "De turno · 24 horas", nombre, dirección, "De turno hasta mañana 8:00 h · a X km" (la distancia solo si hay ubicación), botones "Cómo llegar" (primario) y "Llamar", y debajo el aviso "Te recomendamos llamar antes para confirmar que esté abierta." (no se promete que esté abierta: los datos son orientativos).
   - Si el turno tiene `aviso`, mostrarlo en un banner llamativo arriba de la tarjeta.
   - Reloj "EL TURNO TERMINA EN" (horas, minutos, segundos) que se actualiza cada segundo, con la fecha y hora de finalización. Al llegar a cero pasa solo al turno siguiente.
   - Botón "Compartir" en cada tarjeta (ver "Compartir" más abajo). No comparte farmacias de ejemplo.
   - Botón "Farmacias cerca mío" (ver abajo), además del ícono del encabezado.
   - Lista "Próximos turnos" con los 2–3 días siguientes (día corto, número, farmacias, direcciones).
   - "Cómo llegar" sin coordenadas busca `'${direccion}, ${localidad.nombre}, Almirante Brown, Buenos Aires'`.
   - Mantener presionado el título "Farmacias de Turno" abre el **login de administrador** (acceso oculto).
2. **Mapa / Detalle**
   - Mapa a pantalla completa con un pin por cada farmacia de turno (cruz blanca sobre pin verde, etiqueta "De turno") y el punto azul del usuario si dio permiso.
   - Hoja inferior: foto del frente (si es destacada), chips "De turno ahora" y "Destacada", nombre, distancia, filas con dirección, horario del turno y teléfono, chips de servicios (si es destacada), botones "Ir ahora" (abre navegación en Google Maps), "Llamar" y "WhatsApp" (este último solo si es destacada), el mismo aviso de llamar antes y el botón "Compartir" del día.
3. **Farmacias cerca mío** (desde el ícono "Cerca mío" o el botón en Hoy; para usar a cualquier hora)
   - **Todas** las farmacias cargadas (de todas las localidades, no solo la de turno) ordenadas por distancia al usuario: primero las abiertas, después el resto. Las que no tienen coordenadas van al final.
   - Estado según el `horario`: "Abierta · cierra 20:30", "Cerrada · abre mañana 08:30", "Horario sin cargar". La de turno figura siempre "DE TURNO · 24 horas".
   - Interruptor "Solo abiertas ahora" (**apagado** por defecto: si las farmacias no tienen horario cargado, encendido dejaría solo la de turno) y aviso de que los horarios son orientativos (llamar antes).
   - Sin ubicación: explicar por qué (GPS apagado, permiso negado o bloqueado) con un botón para resolverlo.
4. **Calendario**
   - Título "Calendario", mes y año, flechas para mes anterior y siguiente.
   - Tira de días seleccionables y lista de turnos del mes (día, farmacia, dirección, "8:00 a 8:00 h"); el turno vigente marcado con "HOY".
   - Tocar un turno abre su detalle (con todas las farmacias de ese día y el botón "Compartir" con el texto de ese día).

**Compartir** (`lib/compartir.dart`, `compartirTurno` en `lib/acciones.dart`): usa `share_plus` para que el usuario elija WhatsApp u otra app; si falla, abre `https://wa.me/?text=...`. Texto (se omiten las líneas vacías; con varias farmacias, la línea 🕗 va una vez y se listan todas):

```
💊 Farmacia de turno en {Localidad} — {fecha larga}
{Nombre}
📍 {Dirección}
📞 {Teléfono}
🕗 De turno hasta {mañana/hoy} {hora} h      (otro día: "hasta el viernes 25 de diciembre a las 8:00 h")
Cómo llegar: https://www.google.com/maps/dir/?api=1&destination={lat,lng o dirección codificada}

Enviado desde Farmacias de Turno Alte. Brown
```

Los emojis van solo en el texto compartido, nunca en las pantallas.

Estados vacíos y de error en todas las pantallas: sin conexión, sin turno cargado para hoy ("Todavía no está cargado el turno de hoy"), farmacia sin coordenadas (ocultar el mapa y dejar "Cómo llegar" buscando por dirección).

## Sin internet

- Al iniciar: `FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true, cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED)` (en `main.dart`, antes de cualquier uso de Firestore).
- `DatosApp` escucha **el mes actual y el siguiente completos** (más el día anterior) de la localidad elegida y todas las farmacias, así quedan en la caché.
- Fecha y hora de la última sincronización con el servidor (`isFromCache == false`) guardada en `shared_preferences`.
- Datos de la caché: banner discreto arriba "Sin conexión · datos guardados el {fecha} {hora}". Llamar y Compartir siguen funcionando; el detalle no muestra el mapa (los tiles no cargan) sino la dirección.
- Primera apertura sin internet y sin caché: "Necesitás internet la primera vez para descargar los turnos" con botón Reintentar.

## Panel de administrador

Tono oscuro (`#1E2A25` en encabezados) para diferenciarlo de la app pública. Requiere login con Firebase Auth (email y contraseña). Un solo usuario admin, creado a mano desde la consola de Firebase.

0. **Selector de localidad** arriba del panel: todo lo que se ve y se edita (turnos, cambiar turno, cargar mes) es de esa localidad. Menú > "Localidades": crear o editar (nombre, orden, activa).
1. **Panel:** tarjeta "De turno hoy" con botón "Cambiar turno"; lista de farmacias con miniatura y una etiqueta "Destacada" o "Básico"; botón "+ Agregar"; botón para cerrar sesión.
2. **Editar farmacia:** campo obligatorio "Localidad"; foto del frente con "Sacar foto" y "Galería" (comprimir a ~1280 px de ancho antes de subir a `farmacias/{id}/frente.jpg` en Storage); interruptor "Plan destacado"; campos nombre, dirección, teléfono, WhatsApp, latitud y longitud (con ayuda: "En Google Maps, mantené presionado el lugar y copiá las coordenadas"), servicios como chips editables; horario de atención por día (vacío = cerrado; todo vacío = sin cargar) con "Copiar el lunes de martes a viernes"; "Guardar cambios".
3. **Cambiar turno:** elegir día (por defecto el turno vigente), ver quién estaba, elegir **una o más** farmacias que lo reemplazan, aviso opcional prellenado ("Cambio de turno: hoy atiende Farmacia X"), "Confirmar cambio" y mensaje de éxito "Turno actualizado en la app".
4. **Cargar mes:** pantalla para asignar **una o más** farmacias a cada día de un mes de una sola vez (los turnos llegan mes a mes).
5. **Mapa de farmacias** (botón en el panel y menú; `lib/admin/mapa_farmacias_screen.dart`): farmacias de la localidad en el mapa. Sin día elegido, cada pin muestra cuántos turnos tiene en el mes; tocando un día, las de turno en verde con la cruz y el resto en gris. Lista con los días de turno de cada farmacia, días del mes sin turno cargado y farmacias sin coordenadas. En pantalla ancha, mapa y lista lado a lado. La cuenta de turnos está en `lib/resumen_turnos.dart` (con tests).

6. **Gestión comercial** (botón en el panel y menú; `lib/admin/gestion_screen.dart`, lógica en `lib/gestion.dart` con tests): privada (solo admin). Agenda de visitas (atrasadas, hoy, esta semana), estados con filtro (`EstadoComercial`: Sin visitar, Cartel pegado, Interesada, Destacada mes gratis, Destacada paga, No le interesa; los ids guardados no se cambian) y lista de farmacias de la localidad. Ficha por farmacia: estado, contacto (nombre, teléfono con botón llamar), próxima visita, "Registrar visita" (fecha, nota, cómo quedó, cuándo volver) e historial. Firestore: `gestion/{farmaciaId}` (estado, contactoNombre, contactoTelefono, proximaVisita y ultimaVisita como "yyyy-MM-dd" o "") y `gestion/{farmaciaId}/visitas/{auto}` (fecha, nota, estado, creada). Las farmacias sin ficha cuentan como "Sin visitar". Próximo paso previsto: cobros (precio, vencimiento, pagado).

**Panel web** (`lib/main_panel.dart`): el mismo panel para usar desde la PC, compilado con `flutter build web -t lib/main_panel.dart --release --no-web-resources-cdn` y publicado en Firebase Hosting (`firebase.json` > `hosting`, carpeta `build/web`, dirección `https://turnos-claypole.web.app`). Arranca en el login si no hay sesión y en el panel si la hay (`LoginScreen(alIngresar: ...)`, `PanelScreen(esInicio: true)`: al cerrar sesión no hace `pop`). Las pantallas del panel usan `AnchoAdmin` para no estirarse en pantallas anchas (salvo el mapa). `web/index.html` tiene `noindex`. Los íconos de `web/` salen de `herramientas/iconos/iconos_web.py`.

## Seguridad

- Reglas de Firestore: lectura pública de `localidades/**`, `farmacias` y `config` (y de la colección vieja `turnos`, solo lectura, hasta que se borre); escritura solo para el admin; el ID de cada turno tiene que ser una fecha `yyyy-MM-dd` (verificar por UID o por custom claim `admin == true`).
- `gestion/**` (gestión comercial: contactos, notas, visitas): lectura y escritura **solo admin**. Nunca hacerla pública.
- Cuenta de revisión para Google Play: un usuario de Auth que no es admin. Puede ver el panel, pero si intenta guardar se muestra "Cuenta de solo lectura: no tiene permisos para modificar datos" (no un error técnico).
- Reglas de Storage: lectura pública de `farmacias/**`; escritura solo admin, solo imágenes, máximo 2 MB.
- Incluir `firestore.rules` y `storage.rules` en el repo.
- No subir al repo claves ni el archivo de firma (`.jks`, `key.properties`). Agregarlos al `.gitignore`.

## Android

- Permisos: `INTERNET`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, `CAMERA` (si `image_picker` lo necesita).
- Bloque `<queries>` en el manifest para los intents `tel:`, `https:` y `geo:` (requisito de Android 11+ para `url_launcher`).
- Nombre visible bajo el ícono (`android:label`): "Farmacias de Turno".
- Preparado para generar un `.aab` firmado para Play Store (documentar los pasos de firma en el README).

## Entregables

1. Proyecto Flutter que compila y corre en Android (`flutter run`).
2. Todas las pantallas de arriba, conectadas a Firestore en tiempo real (streams).
3. Tests unitarios de la lógica del turno vigente.
4. `firestore.rules`, `storage.rules`.
5. Un script o pantalla para cargar datos de ejemplo claramente ficticios ("Farmacia Ejemplo 1") para probar.
6. `README.md` **en español y para principiante en Windows**: instalar dependencias, `flutterfire configure`, crear el usuario admin, cargar las farmacias reales, probar en el celular por USB y generar el `.aab`.

## Cómo trabajar

- Avanzá por etapas y verificá que compile al final de cada una: (1) proyecto, Firebase y modelo; (2) pantallas públicas; (3) panel admin; (4) reglas, tests y README.
- Corré `flutter analyze` y `flutter test` antes de dar algo por terminado.
- No inventes datos reales de farmacias: los carga el dueño.
