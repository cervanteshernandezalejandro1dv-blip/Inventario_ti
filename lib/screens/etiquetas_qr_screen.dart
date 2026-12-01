import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/articulo.dart';
import '../models/equipo.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/qr_etiqueta.dart';

// Pantalla con todas las etiquetas QR para imprimir o mostrar.
class EtiquetasQrScreen extends StatefulWidget {
  final List<Equipo> equipos;
  final List<Articulo> articulos;
  final List<Existencia> existencias;

  const EtiquetasQrScreen({
    super.key,
    required this.equipos,
    required this.articulos,
    required this.existencias,
  });

  @override
  State<EtiquetasQrScreen> createState() => _EtiquetasQrScreenState();
}

class _EtiquetasQrScreenState extends State<EtiquetasQrScreen> {
  int _tab = 0;
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final consulta = _busqueda.trim().toLowerCase();

    final equipos = widget.equipos.where((e) {
      return consulta.isEmpty ||
          e.codigo.toLowerCase().contains(consulta) ||
          e.nombre.toLowerCase().contains(consulta);
    }).toList();

    final existencias = widget.existencias.where((e) {
      return consulta.isEmpty ||
          e.articuloCodigo.toLowerCase().contains(consulta) ||
          e.articuloNombre.toLowerCase().contains(consulta);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Etiquetas QR')),
      body: GlassBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        label: Text('Equipos'),
                        icon: Icon(Icons.computer),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text('Existencias'),
                        icon: Icon(Icons.inventory_2_outlined),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (valor) {
                      setState(() => _tab = valor.first);
                    },
                  ),
                  const SizedBox(height: 10),
                  GlassCard(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    radio: 14,
                    child: TextField(
                      onChanged: (valor) => setState(() => _busqueda = valor),
                      decoration: InputDecoration(
                        hintText: _tab == 0
                            ? 'Buscar equipo por código o nombre'
                            : 'Buscar artículo por código o nombre',
                        prefixIcon: const Icon(Icons.search),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _tab == 0
                  ? _listaEquipos(equipos)
                  : _listaExistencias(existencias),
            ),
          ],
        ),
      ),
    );
  }

  // Lista de QR de equipos con vista previa.
  Widget _listaEquipos(List<Equipo> equipos) {
    if (equipos.isEmpty) {
      return const _Vacio(
        mensaje: 'No hay equipos para mostrar etiquetas.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: equipos.length,
      itemBuilder: (context, index) {
        final equipo = equipos[index];
        final data = 'EQ|${equipo.codigo}';

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassCard(
            onTap: () => mostrarQrDialog(
              context,
              data: data,
              titulo: equipo.nombre,
              subtitulo: equipo.codigo,
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _MiniQr(data: data),
                const SizedBox(width: 12),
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
                        ),
                      ),
                      Text(
                        equipo.codigo,
                        style: const TextStyle(
                          fontSize: 11,
                          color: textoSecundario,
                        ),
                      ),
                      Text(
                        equipo.lugar,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.open_in_new, color: azul, size: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  // Lista de QR de artículos por ubicación.
  Widget _listaExistencias(List<Existencia> existencias) {
    if (existencias.isEmpty) {
      return const _Vacio(
        mensaje: 'No hay existencias registradas para generar etiquetas.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: existencias.length,
      itemBuilder: (context, index) {
        final existencia = existencias[index];
        final data =
            'ART|${existencia.articuloCodigo}|${existencia.ubicacionId}';

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GlassCard(
            onTap: () => mostrarQrDialog(
              context,
              data: data,
              titulo: existencia.articuloNombre,
              subtitulo: '${existencia.sede} · ${existencia.ubicacion}',
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _MiniQr(data: data),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        existencia.articuloNombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        existencia.articuloCodigo,
                        style: const TextStyle(
                          fontSize: 11,
                          color: textoSecundario,
                        ),
                      ),
                      Text(
                        '${existencia.sede} · ${existencia.ubicacion}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: textoSecundario,
                        ),
                      ),
                      Text(
                        'Cantidad: ${existencia.cantidad} ${existencia.unidadMedida}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.open_in_new, color: azul, size: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniQr extends StatelessWidget {
  final String data;

  const _MiniQr({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      height: 78,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: QrImageView(
        data: data,
        size: 68,
        padding: EdgeInsets.zero,
        backgroundColor: Colors.white,
      ),
    );
  }
}

class _Vacio extends StatelessWidget {
  final String mensaje;

  const _Vacio({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          child: Text(
            mensaje,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: textoSecundario),
          ),
        ),
      ),
    );
  }
}
