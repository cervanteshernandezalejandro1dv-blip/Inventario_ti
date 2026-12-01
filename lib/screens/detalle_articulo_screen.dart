import 'package:flutter/material.dart';

import '../models/articulo.dart';
import '../models/catalogo.dart';
import '../services/inventario_service.dart';
import '../theme/app_colors.dart';
import '../utils/fecha.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/glass_card.dart';
import '../widgets/qr_etiqueta.dart';
import 'registrar_articulo_screen.dart';

// Detalle del artículo, existencias por ubicación y movimientos de stock.
// Detalle de un artículo: existencias, QR y movimientos de stock.
class DetalleArticuloScreen extends StatefulWidget {
  final Articulo articulo;
  final List<Articulo> articulos;
  final List<Categoria> categorias;
  final List<Ubicacion> ubicaciones;
  final int? ubicacionDestacada;
  final Future<void> Function() onCambio;

  const DetalleArticuloScreen({
    super.key,
    required this.articulo,
    required this.articulos,
    required this.categorias,
    required this.ubicaciones,
    required this.onCambio,
    this.ubicacionDestacada,
  });

  @override
  State<DetalleArticuloScreen> createState() => _DetalleArticuloScreenState();
}

class _DetalleArticuloScreenState extends State<DetalleArticuloScreen> {
  late Articulo _articulo = widget.articulo;
  List<Existencia> _existencias = [];
  bool _cargando = true;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _recargar();
  }

  Future<void> _recargar() async {
    final id = _articulo.id;
    if (id == null) return;

    try {
      final articulo = await InventarioService.obtenerArticulo(id);
      final existencias = await InventarioService.cargarExistenciasArticulo(id);
      if (!mounted) return;
      setState(() {
        _articulo = articulo;
        _existencias = existencias;
        _cargando = false;
        _procesando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _procesando = false;
      });
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  Future<void> _editar() async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegistrarArticuloScreen(
          articulos: widget.articulos,
          categorias: widget.categorias,
          articuloExistente: _articulo,
        ),
      ),
    );

    if (guardado == true && mounted) {
      await widget.onCambio();
      await _recargar();
    }
  }

  Future<void> _eliminar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar artículo'),
        content: Text(
          '¿Seguro que quieres eliminar "${_articulo.nombre}" '
          '(${_articulo.codigo})? No se borrarán existencias ni historial '
          'automáticamente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: rojo),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _procesando = true);

    try {
      await InventarioService.eliminarArticulo(_articulo.id!);
      if (!mounted) return;
      await widget.onCambio();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  // Pide ubicación, cantidad y mínimo para sumar stock.
  Future<void> _entrada() async {
    if (widget.ubicaciones.isEmpty) {
      _mensaje('No hay ubicaciones registradas.');
      return;
    }

    final cantidad = TextEditingController(text: '1');
    final stock = TextEditingController(text: '0');
    final observaciones = TextEditingController();
    int? ubicacionId = _ubicacionInicial();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Entrada de material'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: ubicacionId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ubicación'),
                  items: widget.ubicaciones
                      .map(
                        (u) => DropdownMenuItem(
                          value: u.id,
                          child:
                              Text(u.etiqueta, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (valor) =>
                      setDialogState(() => ubicacionId = valor),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cantidad,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Cantidad',
                    helperText: 'Mayor que cero',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stock,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Stock mínimo',
                    helperText: 'Cero o más',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: observaciones,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones',
                    hintText: 'Opcional',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );

    if (confirmar != true || !mounted) return;

    final nCantidad = int.tryParse(cantidad.text.trim()) ?? 0;
    final nStock = int.tryParse(stock.text.trim()) ?? -1;

    if (nCantidad <= 0) {
      _mensaje('La cantidad debe ser mayor que cero.');
      return;
    }
    if (nStock < 0) {
      _mensaje('El stock mínimo no puede ser negativo.');
      return;
    }
    if (ubicacionId == null) {
      _mensaje('Selecciona una ubicación.');
      return;
    }

    await _ejecutar(
      () => InventarioService.entradaArticulo(
        articuloId: _articulo.id!,
        ubicacionId: ubicacionId!,
        cantidad: nCantidad,
        stockMinimo: nStock,
        observaciones: observaciones.text.trim().isEmpty
            ? null
            : observaciones.text.trim(),
      ),
    );
  }

  // Pide ubicación y cantidad para restar stock.
  Future<void> _salida() async {
    final disponibles =
        _existencias.where((e) => e.cantidad > 0).toList();
    if (disponibles.isEmpty) {
      _mensaje('No hay existencias disponibles para dar salida.');
      return;
    }

    Existencia seleccionada = disponibles.first;
    final cantidad = TextEditingController(text: '1');
    final observaciones = TextEditingController();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Salida de material'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: seleccionada.ubicacionId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ubicación'),
                  items: disponibles
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.ubicacionId,
                          child: Text(
                            '${e.sede} · ${e.ubicacion} (${e.cantidad})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (valor) {
                    setDialogState(() {
                      seleccionada = disponibles.firstWhere(
                        (e) => e.ubicacionId == valor,
                      );
                    });
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cantidad,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Cantidad',
                    helperText: 'Disponible: ${seleccionada.cantidad}',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: observaciones,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones',
                    hintText: 'Opcional',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Registrar'),
            ),
          ],
        ),
      ),
    );

    if (confirmar != true || !mounted) return;

    final nCantidad = int.tryParse(cantidad.text.trim()) ?? 0;
    if (nCantidad <= 0) {
      _mensaje('La cantidad debe ser mayor que cero.');
      return;
    }
    if (nCantidad > seleccionada.cantidad) {
      _mensaje('No hay suficiente existencia.');
      return;
    }

    await _ejecutar(
      () => InventarioService.salidaArticulo(
        articuloId: _articulo.id!,
        ubicacionId: seleccionada.ubicacionId,
        cantidad: nCantidad,
        observaciones: observaciones.text.trim().isEmpty
            ? null
            : observaciones.text.trim(),
      ),
    );
  }

  // Mueve cantidad de una ubicación a otra.
  Future<void> _traslado() async {
    final origenOpciones =
        _existencias.where((e) => e.cantidad > 0).toList();
    if (origenOpciones.isEmpty || widget.ubicaciones.length < 2) {
      _mensaje('Se necesitan existencias y al menos dos ubicaciones.');
      return;
    }

    Existencia origen = origenOpciones.first;
    final destinos = widget.ubicaciones
        .where((u) => u.id != origen.ubicacionId)
        .toList();
    int? destinoId = destinos.first.id;
    final cantidad = TextEditingController(text: '1');
    final observaciones = TextEditingController();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Traslado de material'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: origen.ubicacionId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Origen'),
                  items: origenOpciones
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.ubicacionId,
                          child: Text(
                            '${e.sede} · ${e.ubicacion} (${e.cantidad})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (valor) {
                    setDialogState(() {
                      origen = origenOpciones.firstWhere(
                        (e) => e.ubicacionId == valor,
                      );
                      if (origen.ubicacionId == destinoId) {
                        destinoId = widget.ubicaciones
                            .firstWhere((u) => u.id != origen.ubicacionId)
                            .id;
                      }
                    });
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: destinoId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Destino'),
                  items: widget.ubicaciones
                      .where((u) => u.id != origen.ubicacionId)
                      .map(
                        (u) => DropdownMenuItem(
                          value: u.id,
                          child:
                              Text(u.etiqueta, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (valor) =>
                      setDialogState(() => destinoId = valor),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: cantidad,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Cantidad',
                    helperText: 'Disponible: ${origen.cantidad}',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: observaciones,
                  decoration: const InputDecoration(
                    labelText: 'Observaciones',
                    hintText: 'Opcional',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Trasladar'),
            ),
          ],
        ),
      ),
    );

    if (confirmar != true || !mounted) return;

    final nCantidad = int.tryParse(cantidad.text.trim()) ?? 0;
    if (nCantidad <= 0) {
      _mensaje('La cantidad debe ser mayor que cero.');
      return;
    }
    if (nCantidad > origen.cantidad) {
      _mensaje('No hay suficiente existencia en el origen.');
      return;
    }
    if (destinoId == null || destinoId == origen.ubicacionId) {
      _mensaje('Selecciona un destino diferente.');
      return;
    }

    await _ejecutar(
      () => InventarioService.trasladoArticulo(
        articuloId: _articulo.id!,
        origenId: origen.ubicacionId,
        destinoId: destinoId!,
        cantidad: nCantidad,
        observaciones: observaciones.text.trim().isEmpty
            ? null
            : observaciones.text.trim(),
      ),
    );
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    setState(() => _procesando = true);

    try {
      await accion();
      if (!mounted) return;
      await widget.onCambio();
      await _recargar();
      if (!mounted) return;
      _mensaje('Movimiento registrado correctamente.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  int? _ubicacionInicial() {
    if (widget.ubicacionDestacada != null) return widget.ubicacionDestacada;
    if (_existencias.isNotEmpty) return _existencias.first.ubicacionId;
    if (widget.ubicaciones.isNotEmpty) return widget.ubicaciones.first.id;
    return null;
  }

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del artículo')),
      body: GlassBackground(
        child: Column(
          children: [
            if (_procesando) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: _cargando
                  ? const Center(child: CircularProgressIndicator())
                  : FadeSlideIn(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        children: [
                          GlassCard(
                            color: const Color(0xCC4C1D95),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 58,
                                      height: 58,
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.inventory_2_outlined,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _articulo.nombre,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${_articulo.codigo} · ${_articulo.categoria}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.white
                                                  .withValues(alpha: 0.8),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _existencias.isEmpty
                                      ? 'Sin existencias registradas'
                                      : '${_existencias.fold<int>(0, (t, e) => t + e.cantidad)} ${_articulo.unidadMedida} en total',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          GlassCard(
                            child: Column(
                              children: [
                                _fila('Marca', _articulo.marca),
                                _divisor(),
                                _fila('Modelo', _articulo.modelo),
                                _divisor(),
                                _fila('Unidad', _articulo.unidadMedida),
                                if (_articulo.descripcion != null) ...[
                                  _divisor(),
                                  _fila(
                                    'Descripción',
                                    _articulo.descripcion!,
                                  ),
                                ],
                                if (_articulo.fechaRegistro != null) ...[
                                  _divisor(),
                                  _fila(
                                    'Registro',
                                    fechaCorta(_articulo.fechaRegistro!),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'EXISTENCIAS POR UBICACIÓN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: textoSecundario,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_existencias.isEmpty)
                            GlassCard(
                              child: const Text(
                                'Registra una entrada para agregar stock.',
                                style: TextStyle(fontSize: 13),
                              ),
                            )
                          else
                            for (final existencia in _existencias)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: GlassCard(
                                  child: Row(
                                    children: [
                                      Icon(
                                        existencia.stockBajo
                                            ? Icons.warning_amber_rounded
                                            : Icons.place_outlined,
                                        color: existencia.stockBajo
                                            ? naranja
                                            : azul,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${existencia.sede} · ${existencia.ubicacion}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              'Mínimo: ${existencia.stockMinimo} ${_articulo.unidadMedida}',
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                color: textoSecundario,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '${existencia.cantidad}',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: existencia.stockBajo
                                                  ? naranja
                                                  : azul,
                                            ),
                                          ),
                                          Text(
                                            existencia.stockBajo
                                                ? 'Bajo'
                                                : 'OK',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: existencia.stockBajo
                                                  ? naranja
                                                  : verde,
                                            ),
                                          ),
                                        ],
                                      ),
                                      IconButton(
                                        tooltip: 'Etiqueta QR',
                                        onPressed: () => mostrarQrDialog(
                                          context,
                                          data:
                                              'ART|${_articulo.codigo}|${existencia.ubicacionId}',
                                          titulo: _articulo.nombre,
                                          subtitulo:
                                              '${existencia.sede} · ${existencia.ubicacion}',
                                        ),
                                        icon: const Icon(Icons.qr_code_2),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          const SizedBox(height: 16),
                          GlassCard(
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed:
                                            _procesando ? null : _entrada,
                                        icon: const Icon(Icons.add),
                                        label: const Text('Entrada'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            _procesando ? null : _salida,
                                        icon: const Icon(Icons.remove),
                                        label: const Text('Salida'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: _procesando ? null : _traslado,
                                  icon: const Icon(Icons.swap_horiz),
                                  label: const Text('Trasladar material'),
                                ),
                                const Divider(height: 24),
                                OutlinedButton.icon(
                                  onPressed: _procesando ? null : _editar,
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Editar artículo'),
                                ),
                                const SizedBox(height: 8),
                                TextButton.icon(
                                  onPressed: _procesando ? null : _eliminar,
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: rojo,
                                  ),
                                  label: const Text(
                                    'Eliminar artículo',
                                    style: TextStyle(color: rojo),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _BotonGradiente(
                            texto: 'Volver al inventario',
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fila(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              etiqueta,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: textoSecundario,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divisor() => const Divider(height: 1, color: borde);
}

class _BotonGradiente extends StatelessWidget {
  final String texto;
  final VoidCallback onPressed;

  const _BotonGradiente({
    required this.texto,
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
        icon: const Icon(Icons.arrow_back),
        label: Text(texto),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
