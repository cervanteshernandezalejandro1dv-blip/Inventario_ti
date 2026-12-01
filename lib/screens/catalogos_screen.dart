import 'package:flutter/material.dart';

import '../models/catalogo.dart';
import '../services/inventario_service.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

// Catálogos: categorías, sedes, ubicaciones y responsables.
// Catálogos: categorías, sedes, ubicaciones y responsables.
class CatalogosScreen extends StatefulWidget {
  final Future<void> Function() onCambio;

  const CatalogosScreen({super.key, required this.onCambio});

  @override
  State<CatalogosScreen> createState() => _CatalogosScreenState();
}

class _CatalogosScreenState extends State<CatalogosScreen> {
  int _tab = 0;
  bool _cargando = true;

  List<Categoria> _categorias = [];
  List<Sede> _sedes = [];
  List<Ubicacion> _ubicaciones = [];
  List<Responsable> _responsables = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  // Carga los cuatro catálogos al abrir la pantalla.
  Future<void> _cargar() async {
    try {
      final resultados = await Future.wait<dynamic>([
        InventarioService.cargarCategorias(),
        InventarioService.cargarSedes(),
        InventarioService.cargarUbicaciones(),
        InventarioService.cargarResponsables(),
      ]);
      if (!mounted) return;
      setState(() {
        _categorias = resultados[0] as List<Categoria>;
        _sedes = resultados[1] as List<Sede>;
        _ubicaciones = resultados[2] as List<Ubicacion>;
        _responsables = resultados[3] as List<Responsable>;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _cargando = false);
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  Future<void> _despuesDeGuardar() async {
    await _cargar();
    await widget.onCambio();
  }

  void _mensaje(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(texto)),
    );
  }

  // Abre el formulario del catálogo seleccionado.
  Future<void> _agregar() async {
    switch (_tab) {
      case 0:
        final datos = await _dialogoCategoria();
        if (datos == null) return;
        try {
          await InventarioService.crearCategoria(
            datos['nombre']!,
            datos['descripcion'],
          );
          await _despuesDeGuardar();
        } catch (error) {
          _mensaje(InventarioService.mensajeError(error));
        }
      case 1:
        final datos = await _dialogoSede();
        if (datos == null) return;
        try {
          await InventarioService.crearSede(
            datos['nombre']!,
            datos['direccion'],
          );
          await _despuesDeGuardar();
        } catch (error) {
          _mensaje(InventarioService.mensajeError(error));
        }
      case 2:
        final datos = await _dialogoUbicacion();
        if (datos == null) return;
        try {
          await InventarioService.crearUbicacion(
            datos['sede_id'] as int,
            datos['nombre'] as String,
            datos['descripcion'] as String?,
          );
          await _despuesDeGuardar();
        } catch (error) {
          _mensaje(InventarioService.mensajeError(error));
        }
      case 3:
        final datos = await _dialogoResponsable();
        if (datos == null) return;
        try {
          await InventarioService.crearResponsable(
            numeroEmpleado: datos['numero_empleado']!,
            nombre: datos['nombre']!,
            departamento: datos['departamento'],
            correo: datos['correo'],
          );
          await _despuesDeGuardar();
        } catch (error) {
          _mensaje(InventarioService.mensajeError(error));
        }
    }
  }

  Future<void> _editarCategoria(Categoria item) async {
    final datos = await _dialogoCategoria(item: item);
    if (datos == null) return;
    try {
      await InventarioService.actualizarCategoria(
        item.id,
        datos['nombre']!,
        datos['descripcion'],
      );
      await _despuesDeGuardar();
    } catch (error) {
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  Future<void> _editarSede(Sede item) async {
    final datos = await _dialogoSede(item: item);
    if (datos == null) return;
    try {
      await InventarioService.actualizarSede(
        item.id,
        datos['nombre']!,
        datos['direccion'],
      );
      await _despuesDeGuardar();
    } catch (error) {
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  Future<void> _editarUbicacion(Ubicacion item) async {
    final datos = await _dialogoUbicacion(item: item);
    if (datos == null) return;
    try {
      await InventarioService.actualizarUbicacion(
        item.id,
        datos['sede_id'] as int,
        datos['nombre'] as String,
        datos['descripcion'] as String?,
      );
      await _despuesDeGuardar();
    } catch (error) {
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  Future<void> _editarResponsable(Responsable item) async {
    final datos = await _dialogoResponsable(item: item);
    if (datos == null) return;
    try {
      await InventarioService.actualizarResponsable(
        id: item.id,
        numeroEmpleado: datos['numero_empleado']!,
        nombre: datos['nombre']!,
        departamento: datos['departamento'],
        correo: datos['correo'],
      );
      await _despuesDeGuardar();
    } catch (error) {
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  // Confirma y explica si el registro tiene dependencias.
  Future<void> _eliminar({
    required String nombre,
    required Future<void> Function() accion,
  }) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar registro'),
        content: Text(
          '¿Seguro que quieres eliminar "$nombre"? Si tiene registros '
          'relacionados no se podrá borrar.',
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

    try {
      await accion();
      await _despuesDeGuardar();
    } catch (error) {
      _mensaje(InventarioService.mensajeError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catálogos')),
      body: GlassBackground(
        child: Column(
          children: [
            SizedBox(
              height: 54,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          const [
                            'Categorías',
                            'Sedes',
                            'Ubicaciones',
                            'Responsables',
                          ][i],
                        ),
                        selected: _tab == i,
                        onSelected: (_) => setState(() => _tab = i),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _cargando
                  ? const Center(child: CircularProgressIndicator())
                  : _lista(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _agregar,
                  icon: const Icon(Icons.add),
                  label: Text(
                    const [
                      'Agregar categoría',
                      'Agregar sede',
                      'Agregar ubicación',
                      'Agregar responsable',
                    ][_tab],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lista() {
    switch (_tab) {
      case 0:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          children: [
            for (final item in _categorias)
              _fila(
                titulo: item.nombre,
                subtitulo: item.descripcion ?? 'Sin descripción',
                onEditar: () => _editarCategoria(item),
                onEliminar: () => _eliminar(
                  nombre: item.nombre,
                  accion: () => InventarioService.eliminarCategoria(item.id),
                ),
              ),
          ],
        );
      case 1:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          children: [
            for (final item in _sedes)
              _fila(
                titulo: item.nombre,
                subtitulo: item.direccion ?? 'Sin dirección',
                onEditar: () => _editarSede(item),
                onEliminar: () => _eliminar(
                  nombre: item.nombre,
                  accion: () => InventarioService.eliminarSede(item.id),
                ),
              ),
          ],
        );
      case 2:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          children: [
            for (final item in _ubicaciones)
              _fila(
                titulo: item.nombre,
                subtitulo:
                    '${item.sede}${item.descripcion == null ? '' : ' · ${item.descripcion}'}',
                onEditar: () => _editarUbicacion(item),
                onEliminar: () => _eliminar(
                  nombre: item.nombre,
                  accion: () => InventarioService.eliminarUbicacion(item.id),
                ),
              ),
          ],
        );
      default:
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          children: [
            for (final item in _responsables)
              _fila(
                titulo: item.nombre,
                subtitulo:
                    '${item.numeroEmpleado} · ${item.departamento ?? 'Sin departamento'}',
                onEditar: () => _editarResponsable(item),
                onEliminar: () => _eliminar(
                  nombre: item.nombre,
                  accion: () =>
                      InventarioService.eliminarResponsable(item.id),
                ),
              ),
          ],
        );
    }
  }

  Widget _fila({
    required String titulo,
    required String subtitulo,
    required VoidCallback onEditar,
    required VoidCallback onEliminar,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Editar',
              onPressed: onEditar,
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              tooltip: 'Eliminar',
              onPressed: onEliminar,
              icon: const Icon(Icons.delete_outline, color: rojo, size: 20),
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _dialogoCategoria({
    Categoria? item,
  }) async {
    final nombre = TextEditingController(text: item?.nombre ?? '');
    final descripcion =
        TextEditingController(text: item?.descripcion ?? '');
    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item == null ? 'Nueva categoría' : 'Editar categoría'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombre,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descripcion,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                hintText: 'Opcional',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, {
              'nombre': nombre.text.trim(),
              'descripcion': descripcion.text.trim().isEmpty
                  ? null
                  : descripcion.text.trim(),
            }),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    nombre.dispose();
    descripcion.dispose();
    return resultado;
  }

  Future<Map<String, dynamic>?> _dialogoSede({Sede? item}) async {
    final nombre = TextEditingController(text: item?.nombre ?? '');
    final direccion = TextEditingController(text: item?.direccion ?? '');
    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item == null ? 'Nueva sede' : 'Editar sede'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombre,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: direccion,
              decoration: const InputDecoration(
                labelText: 'Dirección',
                hintText: 'Opcional',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, {
              'nombre': nombre.text.trim(),
              'direccion': direccion.text.trim().isEmpty
                  ? null
                  : direccion.text.trim(),
            }),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    nombre.dispose();
    direccion.dispose();
    return resultado;
  }

  Future<Map<String, dynamic>?> _dialogoUbicacion({Ubicacion? item}) async {
    final nombre = TextEditingController(text: item?.nombre ?? '');
    final descripcion =
        TextEditingController(text: item?.descripcion ?? '');
    int? sedeId = item?.sedeId ??
        (_sedes.isNotEmpty ? _sedes.first.id : null);

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Nueva ubicación' : 'Editar ubicación'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: sedeId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Sede'),
                items: _sedes
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.nombre),
                      ),
                    )
                    .toList(),
                onChanged: (valor) =>
                    setDialogState(() => sedeId = valor),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nombre,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la ubicación',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descripcion,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  hintText: 'Opcional',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: sedeId == null
                  ? null
                  : () => Navigator.pop(dialogContext, {
                        'sede_id': sedeId,
                        'nombre': nombre.text.trim(),
                        'descripcion': descripcion.text.trim().isEmpty
                            ? null
                            : descripcion.text.trim(),
                      }),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    nombre.dispose();
    descripcion.dispose();
    return resultado;
  }

  Future<Map<String, dynamic>?> _dialogoResponsable({
    Responsable? item,
  }) async {
    final numero =
        TextEditingController(text: item?.numeroEmpleado ?? '');
    final nombre = TextEditingController(text: item?.nombre ?? '');
    final departamento =
        TextEditingController(text: item?.departamento ?? '');
    final correo = TextEditingController(text: item?.correo ?? '');

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          item == null ? 'Nuevo responsable' : 'Editar responsable',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numero,
                decoration:
                    const InputDecoration(labelText: 'Número de empleado'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nombre,
                decoration: const InputDecoration(labelText: 'Nombre'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: departamento,
                decoration: const InputDecoration(
                  labelText: 'Departamento',
                  hintText: 'Opcional',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: correo,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo',
                  hintText: 'Opcional',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, {
              'numero_empleado': numero.text.trim(),
              'nombre': nombre.text.trim(),
              'departamento': departamento.text.trim().isEmpty
                  ? null
                  : departamento.text.trim(),
              'correo': correo.text.trim().isEmpty
                  ? null
                  : correo.text.trim(),
            }),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    numero.dispose();
    nombre.dispose();
    departamento.dispose();
    correo.dispose();
    return resultado;
  }
}
