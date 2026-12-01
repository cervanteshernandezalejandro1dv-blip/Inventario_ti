// Catálogos que vienen de Supabase.
// Categoría para clasificar equipos y artículos.
class Categoria {
  final int id;
  final String nombre;
  final String? descripcion;

  const Categoria({
    required this.id,
    required this.nombre,
    this.descripcion,
  });

  factory Categoria.fromJson(Map<String, dynamic> json) {
    return Categoria(
      id: (json['id'] as num).toInt(),
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'nombre': nombre,
        'descripcion': descripcion,
      };
}

// Sede física de la organización.
class Sede {
  final int id;
  final String nombre;
  final String? direccion;

  const Sede({
    required this.id,
    required this.nombre,
    this.direccion,
  });

  factory Sede.fromJson(Map<String, dynamic> json) {
    return Sede(
      id: (json['id'] as num).toInt(),
      nombre: json['nombre'] as String,
      direccion: json['direccion'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'nombre': nombre,
        'direccion': direccion,
      };
}

// Lugar dentro de una sede: almacén, oficina, etc.
class Ubicacion {
  final int id;
  final int sedeId;
  final String nombre;
  final String? descripcion;
  final String sede;

  const Ubicacion({
    required this.id,
    required this.sedeId,
    required this.nombre,
    this.descripcion,
    this.sede = '',
  });

  factory Ubicacion.fromJson(Map<String, dynamic> json) {
    final sedeDatos = json['sedes'];
    final sedeMap = sedeDatos is Map<String, dynamic> ? sedeDatos : null;

    return Ubicacion(
      id: (json['id'] as num).toInt(),
      sedeId: (json['sede_id'] as num).toInt(),
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      sede: sedeMap?['nombre'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'sede_id': sedeId,
        'nombre': nombre,
        'descripcion': descripcion,
      };

  String get etiqueta => sede.isEmpty ? nombre : '$sede · $nombre';
}

// Empleado que puede tener equipos asignados.
class Responsable {
  final int id;
  final String numeroEmpleado;
  final String nombre;
  final String? departamento;
  final String? correo;

  const Responsable({
    required this.id,
    required this.numeroEmpleado,
    required this.nombre,
    this.departamento,
    this.correo,
  });

  factory Responsable.fromJson(Map<String, dynamic> json) {
    return Responsable(
      id: (json['id'] as num).toInt(),
      numeroEmpleado: json['numero_empleado'] as String,
      nombre: json['nombre'] as String,
      departamento: json['departamento'] as String?,
      correo: json['correo'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'numero_empleado': numeroEmpleado,
        'nombre': nombre,
        'departamento': departamento,
        'correo': correo,
      };
}
