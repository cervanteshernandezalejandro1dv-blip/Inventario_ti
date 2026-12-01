import 'package:flutter/material.dart';

import '../models/articulo.dart';
import '../theme/app_colors.dart';
import 'glass_card.dart';

// Tarjeta de un artículo con su stock total.
class ArticuloCard extends StatelessWidget {
  final Articulo articulo;
  final int stockTotal;
  final bool stockBajo;
  final VoidCallback onTap;

  const ArticuloCard({
    super.key,
    required this.articulo,
    required this.stockTotal,
    required this.stockBajo,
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
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: moradoFondo,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE9D5FF)),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: morado,
                size: 23,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    articulo.nombre,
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
                    '${articulo.codigo} · ${articulo.categoria}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${articulo.unidadMedida} · ${articulo.marca}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$stockTotal',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: stockBajo ? naranja : azul,
                  ),
                ),
                Text(
                  stockBajo ? 'Stock bajo' : 'En total',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: stockBajo ? naranja : textoSecundario,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
