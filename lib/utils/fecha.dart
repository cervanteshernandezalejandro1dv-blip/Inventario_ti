// Pongo la fecha como dd/mm/aaaa.
String fechaCorta(DateTime fecha) {
  final dia = fecha.day.toString().padLeft(2, '0');
  final mes = fecha.month.toString().padLeft(2, '0');
  return '$dia/$mes/${fecha.year}';
}

// La fecha con hora, ya convertida a la hora local.
String fechaHoraCorta(DateTime? fecha) {
  if (fecha == null) return '';
  final local = fecha.toLocal();
  final hora = local.hour.toString().padLeft(2, '0');
  final minuto = local.minute.toString().padLeft(2, '0');
  return '${fechaCorta(local)} $hora:$minuto';
}
