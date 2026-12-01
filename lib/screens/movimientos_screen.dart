import 'package:flutter/material.dart';

import '../models/movimiento.dart';
import '../theme/app_colors.dart';
import '../utils/equipo_ui.dart';
import '../utils/fecha.dart';
import '../widgets/app_header.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/glass_card.dart';

// Historial real de movimientos, con filtro por tipo.
class MovimientosScreen extends StatefulWidget {
  final List<Movimiento> movimientos;
  final VoidCallback onInicio;

  const MovimientosScreen({
    super.key,
    required this.movimientos,
    required this.onInicio,
  });

  @override
  State<MovimientosScreen> createState() => _MovimientosScreenState();
}

class _MovimientosScreenState extends State<MovimientosScreen> {
  String _tipo = 'Todos';

  // Tipos que se pueden filtrar en la línea de tiempo.
  static const _tipos = [
    'Todos',
    'Entrada',
    'Salida',
    'Traslado',
    'Asignación',
    'Devolución',
    'Baja',
  ];

  @override
  Widget build(BuildContext context) {
    final movimientos = _tipo == 'Todos'
        ? widget.movimientos
        : widget.movimientos.where((m) => m.tipo == _tipo).toList();

    return GlassBackground(
      child: Column(
        children: [
          const AppHeader(
            titulo: 'Movimientos',
            subtitulo: 'Historial del inventario',
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final tipo in _tipos)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tipo),
                      selected: _tipo == tipo,
                      onSelected: (_) => setState(() => _tipo = tipo),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: movimientos.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: GlassCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.swap_horiz,
                              size: 42,
                              color: azul,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'No hay movimientos para este filtro',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Los movimientos se guardan en Supabase al '
                              'registrar equipos, artículos o cambios.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: textoSecundario,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: widget.onInicio,
                              child: const Text('Volver a Inicio'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : FadeSlideIn(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      itemCount: movimientos.length,
                      itemBuilder: (context, index) => _MovimientoTimeline(
                        movimiento: movimientos[index],
                        ultimo: index == movimientos.length - 1,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MovimientoTimeline extends StatelessWidget {
  final Movimiento movimiento;
  final bool ultimo;

  const _MovimientoTimeline({
    required this.movimiento,
    required this.ultimo,
  });

  @override
  Widget build(BuildContext context) {
    final color = colorPorTipoMovimiento(movimiento.tipo);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                Container(
                  width: 13,
                  height: 13,
                  margin: const EdgeInsets.only(top: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 3),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: ultimo ? Colors.transparent : borde,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        iconoPorTipoMovimiento(movimiento.tipo),
                        color: color,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${movimiento.tipo.toUpperCase()} · x${movimiento.cantidad}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: color,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                fechaHoraCorta(movimiento.fecha),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: textoSecundario,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            movimiento.nombreReferencia,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: texto,
                            ),
                          ),
                          Text(
                            movimiento.codigoReferencia,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: textoSecundario,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            movimiento.lugar,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: textoSecundario,
                            ),
                          ),
                          if (movimiento.responsableDestino.isNotEmpty ||
                              movimiento.responsableOrigen.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              'Responsable: '
                              '${movimiento.responsableDestino.isNotEmpty ? movimiento.responsableDestino : movimiento.responsableOrigen}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: textoSecundario,
                              ),
                            ),
                          ],
                          if (movimiento.observaciones != null &&
                              movimiento.observaciones!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              movimiento.observaciones!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.3,
                                color: textoSecundario,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
