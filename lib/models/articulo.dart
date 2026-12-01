// Artículo o material del inventario (no es un equipo).
class Articulo {
  final int? id;
  final int? categoriaId;
  final DateTime? fechaRegistro;

  final String codigo;
  final String nombre;
  final String categoria;
  final String marca;
  final String modelo;
  final String unidadMedida;
  final String? descripcion;

  const Articulo({
    this.id,
    this.categoriaId,
    this.fechaRegistro,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.marca,
    required this.modelo,
    required this.unidadMedida,
    this.descripcion,
  });

  factory Articulo.fromJson(Map<String, dynamic> json) {
    final categoriaDatos = json['categorias'];
    final categoriaMap =
        categoriaDatos is Map<String, dynamic> ? categoriaDatos : null;

    return Articulo(
      id: (json['id'] as num?)?.toInt(),
      categoriaId: (json['categoria_id'] as num?)?.toInt(),
      fechaRegistro: DateTime.tryParse(
        json['fecha_registro'] as String? ?? '',
      )?.toLocal(),
      codigo: json['codigo'] as String,
      nombre: json['nombre'] as String,
      categoria: categoriaMap?['nombre'] as String? ?? '',
      marca: json['marca'] as String? ?? '',
      modelo: json['modelo'] as String? ?? '',
      unidadMedida: json['unidad_medida'] as String? ?? '',
      descripcion: json['descripcion'] as String?,
    );
  }
}

// Cantidad de un artículo en una ubicación.
// Cuánto hay de un artículo en una ubicación.
class Existencia {
  final int id;
  final int articuloId;
  final int ubicacionId;
  final int cantidad;
  final int stockMinimo;

  final String articuloCodigo;
  final String articuloNombre;
  final String unidadMedida;
  final String ubicacion;
  final String sede;

  const Existencia({
    required this.id,
    required this.articuloId,
    required this.ubicacionId,
    required this.cantidad,
    required this.stockMinimo,
    required this.articuloCodigo,
    required this.articuloNombre,
    required this.unidadMedida,
    required this.ubicacion,
    required this.sede,
  });

  // Hay que reponer cuando la cantidad llega al mínimo.
  bool get stockBajo => cantidad <= stockMinimo;

  factory Existencia.fromJson(Map<String, dynamic> json) {
    final articuloDatos = json['articulos'];
    final articuloMap =
        articuloDatos is Map<String, dynamic> ? articuloDatos : null;

    final ubicacionDatos = json['ubicaciones'];
    final ubicacionMap =
        ubicacionDatos is Map<String, dynamic> ? ubicacionDatos : null;

    final sedeDatos = ubicacionMap?['sedes'];
    final sedeMap = sedeDatos is Map<String, dynamic> ? sedeDatos : null;

    return Existencia(
      id: (json['id'] as num).toInt(),
      articuloId: (json['articulo_id'] as num).toInt(),
      ubicacionId: (json['ubicacion_id'] as num).toInt(),
      cantidad: (json['cantidad'] as num).toInt(),
      stockMinimo: (json['stock_minimo'] as num?)?.toInt() ?? 0,
      articuloCodigo: articuloMap?['codigo'] as String? ?? '',
      articuloNombre: articuloMap?['nombre'] as String? ?? '',
      unidadMedida: articuloMap?['unidad_medida'] as String? ?? '',
      ubicacion: ubicacionMap?['nombre'] as String? ?? '',
      sede: sedeMap?['nombre'] as String? ?? '',
    );
  }
}
