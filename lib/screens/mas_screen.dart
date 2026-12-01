import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_header.dart';
import '../widgets/glass_card.dart';

// Menú "Más": catálogos, estados de ejemplo y cierre de sesión.
class MasScreen extends StatelessWidget {
  final String usuario;
  final String correo;
  final VoidCallback onCatalogos;
  final VoidCallback onEtiquetas;
  final VoidCallback onEstadosDemo;
  final VoidCallback onCerrarSesion;

  const MasScreen({
    super.key,
    required this.usuario,
    required this.correo,
    required this.onCatalogos,
    required this.onEtiquetas,
    required this.onEstadosDemo,
    required this.onCerrarSesion,
  });

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Column(
        children: [
          const AppHeader(
            titulo: 'Más',
            subtitulo: 'Catálogos y opciones',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                GlassCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: azulClaro,
                        child: Text(
                          usuario.isEmpty ? '?' : usuario[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: azul,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              usuario.isEmpty ? 'Usuario' : usuario,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              correo,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: textoSecundario,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _Opcion(
                  titulo: 'Catálogos',
                  subtitulo: 'Categorías, sedes, ubicaciones y responsables',
                  icono: Icons.category_outlined,
                  onTap: onCatalogos,
                ),
                _Opcion(
                  titulo: 'Etiquetas QR',
                  subtitulo: 'Genera y muestra los QR de equipos y existencias',
                  icono: Icons.qr_code_2,
                  onTap: onEtiquetas,
                ),
                _Opcion(
                  titulo: 'Estados de ejemplo',
                  subtitulo: 'Pantallas de diseño sin conexión y error',
                  icono: Icons.science_outlined,
                  onTap: onEstadosDemo,
                ),
                _Opcion(
                  titulo: 'Acerca de',
                  subtitulo: 'Inventario TI con Flutter y Supabase',
                  icono: Icons.info_outline,
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Inventario TI'),
                      content: const Text(
                        'Aplicación escolar para administrar equipos, '
                        'artículos y existencias por ubicación. '
                        'Los datos vienen de Supabase y el acceso requiere '
                        'una cuenta autorizada.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Cerrar'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: onCerrarSesion,
                  icon: const Icon(Icons.logout, color: rojo),
                  label: const Text(
                    'Cerrar sesión',
                    style: TextStyle(color: rojo),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: rojo),
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Inventario TI · Flutter + Supabase',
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

class _Opcion extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icono;
  final VoidCallback onTap;

  const _Opcion({
    required this.titulo,
    required this.subtitulo,
    required this.icono,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: azulClaro,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icono, color: azul, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      fontSize: 11,
                      color: textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: textoSecundario),
          ],
        ),
      ),
    );
  }
}
