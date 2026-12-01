// Aquí se evalúa la validación del correo: algo@algo.punto.
bool correoValido(String valor) {
  final correo = valor.trim();
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(correo);
}
