import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_colors.dart';

// Etiqueta QR reutilizable. No modifica nada, solo muestra el código.
class QrEtiqueta extends StatelessWidget {
  final String data;
  final String titulo;
  final String subtitulo;
  final double tamano;

  const QrEtiqueta({
    super.key,
    required this.data,
    required this.titulo,
    required this.subtitulo,
    this.tamano = 210,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          titulo,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitulo,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, color: textoSecundario),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: QrImageView(
            data: data,
            version: QrVersions.auto,
            size: tamano,
            padding: EdgeInsets.zero,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Colors.black,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          data,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10.5,
            color: textoSecundario,
          ),
        ),
      ],
    );
  }
}

// Dialog personalizado: AlertDialog usa IntrinsicWidth y puede fallar
// al calcular el tamaño del QR en algunas pantallas.
// Abre el QR en un Dialog de ancho fijo; AlertDialog fallaba.
Future<void> mostrarQrDialog(
  BuildContext context, {
  required String data,
  required String titulo,
  required String subtitulo,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Dialog(
        insetPadding: const EdgeInsets.all(20),
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F2FF),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrEtiqueta(
                    data: data,
                    titulo: titulo,
                    subtitulo: subtitulo,
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cerrar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
