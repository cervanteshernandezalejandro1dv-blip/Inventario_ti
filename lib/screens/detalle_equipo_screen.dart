import 'package:flutter/material.dart';

import '../models/catalogo.dart';
import '../models/equipo.dart';
import '../services/inventario_service.dart';
import '../theme/app_colors.dart';
import '../utils/equipo_ui.dart';
import '../utils/fecha.dart';
import '../widgets/estado_chip.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/glass_card.dart';
import '../widgets/qr_etiqueta.dart';
import 'registrar_equipo_screen.dart';

// Detalle del equipo: datos, movimientos rápidos, QR y CRUD.
class DetalleEquipoScreen extends StatefulWidget {
  final Equipo equipo;
  final List<Equipo> equipos;
  final List<Categoria> categorias;
  final List<Ubicacion> ubicaciones;
  final List<Responsable> responsables;
  final Future<void> Function() onCambio;

  const DetalleEquipoScreen({
    super.key,
    required this.equipo,
    required this.equipos,
    required this.categorias,
    required this.ubicaciones,
    required this.responsables,
    required this.onCambio,
  });

  @override
  State<DetalleEquipoScreen> createState() => _DetalleEquipoScreenState();
}

class _DetalleEquipoScreenState extends State<DetalleEquipoScreen> {
  late Equipo _equipo = widget.equipo;
  bool _procesando = false;

