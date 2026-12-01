import 'package:flutter/material.dart';

import '../models/articulo.dart';
import '../models/catalogo.dart';
import '../models/equipo.dart';
import '../theme/app_colors.dart';
import '../widgets/app_header.dart';
import '../widgets/articulo_card.dart';
import '../widgets/equipo_card.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/glass_card.dart';

// Inventario con dos apartados: equipos y artículos.
class InventarioScreen extends StatefulWidget {
  final List<Equipo> equipos;
  final List<Articulo> articulos;
  final List<Existencia> existencias;
  final List<Categoria> categorias;
  final List<Sede> sedes;
  final VoidCallback onRegistrarEquipo;
  final VoidCallback onRegistrarArticulo;
  final ValueChanged<Equipo> onAbrirEquipo;
  final ValueChanged<Articulo> onAbrirArticulo;
  final Future<void> Function() onRecargar;
  final bool recargando;

  const InventarioScreen({
    super.key,
    required this.equipos,
    required this.articulos,
    required this.existencias,
    required this.categorias,
    required this.sedes,
    required this.onRegistrarEquipo,
    required this.onRegistrarArticulo,
    required this.onAbrirEquipo,
    required this.onAbrirArticulo,
    required this.onRecargar,
    required this.recargando,
  });

  @override
  State<InventarioScreen> createState() => _InventarioScreenState();
}

class _InventarioScreenState extends State<InventarioScreen> {
  int _tab = 0;
  String _busqueda = '';
  int _categoriaId = 0;
  int _sedeId = 0;
  String _estado = 'Todos';

  // Aplica búsqueda y filtros a los equipos.
  List<Equipo> get _equiposFiltrados {
    final consulta = _busqueda.trim().toLowerCase();
    final sede = widget.sedes
        .where((s) => s.id == _sedeId)
        .map((s) => s.nombre)
        .firstOrNull;

    return widget.equipos.where((equipo) {
      final coincideBusqueda = consulta.isEmpty ||
          equipo.codigo.toLowerCase().contains(consulta) ||
          equipo.nombre.toLowerCase().contains(consulta) ||
          equipo.numeroSerie.toLowerCase().contains(consulta) ||
          equipo.categoria.toLowerCase().contains(consulta) ||
          equipo.sede.toLowerCase().contains(consulta) ||
          equipo.ubicacion.toLowerCase().contains(consulta);
      final coincideCategoria =
          _categoriaId == 0 || equipo.categoriaId == _categoriaId;
      final coincideSede = sede == null || equipo.sede == sede;
      final coincideEstado = _estado == 'Todos' || equipo.estado == _estado;
      return coincideBusqueda &&
          coincideCategoria &&
          coincideSede &&
          coincideEstado;
    }).toList();
  }

  // Aplica búsqueda, categoría y sede a los artículos.
  List<Articulo> get _articulosFiltrados {
    final consulta = _busqueda.trim().toLowerCase();
    final sede = widget.sedes
        .where((s) => s.id == _sedeId)
        .map((s) => s.nombre)
        .firstOrNull;

    return widget.articulos.where((articulo) {
      final coincideBusqueda = consulta.isEmpty ||
          articulo.codigo.toLowerCase().contains(consulta) ||
          articulo.nombre.toLowerCase().contains(consulta) ||
          articulo.categoria.toLowerCase().contains(consulta);
      final coincideCategoria =
          _categoriaId == 0 || articulo.categoriaId == _categoriaId;
      final coincideSede = sede == null ||
          widget.existencias.any(
            (e) => e.articuloId == articulo.id && e.sede == sede,
          );
      return coincideBusqueda && coincideCategoria && coincideSede;
    }).toList();
  }

  // Suma las cantidades del artículo en todas las ubicaciones.
  int _stockTotal(Articulo articulo) {
    return widget.existencias
        .where((e) => e.articuloId == articulo.id)
        .fold(0, (total, e) => total + e.cantidad);
  }

  // Revisa si alguna existencia está en el mínimo.
  bool _tieneStockBajo(Articulo articulo) {
    return widget.existencias
        .where((e) => e.articuloId == articulo.id)
        .any((e) => e.stockBajo);
  }

