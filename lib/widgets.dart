import 'package:material_ui/material_ui.dart';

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
      borderRadius: BorderRadius.circular(18),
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

/// Chip chico de estado ("Abierta ahora", "Destacada", "HOY").
class ChipEstado extends StatelessWidget {
  const ChipEstado({
    super.key,
    required this.texto,
    this.fondo = AppColors.verdeClaro,
    this.color = AppColors.verde,
    this.icono,
    this.punto = false,
  });

  const ChipEstado.abierta({super.key, this.texto = 'Abierta ahora · 24 horas'})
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (punto) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          if (icono != null) ...[
            Icon(icono, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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
class FranjaSinConexion extends StatelessWidget {
  const FranjaSinConexion({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFECEFED),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.wifi_off, size: 18, color: AppColors.secundario),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sin conexión. Mostramos los últimos datos guardados.',
              style: TextStyle(color: AppColors.secundario, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
