import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/articulo.dart';
import '../models/equipo.dart';
import '../theme/app_colors.dart';
import '../widgets/app_header.dart';
import '../widgets/glass_card.dart';

// Lector de QR con cámara y búsqueda manual.
// Escanear no modifica el inventario: solo abre el detalle.
class EscanearScreen extends StatefulWidget {
  final List<Equipo> equipos;
  final List<Articulo> articulos;
  final List<Existencia> existencias;
  final ValueChanged<Equipo> onAbrirEquipo;
  final void Function(Articulo articulo, int? ubicacionId) onAbrirArticulo;

  const EscanearScreen({
    super.key,
    required this.equipos,
    required this.articulos,
    required this.existencias,
    required this.onAbrirEquipo,
    required this.onAbrirArticulo,
  });

  @override
  State<EscanearScreen> createState() => _EscanearScreenState();
}

class _EscanearScreenState extends State<EscanearScreen> {
  final MobileScannerController _controlador = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _manual = TextEditingController();

  bool _procesando = false;
  String? _errorCamara;

  @override
  void dispose() {
    _manual.dispose();
    _controlador.dispose();
    super.dispose();
  }

  // Recibe lo que leyó la cámara.
  Future<void> _alDetectar(BarcodeCapture captura) async {
    if (_procesando) return;
    final codigo = captura.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (codigo == null || codigo.isEmpty) return;

    await _buscar(codigo);
  }

  // Interpreta EQ|... o ART|... y abre el detalle.
  Future<void> _buscar(String texto) async {
    final codigo = texto.trim();
    if (codigo.isEmpty || _procesando) return;

    setState(() => _procesando = true);
    try {
      await _controlador.stop();
    } catch (_) {}

    if (!mounted) return;

    // Formato EQ|codigo
    if (codigo.startsWith('EQ|')) {
      final valor = codigo.substring(3);
      final equipo = widget.equipos
          .where((e) => e.codigo.toLowerCase() == valor.toLowerCase())
          .firstOrNull;
      if (equipo != null) {
        widget.onAbrirEquipo(equipo);
        _terminar();
        return;
      }
      _error('No se encontró el equipo con código $valor.');
      return;
    }

    // Formato ART|codigo|ubicacionId
    if (codigo.startsWith('ART|')) {
      final partes = codigo.split('|');
      if (partes.length >= 2) {
        final valor = partes[1];
        final ubicacionId =
            partes.length >= 3 ? int.tryParse(partes[2]) : null;
        final articulo = widget.articulos
            .where((a) => a.codigo.toLowerCase() == valor.toLowerCase())
            .firstOrNull;
        if (articulo != null) {
          widget.onAbrirArticulo(articulo, ubicacionId);
          _terminar();
          return;
        }
      }
      _error('No se encontró el artículo del QR.');
      return;
    }

    // Código escrito a mano: busco equipo y luego artículo.
    final equipo = widget.equipos
        .where((e) => e.codigo.toLowerCase() == codigo.toLowerCase())
        .firstOrNull;
    if (equipo != null) {
      widget.onAbrirEquipo(equipo);
      _terminar();
      return;
    }

    final articulo = widget.articulos
        .where((a) => a.codigo.toLowerCase() == codigo.toLowerCase())
        .firstOrNull;
    if (articulo != null) {
      widget.onAbrirArticulo(articulo, null);
      _terminar();
      return;
    }

    _error('No se encontró ningún equipo o artículo con "$codigo".');
  }

  void _terminar() {
    if (!mounted) return;
    setState(() {
      _procesando = false;
      _manual.clear();
    });
    _reiniciarCamara();
  }

  void _error(String mensaje) {
    if (!mounted) return;
    setState(() => _procesando = false);
    _reiniciarCamara();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  Future<void> _reiniciarCamara() async {
    try {
      await _controlador.start();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Column(
        children: [
          const AppHeader(
            titulo: 'Escanear',
            subtitulo: 'Abre el detalle con un QR o un código',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 300,
                      child: _errorCamara != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.no_photography_outlined,
                                      size: 42,
                                      color: textoSecundario,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _errorCamara!,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton(
                                      onPressed: _reiniciarCamara,
                                      child: const Text('Reintentar cámara'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : MobileScanner(
                              controller: _controlador,
                              onDetect: _alDetectar,
                              onDetectError: (error, stack) {
                                if (!mounted) return;
                                setState(() {
                                  _errorCamara =
                                      'No se pudo usar la cámara. Puedes '
                                      'escribir el código abajo.';
                                });
                              },
                            ),
                    ),
                  ),
                ),
                if (_procesando) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(minHeight: 2),
                ],
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Buscar sin cámara',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _manual,
                        textCapitalization: TextCapitalization.characters,
                        onSubmitted: _buscar,
                        decoration: const InputDecoration(
                          labelText: 'Código de equipo o artículo',
                          prefixIcon: Icon(Icons.keyboard),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _procesando
                              ? null
                              : () => _buscar(_manual.text),
                          icon: const Icon(Icons.search),
                          label: const Text('Buscar código'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GlassCard(
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Formatos de etiqueta',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Equipo:  EQ|TI-010\n'
                        'Material: ART|MAT-003|2',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.5,
                          color: textoSecundario,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Escanear no modifica existencias ni equipos.',
                        style: TextStyle(
                          fontSize: 11,
                          color: textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
