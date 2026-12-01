import 'package:flutter/material.dart';

import '../models/articulo.dart';
import '../models/equipo.dart';
import '../models/movimiento.dart';
import '../theme/app_colors.dart';
import '../utils/fecha.dart';
import '../widgets/app_header.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/glass_card.dart';

// Inicio: resumen real de equipos, stock bajo y movimientos recientes.
class InicioScreen extends StatelessWidget {
  final String usuario;
  final List<Equipo> equipos;
  final List<Articulo> articulos;
  final List<Existencia> existencias;
  final List<Movimiento> movimientos;
  final VoidCallback onVerInventario;
  final VoidCallback onEscanear;
  final VoidCallback onVerMovimientos;
  final VoidCallback onRegistrarEquipo;

  const InicioScreen({
    super.key,
    required this.usuario,
    required this.equipos,
    required this.articulos,
    required this.existencias,
    required this.movimientos,
    required this.onVerInventario,
    required this.onEscanear,
    required this.onVerMovimientos,
    required this.onRegistrarEquipo,
  });

  @override
  Widget build(BuildContext context) {
    // Cuenta los equipos por estado para el resumen.
    final disponibles =
        equipos.where((e) => e.estado == 'Disponible').length;
    final enUso = equipos.where((e) => e.estado == 'En uso').length;
    final mantenimiento =
        equipos.where((e) => e.estado == 'En mantenimiento').length;
    final bajas = equipos.where((e) => e.estado == 'Baja').length;
    // Artículos que llegaron a su stock mínimo.
    final stockBajo = existencias.where((e) => e.stockBajo).toList();
    final recientes = movimientos.take(3).toList();

    return GlassBackground(
      child: Column(
        children: [
          AppHeader(
            titulo: 'Inventario TI',
            subtitulo: 'Hola, $usuario',
            trailing: const _SesionChip(),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              children: [
                FadeSlideIn(
                  child: SizedBox(
                    height: 112,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _Resumen(
                          valor: equipos.length,
                          etiqueta: 'Equipos',
                          icono: Icons.inventory_2_outlined,
                          color: azul,
                        ),
                        _Resumen(
                          valor: disponibles,
                          etiqueta: 'Disponibles',
                          icono: Icons.check_circle_outline,
                          color: verde,
                        ),
                        _Resumen(
                          valor: enUso,
                          etiqueta: 'En uso',
                          icono: Icons.person_pin_outlined,
                          color: naranja,
                        ),
                        _Resumen(
                          valor: mantenimiento,
                          etiqueta: 'Mantenimiento',
                          icono: Icons.build_outlined,
                          color: morado,
                        ),
                        _Resumen(
                          valor: bajas,
                          etiqueta: 'Bajas',
                          icono: Icons.remove_circle_outline,
                          color: rojo,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${articulos.length} artículos registrados',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: textoSecundario,
                  ),
                ),
                const SizedBox(height: 16),
                const _Titulo('Accesos rápidos'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _AccionRapida(
                        titulo: 'Inventario',
                        icono: Icons.inventory_2_outlined,
                        onTap: onVerInventario,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AccionRapida(
                        titulo: 'Escanear QR',
                        icono: Icons.qr_code_scanner,
                        onTap: onEscanear,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AccionRapida(
                        titulo: 'Movimientos',
                        icono: Icons.swap_horiz,
                        onTap: onVerMovimientos,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const _Titulo('Stock bajo'),
                const SizedBox(height: 8),
                GlassCard(
                  child: stockBajo.isEmpty
                      ? const Row(
                          children: [
                            Icon(Icons.check_circle, color: verde),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Todo el stock está por encima del mínimo.',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            for (final item in stockBajo.take(3))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.warning_amber_rounded,
                                      color: naranja,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.articuloNombre,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            '${item.sede} · ${item.ubicacion}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: textoSecundario,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${item.cantidad}/${item.stockMinimo}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: naranja,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (stockBajo.length > 3)
                              Text(
                                'y ${stockBajo.length - 3} más…',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: textoSecundario,
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                const _Titulo('Movimientos recientes'),
                const SizedBox(height: 8),
                GlassCard(
                  child: recientes.isEmpty
                      ? const Text(
                          'Todavía no hay movimientos.',
                          style: TextStyle(fontSize: 13),
                        )
                      : Column(
                          children: [
                            for (final movimiento in recientes)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.history,
                                      color: azul,
                                      size: 19,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${movimiento.tipo} · ${movimiento.nombreReferencia}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            fechaHoraCorta(movimiento.fecha),
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              color: textoSecundario,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      'x${movimiento.cantidad}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: textoSecundario,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: onRegistrarEquipo,
                  icon: const Icon(Icons.add),
                  label: const Text('Registrar equipo'),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Los datos vienen de Supabase.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, color: textoSecundario),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SesionChip extends StatelessWidget {
  const _SesionChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: verdeFondo,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, color: verde, size: 8),
          SizedBox(width: 6),
          Text(
            'Sesión activa',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: verde,
            ),
          ),
        ],
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  final String texto;

  const _Titulo(this.texto);

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.1,
        color: textoSecundario,
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  final int valor;
  final String etiqueta;
  final IconData icono;
  final Color color;

  const _Resumen({
    required this.valor,
    required this.etiqueta,
    required this.icono,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 118,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: gradienteTarjeta,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bordeCristal),
        boxShadow: sombraSuave,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color, size: 22),
          const Spacer(),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: valor),
            duration: const Duration(milliseconds: 800),
            builder: (context, value, _) {
              return Text(
                '$value',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: texto,
                ),
              );
            },
          ),
          Text(
            etiqueta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: textoSecundario),
          ),
        ],
      ),
    );
  }
}

class _AccionRapida extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final VoidCallback onTap;

  const _AccionRapida({
    required this.titulo,
    required this.icono,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      radio: 16,
      child: Column(
        children: [
          Icon(icono, color: azul, size: 24),
          const SizedBox(height: 6),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