  @override
  Widget build(BuildContext context) {
    final esEquipos = _tab == 0;
    final equipos = _equiposFiltrados;
    final articulos = _articulosFiltrados;

    return GlassBackground(
      child: Column(
        children: [
          AppHeader(
            titulo: 'Inventario',
            subtitulo: 'Equipos y artículos',
            trailing: IconButton(
              tooltip: 'Actualizar desde Supabase',
              onPressed: widget.recargando ? null : () => widget.onRecargar(),
              icon: widget.recargando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh, color: Colors.white),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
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
                      label: Text('Artículos'),
                      icon: Icon(Icons.inventory_outlined),
                    ),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (valor) {
                    setState(() => _tab = valor.first);
                  },
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  radio: 14,
                  child: TextField(
                    onChanged: (valor) => setState(() => _busqueda = valor),
                    decoration: InputDecoration(
                      hintText: esEquipos
                          ? 'Buscar código, nombre o serie'
                          : 'Buscar código o nombre',
                      prefixIcon: const Icon(Icons.search),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _filtroCategoria(),
                    _filtroSede(),
                    if (esEquipos) _filtroEstado(),
                  ],
                ),
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  radio: 14,
                  child: Row(
                    children: [
                      Icon(
                        esEquipos
                            ? Icons.computer_outlined
                            : Icons.inventory_2_outlined,
                        color: azul,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        esEquipos
                            ? '${equipos.length} equipos'
                            : '${articulos.length} artículos',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (esEquipos)
                  ..._listaEquipos(equipos)
                else
                  ..._listaArticulos(articulos),
                const SizedBox(height: 16),
                if (esEquipos)
                  _BotonGradiente(
                    texto: 'Registrar equipo',
                    icono: Icons.add,
                    onPressed: widget.onRegistrarEquipo,
                  )
                else
                  _BotonGradiente(
                    texto: 'Registrar artículo',
                    icono: Icons.add,
                    onPressed: widget.onRegistrarArticulo,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _listaEquipos(List<Equipo> equipos) {
    if (equipos.isEmpty) {
      return [
        _EstadoVacio(
          icono: Icons.search_off,
          titulo: 'No hay equipos que coincidan',
          mensaje: 'Prueba con otro texto o cambia los filtros.',
          onLimpiar: _limpiarFiltros,
        ),
      ];
    }

    return [
      FadeSlideIn(
        child: Column(
          children: [
            for (final equipo in equipos)
              EquipoCard(
                equipo: equipo,
                onTap: () => widget.onAbrirEquipo(equipo),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _listaArticulos(List<Articulo> articulos) {
    if (articulos.isEmpty) {
      return [
        _EstadoVacio(
          icono: Icons.inventory_2_outlined,
          titulo: 'No hay artículos que coincidan',
          mensaje: 'Prueba con otro texto o cambia los filtros.',
          onLimpiar: _limpiarFiltros,
        ),
      ];
    }

    return [
      FadeSlideIn(
        child: Column(
          children: [
            for (final articulo in articulos)
              ArticuloCard(
                articulo: articulo,
                stockTotal: _stockTotal(articulo),
                stockBajo: _tieneStockBajo(articulo),
                onTap: () => widget.onAbrirArticulo(articulo),
              ),
          ],
        ),
      ),
    ];
  }

  void _limpiarFiltros() {
    setState(() {
      _busqueda = '';
      _categoriaId = 0;
      _sedeId = 0;
      _estado = 'Todos';
    });
  }

  Widget _filtroCategoria() {
    return SizedBox(
      width: 150,
      child: DropdownButtonFormField<int>(
        initialValue: _categoriaId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Categoría',
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
        items: [
          const DropdownMenuItem(value: 0, child: Text('Todas')),
          ...widget.categorias.map(
            (c) => DropdownMenuItem(value: c.id, child: Text(c.nombre)),
          ),
        ],
        onChanged: (valor) => setState(() => _categoriaId = valor ?? 0),
      ),
    );
  }

  Widget _filtroSede() {
    return SizedBox(
      width: 150,
      child: DropdownButtonFormField<int>(
        initialValue: _sedeId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Sede',
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
        items: [
          const DropdownMenuItem(value: 0, child: Text('Todas')),
          ...widget.sedes.map(
            (s) => DropdownMenuItem(value: s.id, child: Text(s.nombre)),
          ),
        ],
        onChanged: (valor) => setState(() => _sedeId = valor ?? 0),
      ),
    );
  }

  Widget _filtroEstado() {
    return SizedBox(
      width: 160,
      child: DropdownButtonFormField<String>(
        initialValue: _estado,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Estado',
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
        items: const [
          DropdownMenuItem(value: 'Todos', child: Text('Todos')),
          DropdownMenuItem(value: 'Disponible', child: Text('Disponible')),
          DropdownMenuItem(value: 'En uso', child: Text('En uso')),
          DropdownMenuItem(
            value: 'En mantenimiento',
            child: Text('En mantenimiento'),
          ),
          DropdownMenuItem(value: 'Baja', child: Text('Baja')),
        ],
        onChanged: (valor) => setState(() => _estado = valor ?? 'Todos'),
      ),
    );
  }
}

class _EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String mensaje;
  final VoidCallback onLimpiar;

  const _EstadoVacio({
    required this.icono,
    required this.titulo,
    required this.mensaje,
    required this.onLimpiar,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        children: [
          Icon(icono, size: 48, color: azul),
          const SizedBox(height: 12),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            mensaje,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: textoSecundario,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onLimpiar,
            child: const Text('Limpiar filtros'),
          ),
        ],
      ),
    );
  }
}

class _BotonGradiente extends StatelessWidget {
  final String texto;
  final IconData icono;
  final VoidCallback onPressed;

  const _BotonGradiente({
    required this.texto,
    required this.icono,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: gradienteBoton,
        borderRadius: BorderRadius.circular(14),
        boxShadow: sombraBoton,
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icono),
        label: Text(texto),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
