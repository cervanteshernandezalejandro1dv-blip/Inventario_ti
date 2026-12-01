import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/catalogo.dart';
import '../models/equipo.dart';
import '../services/inventario_service.dart';
import '../theme/app_colors.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/glass_card.dart';

// Estados permitidos por la base de datos.
const _estados = [
  'Disponible',
  'En uso',
  'En mantenimiento',
  'Baja',
];

// Formulario para crear o editar un equipo.
class RegistrarEquipoScreen extends StatefulWidget {
  final List<Equipo> equipos;
  final List<Categoria> categorias;
  final List<Ubicacion> ubicaciones;
  final List<Responsable> responsables;
  final Equipo? equipoExistente;

  const RegistrarEquipoScreen({
    super.key,
    required this.equipos,
    required this.categorias,
    required this.ubicaciones,
    required this.responsables,
    this.equipoExistente,
  });

  @override
  State<RegistrarEquipoScreen> createState() => _RegistrarEquipoScreenState();
}

class _RegistrarEquipoScreenState extends State<RegistrarEquipoScreen> {
  final _codigo = TextEditingController();
  final _nombre = TextEditingController();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _serie = TextEditingController();
  final _observaciones = TextEditingController();

  int? _categoriaId;
  int? _ubicacionId;
  int _responsableId = 0;
  String? _estado;

  String? _errorCodigo;
  String? _errorSerie;
  String? _errorGeneral;
  bool _guardando = false;

  bool get _editando => widget.equipoExistente != null;
  int? get _idEditando => widget.equipoExistente?.id;

