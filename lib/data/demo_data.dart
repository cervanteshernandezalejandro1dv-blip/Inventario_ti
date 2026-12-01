import '../models/equipo.dart';
import '../models/movimiento.dart';

// Datos de ejemplo solo para pruebas. La app carga todo desde Supabase.
const List<Equipo> equiposDemo = [
  Equipo(
    codigo: 'TI-001',
    nombre: 'CPU Dell OptiPlex',
    categoria: 'CPU',
    marca: 'Dell',
    modelo: 'OptiPlex 7060',
    numeroSerie: 'PRAC-CPU-001',
    ubicacion: 'Almacén',
    sede: 'Bonfil',
    estado: 'Disponible',
  ),
];

final List<Movimiento> movimientosDemo = [
  Movimiento(
    codigoReferencia: 'TI-001',
    nombreReferencia: 'CPU Dell OptiPlex',
    tipo: 'Entrada',
    cantidad: 1,
    fecha: DateTime(2026, 11, 10, 9, 30),
    ubicacionDestino: 'Bonfil · Almacén',
  ),
];
