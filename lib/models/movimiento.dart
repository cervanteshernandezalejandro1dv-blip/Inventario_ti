// Un movimiento del inventario. Conserva el código y nombre de referencia
// aunque el equipo o artículo se elimine después.
class Movimiento {
  final int? id;
  final int? equipoId;
  final int? articuloId;
  final String codigoReferencia;
  final String nombreReferencia;
  final String tipo;
  final int cantidad;

  final int? ubicacionOrigenId;
  final int? ubicacionDestinoId;
  final int? responsableOrigenId;
  final int? responsableDestinoId;
  final String? usuarioId;
  final String? observaciones;
  final DateTime? fecha;

  final String ubicacionOrigen;
  final String ubicacionDestino;
  final String responsableOrigen;
  final String responsableDestino;

  const Movimiento({
    this.id,
    this.equipoId,
    this.articuloId,
    required this.codigoReferencia,
    required this.nombreReferencia,
    required this.tipo,
    required this.cantidad,
    this.ubicacionOrigenId,
    this.ubicacionDestinoId,
    this.responsableOrigenId,
    this.responsableDestinoId,
    this.usuarioId,
    this.observaciones,
    this.fecha,
    this.ubicacionOrigen = '',
    this.ubicacionDestino = '',
    this.responsableOrigen = '',
    this.responsableDestino = '',
  });

  // Muestra origen → destino cuando son diferentes.
  String get lugar {
    if (ubicacionOrigen.isNotEmpty &&
        ubicacionDestino.isNotEmpty &&
        ubicacionOrigen != ubicacionDestino) {
      return '$ubicacionOrigen → $ubicacionDestino';
    }
    final una = ubicacionDestino.isNotEmpty
        ? ubicacionDestino
        : ubicacionOrigen.isNotEmpty
            ? ubicacionOrigen
            : '';
    return una.isEmpty ? 'Sin ubicación' : una;
  }

  // Lee la fila y cambia IDs por nombres cuando se los pasamos.
  factory Movimiento.fromJson(
    Map<String, dynamic> json, {
    Map<int, String> ubicaciones = const {},
    Map<int, String> responsables = const {},
  }) {
    final origenId = (json['ubicacion_origen_id'] as num?)?.toInt();
    final destinoId = (json['ubicacion_destino_id'] as num?)?.toInt();
    final respOrigenId = (json['responsable_origen_id'] as num?)?.toInt();
    final respDestinoId = (json['responsable_destino_id'] as num?)?.toInt();

    return Movimiento(
      id: (json['id'] as num?)?.toInt(),
      equipoId: (json['equipo_id'] as num?)?.toInt(),
      articuloId: (json['articulo_id'] as num?)?.toInt(),
      codigoReferencia: json['codigo_referencia'] as String? ?? '',
      nombreReferencia: json['nombre_referencia'] as String? ?? '',
      tipo: json['tipo'] as String,
      cantidad: (json['cantidad'] as num?)?.toInt() ?? 1,
      ubicacionOrigenId: origenId,
      ubicacionDestinoId: destinoId,
      responsableOrigenId: respOrigenId,
      responsableDestinoId: respDestinoId,
      usuarioId: json['usuario_id'] as String?,
      observaciones: json['observaciones'] as String?,
      fecha: DateTime.tryParse(json['fecha'] as String? ?? '')?.toLocal(),
      ubicacionOrigen: origenId == null ? '' : ubicaciones[origenId] ?? '',
      ubicacionDestino: destinoId == null ? '' : ubicaciones[destinoId] ?? '',
      responsableOrigen:
          respOrigenId == null ? '' : responsables[respOrigenId] ?? '',
      responsableDestino:
          respDestinoId == null ? '' : responsables[respDestinoId] ?? '',
    );
  }
}