  @override
  void initState() {
    super.initState();
    final equipo = widget.equipoExistente;
    if (equipo != null) {
      _codigo.text = equipo.codigo;
      _nombre.text = equipo.nombre;
      _marca.text = equipo.marca;
      _modelo.text = equipo.modelo;
      _serie.text = equipo.numeroSerie;
      _observaciones.text = equipo.observaciones ?? '';
      _categoriaId = equipo.categoriaId;
      _ubicacionId = equipo.ubicacionId;
      _responsableId = equipo.responsableId ?? 0;
      _estado = equipo.estado;
    }
  }

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    _marca.dispose();
    _modelo.dispose();
    _serie.dispose();
    _observaciones.dispose();
    super.dispose();
  }

  bool get _completo =>
      _codigo.text.trim().isNotEmpty &&
      _nombre.text.trim().isNotEmpty &&
      _marca.text.trim().isNotEmpty &&
      _modelo.text.trim().isNotEmpty &&
      _categoriaId != null &&
      _ubicacionId != null &&
      _estado != null &&
      (_estado == 'En uso' ? _responsableId != 0 : true);

  // Valida duplicados y guarda el equipo en Supabase.
  Future<void> _guardar() async {
    if (!_completo || _guardando) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _guardando = true;
      _errorCodigo = null;
      _errorSerie = null;
      _errorGeneral = null;
    });

    final codigo = _codigo.text.trim();
    final serie = _serie.text.trim();

    final codigoRepetido = widget.equipos.any(
      (e) =>
          e.id != _idEditando &&
          e.codigo.toLowerCase() == codigo.toLowerCase(),
    );
    if (codigoRepetido) {
      setState(() {
        _guardando = false;
        _errorCodigo = 'Ya existe un equipo con ese código.';
      });
      return;
    }

    final serieRepetida = serie.isNotEmpty &&
        widget.equipos.any(
          (e) =>
              e.id != _idEditando &&
              e.numeroSerie.toLowerCase() == serie.toLowerCase(),
        );
    if (serieRepetida) {
      setState(() {
        _guardando = false;
        _errorSerie = 'Ya existe un equipo con ese número de serie.';
      });
      return;
    }

    try {
      if (_editando) {
        await InventarioService.actualizarEquipo(
          id: _idEditando!,
          codigo: codigo,
          nombre: _nombre.text.trim(),
          marca: _marca.text.trim(),
          modelo: _modelo.text.trim(),
          numeroSerie: serie.isEmpty ? null : serie,
          estado: _estado!,
          categoriaId: _categoriaId!,
          ubicacionId: _ubicacionId!,
          responsableId: _estado == 'En uso' && _responsableId != 0
              ? _responsableId
              : null,
          observaciones: _observaciones.text.trim().isEmpty
              ? null
              : _observaciones.text.trim(),
        );
      } else {
        await InventarioService.crearEquipo(
          codigo: codigo,
          nombre: _nombre.text.trim(),
          marca: _marca.text.trim(),
          modelo: _modelo.text.trim(),
          numeroSerie: serie.isEmpty ? null : serie,
          estado: _estado!,
          categoriaId: _categoriaId!,
          ubicacionId: _ubicacionId!,
          responsableId: _estado == 'En uso' && _responsableId != 0
              ? _responsableId
              : null,
          observaciones: _observaciones.text.trim().isEmpty
              ? null
              : _observaciones.text.trim(),
        );
      }

      if (!mounted) return;
      setState(() => _guardando = false);
      await _mostrarExito();
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        if (error.code == '23505') {
          final texto = error.message.toLowerCase();
          if (texto.contains('numero_serie')) {
            _errorSerie = 'Ya existe un equipo con ese número de serie.';
          } else if (texto.contains('codigo')) {
            _errorCodigo = 'Ya existe un equipo con ese código.';
          } else {
            _errorGeneral = 'Ya existe un registro con esos datos.';
          }
        } else {
          _errorGeneral = InventarioService.mensajeError(error);
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _errorGeneral = InventarioService.mensajeError(error);
      });
    }
  }

  Future<void> _mostrarExito() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(_editando ? 'Equipo actualizado' : 'Equipo guardado'),
          content: Text(
            _editando
                ? 'Los cambios se guardaron en Supabase. Si cambió la '
                    'ubicación o el responsable, también se registró el '
                    'movimiento correspondiente.'
                : 'El equipo se guardó en Supabase junto con su movimiento '
                    'de Entrada.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Entendido'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar equipo' : 'Registrar equipo'),
      ),
      body: GlassBackground(
        child: FadeSlideIn(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              GlassCard(
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: gradienteBoton,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _editando ? Icons.edit_outlined : Icons.add_box_outlined,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _editando ? 'Editar equipo' : 'Nuevo equipo',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            _editando
                                ? 'Actualiza los datos y guarda los cambios.'
                                : 'Completa los datos para agregarlo.',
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
              GlassCard(
                child: Column(
                  children: [
                    _campo(
                      'Código',
                      Icons.qr_code_2,
                      _codigo,
                      hint: 'TI-010',
                      maxLength: 30,
                      errorText: _errorCodigo,
                      mayusculas: true,
                      onChanged: () => setState(() => _errorCodigo = null),
                    ),
                    _campo(
                      'Nombre',
                      Icons.inventory_2_outlined,
                      _nombre,
                      hint: 'CPU Dell OptiPlex',
                      maxLength: 150,
                    ),
                    _selectorCategoria(),
                    _campo(
                      'Marca',
                      Icons.business_outlined,
                      _marca,
                      hint: 'Dell',
                      maxLength: 100,
                    ),
                    _campo(
                      'Modelo',
                      Icons.memory_outlined,
                      _modelo,
                      hint: 'OptiPlex 7060',
                      maxLength: 100,
                    ),
                    _campo(
                      'Número de serie (opcional)',
                      Icons.pin_outlined,
                      _serie,
                      hint: 'PRAC-CPU-010',
                      maxLength: 100,
                      errorText: _errorSerie,
                      mayusculas: true,
                      onChanged: () => setState(() => _errorSerie = null),
                    ),
                    _selectorUbicacion(),
                    _selectorEstado(),
                    _selectorResponsable(),
                    _campo(
                      'Observaciones',
                      Icons.notes_outlined,
                      _observaciones,
                      hint: 'Opcional',
                      maxLength: 500,
                      lineas: 2,
                    ),
                  ],
                ),
              ),
              if (_errorGeneral != null) ...[
                const SizedBox(height: 12),
                GlassCard(
                  color: const Color(0xFFFEF2F2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: rojo, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorGeneral!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: rojo,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: _completo ? gradienteBoton : null,
                        color: _completo ? null : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: _completo ? sombraBoton : null,
                      ),
                      child: FilledButton(
                        onPressed:
                            _completo && !_guardando ? _guardar : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _guardando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_editando ? 'Actualizar' : 'Guardar'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _guardando
                          ? null
                          : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectorCategoria() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: _categoriaId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Categoría',
          prefixIcon: Icon(Icons.category_outlined, size: 20),
        ),
        hint: const Text('Selecciona una categoría'),
        items: widget.categorias
            .map(
              (c) => DropdownMenuItem<int>(
                value: c.id,
                child: Text(c.nombre),
              ),
            )
            .toList(),
        onChanged: (valor) => setState(() => _categoriaId = valor),
      ),
    );
  }

  Widget _selectorUbicacion() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: _ubicacionId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Ubicación',
          prefixIcon: Icon(Icons.place_outlined, size: 20),
        ),
        hint: const Text('Selecciona una ubicación'),
        items: widget.ubicaciones
            .map(
              (u) => DropdownMenuItem<int>(
                value: u.id,
                child: Text(u.etiqueta, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (valor) => setState(() => _ubicacionId = valor),
      ),
    );
  }

  Widget _selectorResponsable() {
    if (_estado != 'En uso') {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          'El responsable se asigna cuando el estado es En uso.',
          style: TextStyle(
            fontSize: 11.5,
            color: textoSecundario,
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        initialValue: _responsableId == 0 ? null : _responsableId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Responsable',
          prefixIcon: Icon(Icons.person_outline, size: 20),
        ),
        hint: const Text('Selecciona un responsable'),
        items: widget.responsables
            .map(
              (r) => DropdownMenuItem<int>(
                value: r.id,
                child: Text(
                  '${r.nombre} (${r.numeroEmpleado})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (valor) =>
            setState(() => _responsableId = valor ?? 0),
      ),
    );
  }

  Widget _selectorEstado() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: _estado,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Estado',
          prefixIcon: Icon(Icons.toggle_on_outlined, size: 20),
        ),
        hint: const Text('Selecciona un estado'),
        items: _estados
            .map(
              (e) => DropdownMenuItem<String>(
                value: e,
                child: Text(e),
              ),
            )
            .toList(),
        onChanged: (valor) {
          setState(() {
            _estado = valor;
            // Solo los equipos En uso llevan responsable.
            if (valor != 'En uso') _responsableId = 0;
          });
        },
      ),
    );
  }

  Widget _campo(
    String etiqueta,
    IconData icono,
    TextEditingController controller, {
    String? hint,
    int? maxLength,
    String? errorText,
    bool mayusculas = false,
    int lineas = 1,
    VoidCallback? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLength: maxLength,
        maxLines: lineas,
        onChanged: (_) {
          setState(() {});
          onChanged?.call();
        },
        textCapitalization: mayusculas
            ? TextCapitalization.characters
            : TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: etiqueta,
          hintText: hint,
          errorText: errorText,
          counterText: '',
          prefixIcon: Icon(icono, size: 20),
        ),
      ),
    );
  }
}
