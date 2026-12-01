import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/articulo.dart';
import '../models/catalogo.dart';
import '../services/inventario_service.dart';
import '../theme/app_colors.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/glass_card.dart';

// Formulario del catálogo de artículos.
// Formulario para crear o editar un artículo del catálogo.
class RegistrarArticuloScreen extends StatefulWidget {
  final List<Articulo> articulos;
  final List<Categoria> categorias;
  final Articulo? articuloExistente;

  const RegistrarArticuloScreen({
    super.key,
    required this.articulos,
    required this.categorias,
    this.articuloExistente,
  });

  @override
  State<RegistrarArticuloScreen> createState() =>
      _RegistrarArticuloScreenState();
}

class _RegistrarArticuloScreenState extends State<RegistrarArticuloScreen> {
  final _codigo = TextEditingController();
  final _nombre = TextEditingController();
  final _marca = TextEditingController();
  final _modelo = TextEditingController();
  final _unidad = TextEditingController();
  final _descripcion = TextEditingController();

  int? _categoriaId;
  String? _errorCodigo;
  String? _errorGeneral;
  bool _guardando = false;

  bool get _editando => widget.articuloExistente != null;
  int? get _idEditando => widget.articuloExistente?.id;

  @override
  void initState() {
    super.initState();
    final articulo = widget.articuloExistente;
    if (articulo != null) {
      _codigo.text = articulo.codigo;
      _nombre.text = articulo.nombre;
      _marca.text = articulo.marca;
      _modelo.text = articulo.modelo;
      _unidad.text = articulo.unidadMedida;
      _descripcion.text = articulo.descripcion ?? '';
      _categoriaId = articulo.categoriaId;
    }
  }

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    _marca.dispose();
    _modelo.dispose();
    _unidad.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  bool get _completo =>
      _codigo.text.trim().isNotEmpty &&
      _nombre.text.trim().isNotEmpty &&
      _marca.text.trim().isNotEmpty &&
      _modelo.text.trim().isNotEmpty &&
      _unidad.text.trim().isNotEmpty &&
      _categoriaId != null;

  // Valida el código y guarda el artículo.
  Future<void> _guardar() async {
    if (!_completo || _guardando) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _guardando = true;
      _errorCodigo = null;
      _errorGeneral = null;
    });

    final codigo = _codigo.text.trim();
    final repetido = widget.articulos.any(
      (a) =>
          a.id != _idEditando &&
          a.codigo.toLowerCase() == codigo.toLowerCase(),
    );

    if (repetido) {
      setState(() {
        _guardando = false;
        _errorCodigo = 'Ya existe un artículo con ese código.';
      });
      return;
    }

    try {
      if (_editando) {
        await InventarioService.actualizarArticulo(
          id: _idEditando!,
          codigo: codigo,
          nombre: _nombre.text.trim(),
          categoriaId: _categoriaId!,
          marca: _marca.text.trim(),
          modelo: _modelo.text.trim(),
          unidadMedida: _unidad.text.trim(),
          descripcion: _descripcion.text.trim().isEmpty
              ? null
              : _descripcion.text.trim(),
        );
      } else {
        await InventarioService.crearArticulo(
          codigo: codigo,
          nombre: _nombre.text.trim(),
          categoriaId: _categoriaId!,
          marca: _marca.text.trim(),
          modelo: _modelo.text.trim(),
          unidadMedida: _unidad.text.trim(),
          descripcion: _descripcion.text.trim().isEmpty
              ? null
              : _descripcion.text.trim(),
        );
      }

      if (!mounted) return;
      setState(() => _guardando = false);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(_editando ? 'Artículo actualizado' : 'Artículo guardado'),
          content: const Text(
            'Los datos se guardaron en Supabase. Las existencias se '
            'administran desde el detalle del artículo.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        if (error.code == '23505') {
          _errorCodigo = 'Ya existe un artículo con ese código.';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar artículo' : 'Registrar artículo'),
      ),
      body: GlassBackground(
        child: FadeSlideIn(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              GlassCard(
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined,
                        color: morado, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _editando ? 'Editar artículo' : 'Nuevo artículo',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'El stock se registra por ubicación.',
                            style: TextStyle(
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
                      hint: 'MAT-010',
                      maxLength: 30,
                      errorText: _errorCodigo,
                      mayusculas: true,
                      onChanged: () => setState(() => _errorCodigo = null),
                    ),
                    _campo(
                      'Nombre',
                      Icons.inventory_outlined,
                      _nombre,
                      hint: 'Tóner negro',
                      maxLength: 150,
                    ),
                    _selectorCategoria(),
                    _campo(
                      'Marca',
                      Icons.business_outlined,
                      _marca,
                      hint: 'HP',
                      maxLength: 100,
                    ),
                    _campo(
                      'Modelo',
                      Icons.memory_outlined,
                      _modelo,
                      hint: 'CF258A',
                      maxLength: 100,
                    ),
                    _campo(
                      'Unidad de medida',
                      Icons.straighten,
                      _unidad,
                      hint: 'Pieza, caja, litro…',
                      maxLength: 50,
                    ),
                    _campo(
                      'Descripción',
                      Icons.notes_outlined,
                      _descripcion,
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
                  child: Text(
                    _errorGeneral!,
                    style: const TextStyle(color: rojo, fontSize: 12.5),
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
                      onPressed:
                          _guardando ? null : () => Navigator.pop(context),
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