  // Abre el formulario con los datos actuales.
  Future<void> _editar() async {
    if (_procesando) return;

    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegistrarEquipoScreen(
          equipos: widget.equipos,
          categorias: widget.categorias,
          ubicaciones: widget.ubicaciones,
          responsables: widget.responsables,
          equipoExistente: _equipo,
        ),
      ),
    );

    if (guardado == true && mounted) {
      await _recargar();
    }
  }

  // Confirma y elimina; el historial conserva el código.
  Future<void> _eliminar() async {
    if (_procesando) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar equipo'),
        content: Text(
          '¿Seguro que quieres eliminar "${_equipo.nombre}" '
          '(${_equipo.codigo})? Esta acción no se puede deshacer. '
          'El historial conservará el código y el nombre.',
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

    await _ejecutar(
      () => InventarioService.eliminarEquipo(_equipo.id!),
      alTerminar: () {
        Navigator.pop(context, true);
      },
    );
  }

  // Pide responsable y ubicación para asignar.
  Future<void> _asignar() async {
    if (_procesando || widget.responsables.isEmpty) {
      _mensaje('Primero registra un responsable en Catálogos.');
      return;
    }

    int? responsableId = _equipo.responsableId;
    int? ubicacionId = _equipo.ubicacionId;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Asignar equipo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: responsableId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Responsable'),
                items: widget.responsables
                    .map(
                      (r) => DropdownMenuItem(
                        value: r.id,
                        child: Text(
                          '${r.nombre} (${r.numeroEmpleado})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (valor) =>
                    setDialogState(() => responsableId = valor),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: ubicacionId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Ubicación'),
                items: widget.ubicaciones
                    .map(
                      (u) => DropdownMenuItem(
                        value: u.id,
                        child: Text(u.etiqueta, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (valor) =>
                    setDialogState(() => ubicacionId = valor),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: responsableId == null || ubicacionId == null
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );

    if (confirmar != true || !mounted) return;

    await _ejecutar(
      () => InventarioService.asignarEquipo(
        equipoId: _equipo.id!,
        responsableId: responsableId!,
        ubicacionId: ubicacionId!,
      ),
    );
  }

  // Devuelve el equipo y lo deja Disponible.
  Future<void> _devolver() async {
    if (_procesando) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Devolver equipo'),
        content: const Text(
          'El equipo quedará disponible y sin responsable. Se registrará '
          'el movimiento de Devolución.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Devolver'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    await _ejecutar(
      () => InventarioService.devolverEquipo(equipoId: _equipo.id!),
    );
  }

  // Pide otra ubicación y registra el Traslado.
  Future<void> _trasladar() async {
    if (_procesando) return;

    final opciones = widget.ubicaciones
        .where((u) => u.id != _equipo.ubicacionId)
        .toList();
    if (opciones.isEmpty) {
      _mensaje('No hay otra ubicación disponible.');
      return;
    }

    int? destinoId = opciones.first.id;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Trasladar equipo'),
        content: DropdownButtonFormField<int>(
          initialValue: destinoId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Nueva ubicación'),
          items: opciones
              .map(
                (u) => DropdownMenuItem(
                  value: u.id,
                  child: Text(u.etiqueta, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (valor) => destinoId = valor,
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
    );

    if (confirmar != true || !mounted) return;

    await _ejecutar(
      () => InventarioService.trasladarEquipo(
        equipoId: _equipo.id!,
        ubicacionId: destinoId!,
      ),
    );
  }

  // Cambia a Baja sin borrar el equipo.
  Future<void> _darBaja() async {
    if (_procesando) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dar de baja'),
        content: const Text(
          'El equipo quedará con estado Baja, pero no se elimina. '
          'Se conservará todo su historial.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Dar de baja'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    await _ejecutar(
      () => InventarioService.darBajaEquipo(equipoId: _equipo.id!),
    );
  }

  Future<void> _ejecutar(
    Future<void> Function() accion, {
    VoidCallback? alTerminar,
  }) async {
    setState(() => _procesando = true);

    try {
      await accion();
      if (!mounted) return;

      await widget.onCambio();
      if (!mounted) return;

      if (alTerminar != null) {
        alTerminar();
        return;
      }

      await _recargar();
      if (!mounted) return;
      _mensaje('Movimiento registrado correctamente.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  // Vuelve a leer el equipo después de un cambio.
  Future<void> _recargar() async {
    final id = _equipo.id;
    if (id == null) return;

    try {
      final actualizado = await InventarioService.obtenerEquipo(id);
      if (!mounted) return;
      setState(() {
        _equipo = actualizado;
        _procesando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _procesando = false);
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del equipo')),
      body: GlassBackground(
        child: Column(
          children: [
            if (_procesando) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: FadeSlideIn(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    GlassCard(
                      color: const Color(0xCC312E81),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Hero(
                                tag: 'equipo-${_equipo.codigo}',
                                child: Container(
                                  width: 62,
                                  height: 62,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Icon(
                                    iconoPorCategoria(_equipo.categoria),
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _equipo.nombre,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _equipo.codigo,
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
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              EstadoChip(estado: _equipo.estado),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: () => mostrarQrDialog(
                                  context,
                                  data: 'EQ|${_equipo.codigo}',
                                  titulo: _equipo.nombre,
                                  subtitulo: _equipo.codigo,
                                ),
                                icon: const Icon(
                                  Icons.qr_code_2,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                label: const Text(
                                  'Etiqueta QR',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GlassCard(
                      child: Column(
                        children: [
                          _fila('Categoría', _equipo.categoria),
                          _divisor(),
                          _fila('Marca', _equipo.marca),
                          _divisor(),
                          _fila('Modelo', _equipo.modelo),
                          _divisor(),
                          _fila(
                            'Número de serie',
                            _equipo.numeroSerie.isEmpty
                                ? 'Sin número de serie'
                                : _equipo.numeroSerie,
                          ),
                          _divisor(),
                          _fila('Ubicación', _equipo.lugar),
                          if (_equipo.responsable != null) ...[
                            _divisor(),
                            _fila('Responsable', _equipo.responsable!),
                          ],
                          if (_equipo.fechaRegistro != null) ...[
                            _divisor(),
                            _fila(
                              'Fecha de registro',
                              fechaCorta(_equipo.fechaRegistro!),
                            ),
                          ],
                          if (_equipo.observaciones != null &&
                              _equipo.observaciones!.isNotEmpty) ...[
                            _divisor(),
                            _fila('Observaciones', _equipo.observaciones!),
                          ],
                          _divisor(),
                          _fila(
                            'Estado',
                            _equipo.estado,
                            color: colorPorEstado(_equipo.estado),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      child: Column(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _procesando ? null : _editar,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar equipo'),
                          ),
                          const SizedBox(height: 8),
                          if (_equipo.estado != 'Baja') ...[
                            OutlinedButton.icon(
                              onPressed: _procesando ? null : _asignar,
                              icon: const Icon(Icons.person_add_alt_1),
                              label: const Text('Asignar responsable'),
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (_equipo.responsableId != null) ...[
                            OutlinedButton.icon(
                              onPressed: _procesando ? null : _devolver,
                              icon: const Icon(Icons.assignment_return),
                              label: const Text('Devolver equipo'),
                            ),
                            const SizedBox(height: 8),
                          ],
                          OutlinedButton.icon(
                            onPressed: _procesando ? null : _trasladar,
                            icon: const Icon(Icons.swap_horiz),
                            label: const Text('Trasladar de ubicación'),
                          ),
                          const SizedBox(height: 8),
                          if (_equipo.estado != 'Baja')
                            OutlinedButton.icon(
                              onPressed: _procesando ? null : _darBaja,
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: naranja,
                              ),
                              label: const Text(
                                'Dar de baja',
                                style: TextStyle(color: naranja),
                              ),
                            ),
                          const Divider(height: 24),
                          TextButton.icon(
                            onPressed: _procesando ? null : _eliminar,
                            icon: const Icon(Icons.delete_outline, color: rojo),
                            label: const Text(
                              'Eliminar equipo',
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

  Widget _fila(String etiqueta, String valor, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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
              style: TextStyle(
                fontSize: 13,
                fontWeight: color == null ? FontWeight.w600 : FontWeight.w800,
                color: color ?? texto,
              ),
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
