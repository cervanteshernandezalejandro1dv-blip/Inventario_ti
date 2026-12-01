import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/articulo.dart';
import '../models/catalogo.dart';
import '../models/equipo.dart';
import '../models/movimiento.dart';
import '../services/auth_service.dart';
import '../services/inventario_service.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import 'bienvenida_screen.dart';
import 'catalogos_screen.dart';
import 'detalle_articulo_screen.dart';
import 'detalle_equipo_screen.dart';
import 'escanear_screen.dart';
import 'estados_demo_screen.dart';
import 'etiquetas_qr_screen.dart';
import 'inicio_screen.dart';
import 'inventario_screen.dart';
import 'mas_screen.dart';
import 'movimientos_screen.dart';
import 'registrar_articulo_screen.dart';
import 'registrar_equipo_screen.dart';

// Navegación principal y carga de datos reales de Supabase.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _indice = 0;

  bool _cargando = true;
  bool _recargando = false;
  bool _sesionVencida = false;
  String? _error;
  String _usuario = '';

  List<Equipo> _equipos = [];
  List<Articulo> _articulos = [];
  List<Existencia> _existencias = [];
  List<Movimiento> _movimientos = [];
  List<Categoria> _categorias = [];
  List<Sede> _sedes = [];
  List<Ubicacion> _ubicaciones = [];
  List<Responsable> _responsables = [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  // Carga todo el inventario desde Supabase.
  Future<void> _cargar({bool mostrarCarga = true}) async {
    if (!mounted) return;

    setState(() {
      if (mostrarCarga) _cargando = true;
      _recargando = !mostrarCarga;
      _error = null;
    });

    try {
      final resultados = await Future.wait<dynamic>([
        InventarioService.cargarEquipos(),
        InventarioService.cargarArticulos(),
        InventarioService.cargarExistencias(),
        InventarioService.cargarCategorias(),
        InventarioService.cargarSedes(),
        InventarioService.cargarUbicaciones(),
        InventarioService.cargarResponsables(),
      ]);

      final ubicaciones = resultados[5] as List<Ubicacion>;
      final responsables = resultados[6] as List<Responsable>;

      final movimientos = await InventarioService.cargarMovimientos(
        ubicaciones: {for (final u in ubicaciones) u.id: u.etiqueta},
        responsables: {for (final r in responsables) r.id: r.nombre},
      );

      final usuario = await AuthService.nombreActual();

      if (!mounted) return;

      setState(() {
        _equipos = resultados[0] as List<Equipo>;
        _articulos = resultados[1] as List<Articulo>;
        _existencias = resultados[2] as List<Existencia>;
        _categorias = resultados[3] as List<Categoria>;
        _sedes = resultados[4] as List<Sede>;
        _ubicaciones = ubicaciones;
        _responsables = responsables;
        _movimientos = movimientos;
        _usuario = usuario;
        _cargando = false;
        _recargando = false;
        _sesionVencida = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _recargando = false;
        _error = InventarioService.mensajeError(error);
        _sesionVencida = InventarioService.esSesionVencida(error);
      });
    }
  }

  // Abre el formulario de equipo y recarga si guardó.
  Future<void> _abrirRegistrarEquipo({Equipo? equipo}) async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegistrarEquipoScreen(
          equipos: _equipos,
          categorias: _categorias,
          ubicaciones: _ubicaciones,
          responsables: _responsables,
          equipoExistente: equipo,
        ),
      ),
    );

    if (guardado == true) await _cargar(mostrarCarga: false);
  }

  // Abre el formulario de artículo y recarga si guardó.
  Future<void> _abrirRegistrarArticulo({Articulo? articulo}) async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RegistrarArticuloScreen(
          articulos: _articulos,
          categorias: _categorias,
          articuloExistente: articulo,
        ),
      ),
    );

    if (guardado == true) await _cargar(mostrarCarga: false);
  }

  // Abre el detalle y recarga al volver.
  Future<void> _abrirDetalleEquipo(Equipo equipo) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetalleEquipoScreen(
          equipo: equipo,
          equipos: _equipos,
          categorias: _categorias,
          ubicaciones: _ubicaciones,
          responsables: _responsables,
          onCambio: () => _cargar(mostrarCarga: false),
        ),
      ),
    );
    if (mounted) await _cargar(mostrarCarga: false);
  }

  Future<void> _abrirDetalleArticulo(
    Articulo articulo, {
    int? ubicacionId,
  }) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetalleArticuloScreen(
          articulo: articulo,
          articulos: _articulos,
          categorias: _categorias,
          ubicaciones: _ubicaciones,
          ubicacionDestacada: ubicacionId,
          onCambio: () => _cargar(mostrarCarga: false),
        ),
      ),
    );
    if (mounted) await _cargar(mostrarCarga: false);
  }

  // Abre los catálogos y recarga al volver.
  Future<void> _abrirCatalogos() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CatalogosScreen(onCambio: _cargar),
      ),
    );
    if (mounted) await _cargar(mostrarCarga: false);
  }

  void _abrirEstadosDemo() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EstadosDemoScreen()),
    );
  }

  // Abre la pantalla con todas las etiquetas QR.
  void _abrirEtiquetasQr() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EtiquetasQrScreen(
          equipos: _equipos,
          articulos: _articulos,
          existencias: _existencias,
        ),
      ),
    );
  }

  // Pide confirmación y cierra Supabase Auth.
  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('¿Deseas cerrar sesión?'),
          content: const Text(
            'Tendrás que volver a escribir tu correo y contraseña.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (confirmar != true || !mounted) return;

    try {
      await AuthService.cerrarSesion();
    } catch (_) {
      // Aunque falle la red, regresamos al inicio público.
    }
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
      (route) => false,
    );
  }

  Future<void> _volverAlLogin() async {
    try {
      await AuthService.cerrarSesion();
    } catch (_) {}
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const BienvenidaScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        body: GlassBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 14),
                Text('Cargando inventario…'),
              ],
            ),
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        body: GlassBackground(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _sesionVencida ? Icons.lock_clock : Icons.cloud_off,
                      size: 56,
                      color: textoSecundario,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    if (!_sesionVencida)
                      FilledButton.icon(
                        onPressed: () => _cargar(),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Reintentar'),
                      ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _volverAlLogin,
                      child: const Text('Volver a iniciar sesión'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _indice,
        children: [
          InicioScreen(
            usuario: _usuario,
            equipos: _equipos,
            articulos: _articulos,
            existencias: _existencias,
            movimientos: _movimientos,
            onVerInventario: () => setState(() => _indice = 1),
            onEscanear: () => setState(() => _indice = 2),
            onVerMovimientos: () => setState(() => _indice = 3),
            onRegistrarEquipo: () => _abrirRegistrarEquipo(),
          ),
          InventarioScreen(
            equipos: _equipos,
            articulos: _articulos,
            existencias: _existencias,
            categorias: _categorias,
            sedes: _sedes,
            onRegistrarEquipo: () => _abrirRegistrarEquipo(),
            onRegistrarArticulo: () => _abrirRegistrarArticulo(),
            onAbrirEquipo: _abrirDetalleEquipo,
            onAbrirArticulo: _abrirDetalleArticulo,
            onRecargar: () => _cargar(mostrarCarga: false),
            recargando: _recargando,
          ),
          // La cámara solo se crea cuando se abre la pestaña Escanear.
          if (_indice == 2)
            EscanearScreen(
              equipos: _equipos,
              articulos: _articulos,
              existencias: _existencias,
              onAbrirEquipo: _abrirDetalleEquipo,
              onAbrirArticulo: (articulo, ubicacionId) =>
                  _abrirDetalleArticulo(
                articulo,
                ubicacionId: ubicacionId,
              ),
            )
          else
            const SizedBox.shrink(),
          MovimientosScreen(
            movimientos: _movimientos,
            onInicio: () => setState(() => _indice = 0),
          ),
          MasScreen(
            usuario: _usuario,
            correo: Supabase.instance.client.auth.currentUser?.email ?? '',
            onCatalogos: _abrirCatalogos,
            onEtiquetas: _abrirEtiquetasQr,
            onEstadosDemo: _abrirEstadosDemo,
            onCerrarSesion: _cerrarSesion,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white.withValues(alpha: 0.86),
        selectedIndex: _indice,
        onDestinationSelected: (indice) {
          setState(() => _indice = indice);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Inventario',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Escanear',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz),
            label: 'Movimientos',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz),
            label: 'Más',
          ),
        ],
      ),
    );
  }
}
