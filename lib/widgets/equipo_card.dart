import 'package:flutter/material.dart';

import '../models/equipo.dart';
import '../theme/app_colors.dart';
import '../utils/equipo_ui.dart';
import 'estado_chip.dart';
import 'glass_card.dart';

// Tarjeta de un equipo dentro del inventario.
class EquipoCard extends StatelessWidget {
  final Equipo equipo;
  final VoidCallback onTap;

  const EquipoCard({
    super.key,
    required this.equipo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.all(13),
        radio: 18,
        child: Row(
          children: [
            Hero(
              tag: 'equipo-${equipo.codigo}',
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [azulClaro, Colors.white],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD7E3FA)),
                ),
                child: Icon(
                  iconoPorCategoria(equipo.categoria),
                  color: azul,
                  size: 23,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    equipo.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: texto,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${equipo.codigo} · ${equipo.categoria}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          equipo.lugar,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: textoSecundario,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      EstadoChip(estado: equipo.estado, compacto: true),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: textoSecundario,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
