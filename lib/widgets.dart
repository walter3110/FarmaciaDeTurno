import 'package:material_ui/material_ui.dart';

import 'datos.dart';
import 'models.dart';
import 'theme.dart';

/// Cruz de farmacia dibujada (sin emojis ni imágenes).
class CruzFarmacia extends StatelessWidget {
  const CruzFarmacia({super.key, this.tamano = 24, this.color = Colors.white});

  final double tamano;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final grosor = tamano * 0.34;
    final r = BorderRadius.circular(grosor * 0.25);
    return SizedBox(
      width: tamano,
      height: tamano,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: grosor,
            height: tamano,
            decoration: BoxDecoration(color: color, borderRadius: r),
          ),
          Container(
            width: tamano,
            height: grosor,
            decoration: BoxDecoration(color: color, borderRadius: r),
          ),
        ],
      ),
    );
  }
}

/// Mensaje centrado para estados vacíos y de error.
class EstadoMensaje extends StatelessWidget {
  const EstadoMensaje({
    super.key,
    required this.icono,
    required this.titulo,
    this.texto,
    this.accion,
    this.textoAccion,
  });

  final IconData icono;
  final String titulo;
  final String? texto;
  final VoidCallback? accion;
  final String? textoAccion;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: AppColors.secundario),
            const SizedBox(height: 14),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (texto != null) ...[
              const SizedBox(height: 8),
              Text(
                texto!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.secundario),
              ),
            ],
            if (accion != null) ...[
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: accion,
                child: Text(textoAccion ?? 'Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tarjeta blanca con bordes redondeados.
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.borde),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }
}

/// Chip chico de estado ("De turno", "Destacada", "HOY").
class ChipEstado extends StatelessWidget {
  const ChipEstado({
    super.key,
    required this.texto,
    this.fondo = AppColors.verdeClaro,
    this.color = AppColors.verde,
    this.icono,
    this.punto = false,
  });

  const ChipEstado.deTurno({super.key, this.texto = 'De turno · 24 horas'})
    : fondo = AppColors.verdeClaro,
      color = AppColors.verde,
      icono = null,
      punto = true;

  const ChipEstado.destacada({super.key})
    : texto = 'Destacada',
      fondo = const Color(0xFFFBF0DC),
      color = AppColors.destacada,
      icono = Icons.verified,
      punto = false;

  final String texto;
  final Color fondo;
  final Color color;
  final IconData? icono;
  final bool punto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
      ),
      // Un solo Text: se achica con "..." si no entra, y funciona tanto
      // dentro de un Wrap como de una fila sin ancho fijo.
      child: Text.rich(
        TextSpan(
          children: [
            if (punto)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (icono != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(icono, size: 14, color: color),
                ),
              ),
            TextSpan(text: texto),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Foto del frente de la farmacia, con estado de carga y error.
class FotoFrente extends StatelessWidget {
  const FotoFrente({
    super.key,
    required this.url,
    this.alto = 160,
    this.radio = 14,
  });

  final String url;
  final double alto;
  final double radio;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: SizedBox(
        height: alto,
        width: double.infinity,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          loadingBuilder: (c, child, progreso) =>
              progreso == null ? child : Container(color: AppColors.verdeClaro),
          errorBuilder: (c, e, s) => Container(
            color: AppColors.verdeClaro,
            alignment: Alignment.center,
            child: const Icon(
              Icons.storefront,
              color: AppColors.verde,
              size: 40,
            ),
          ),
        ),
      ),
    );
  }
}

/// Banner de aviso llamativo.
class BannerAviso extends StatelessWidget {
  const BannerAviso({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.aviso,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF2C66D)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign, color: AppColors.avisoTexto),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                color: AppColors.avisoTexto,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Franja que avisa que no hay conexión.
/// "Sin conexión · datos guardados el 02/12/2026 14:35".
String textoSinConexion(DateTime? guardado) => guardado == null
    ? 'Sin conexión · mostrando datos guardados'
    : 'Sin conexión · datos guardados el ${fechaHoraNumerica(guardado)}';

/// Franja discreta que avisa que no hay conexión y de cuándo son los datos.
class FranjaSinConexion extends StatelessWidget {
  const FranjaSinConexion({super.key});

  @override
  Widget build(BuildContext context) {
    final guardado = context
        .dependOnInheritedWidgetOfExactType<DatosScope>()
        ?.notifier
        ?.ultimaSincronizacion;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFECEFED),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.wifi_off, size: 18, color: AppColors.secundario),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                textoSinConexion(guardado),
                style: const TextStyle(
                  color: AppColors.secundario,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ícono de WhatsApp dibujado (globo de diálogo redondo con un teléfono).
/// Material Icons no lo incluye y así evitamos sumar imágenes o paquetes.
class IconoWhatsapp extends StatelessWidget {
  const IconoWhatsapp({super.key, this.tamano = 22, this.color = Colors.white});

  final double tamano;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamano,
      height: tamano,
      child: CustomPaint(
        painter: _GloboPainter(color),
        child: Center(
          child: Icon(Icons.call, size: tamano * 0.5, color: color),
        ),
      ),
    );
  }
}

class _GloboPainter extends CustomPainter {
  _GloboPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final trazo = size.width * 0.09;
    final pincel = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = trazo
      ..strokeJoin = StrokeJoin.round;
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - trazo;
    // Círculo abierto abajo a la izquierda, donde va la "colita".
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      2.35,
      5.4,
      false,
      pincel,
    );
    final colita = Path()
      ..moveTo(c.dx + r * -0.70, c.dy + r * 0.70)
      ..lineTo(size.width * 0.06, size.height * 0.94)
      ..lineTo(c.dx + r * -0.25, c.dy + r * 0.97);
    canvas.drawPath(colita, pincel);
  }

  @override
  bool shouldRepaint(covariant _GloboPainter old) => old.color != color;
}

/// Aviso chico debajo de los botones: los datos son orientativos.
class AvisoConfirmar extends StatelessWidget {
  const AvisoConfirmar({super.key, this.hayTelefono = true});

  /// Sin teléfono cargado no tiene sentido decir "llamar".
  final bool hayTelefono;

  static const textoConTelefono =
      'Te recomendamos llamar antes para confirmar que esté abierta.';
  static const textoSinTelefono =
      'Te recomendamos confirmar antes que esté abierta.';

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline,
            size: 17,
            color: AppColors.secundario,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            hayTelefono ? textoConTelefono : textoSinTelefono,
            style: const TextStyle(color: AppColors.secundario, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
