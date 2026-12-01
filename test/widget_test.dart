import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventario_ti/models/articulo.dart';
import 'package:inventario_ti/models/equipo.dart';
import 'package:inventario_ti/models/movimiento.dart';
import 'package:inventario_ti/screens/etiquetas_qr_screen.dart';
import 'package:inventario_ti/screens/inventario_screen.dart';
import 'package:inventario_ti/screens/login_screen.dart';
import 'package:inventario_ti/screens/movimientos_screen.dart';
import 'package:inventario_ti/screens/registro_screen.dart';
import 'package:inventario_ti/services/auth_service.dart';
import 'package:inventario_ti/utils/fecha.dart';
import 'package:inventario_ti/utils/validaciones.dart';
import 'package:inventario_ti/widgets/qr_etiqueta.dart';
import 'package:qr_flutter/qr_flutter.dart';

const _equipoJson = {
  'id': 10,
  'codigo': 'TI-010',
  'nombre': 'Laptop Lenovo',
  'marca': 'Lenovo',
  'modelo': 'ThinkPad E14',
  'numero_serie': 'PRAC-LAP-010',
  'estado': 'Disponible',
  'observaciones': null,
  'categoria_id': 5,
  'ubicacion_id': 4,
  'responsable_id': null,
  'fecha_registro': '2026-11-10T15:30:00+00:00',
  'categorias': {'nombre': 'Laptop'},
  'ubicaciones': {
    'nombre': 'Almacén',
    'sedes': {'nombre': 'Tulancingo'},
  },
  'responsables': null,
};

const _movimientoJson = {
  'id': 3,
  'equipo_id': 10,
  'articulo_id': null,
  'codigo_referencia': 'TI-010',
  'nombre_referencia': 'Laptop Lenovo',
  'tipo': 'Traslado',
  'cantidad': 1,
  'ubicacion_origen_id': 1,
  'ubicacion_destino_id': 2,
  'responsable_origen_id': null,
  'responsable_destino_id': null,
  'usuario_id': null,
  'observaciones': 'Cambio de sede',
  'fecha': '2026-11-12T22:05:00+00:00',
};

// Pruebas automáticas: no usan credenciales reales.
void main() {
  group('Validaciones', () {
    test('correoValido acepta correos correctos y rechaza los malos', () {
      expect(correoValido('demo@inventario.com'), isTrue);
      expect(correoValido('demo@inventario'), isFalse);
      expect(correoValido('demo inventario.com'), isFalse);
      expect(correoValido(''), isFalse);
    });
  });

  // Comprueban cómo se leen los datos de Supabase.
  group('Modelos', () {
    test('Equipo.fromJson lee ubicación, sede y fecha', () {
      final equipo = Equipo.fromJson(_equipoJson);

      expect(equipo.id, 10);
      expect(equipo.categoriaId, 5);
      expect(equipo.ubicacionId, 4);
      expect(equipo.categoria, 'Laptop');
      expect(equipo.ubicacion, 'Almacén');
      expect(equipo.sede, 'Tulancingo');
      expect(equipo.lugar, 'Tulancingo · Almacén');
      expect(equipo.fechaRegistro, isNotNull);
    });

    test('Movimiento.fromJson usa referencias, cantidad y ubicaciones', () {
      final movimiento = Movimiento.fromJson(
        _movimientoJson,
        ubicaciones: const {1: 'Bonfil · Almacén', 2: 'Tulancingo · Oficina'},
      );

      expect(movimiento.codigoReferencia, 'TI-010');
      expect(movimiento.nombreReferencia, 'Laptop Lenovo');
      expect(movimiento.cantidad, 1);
      expect(movimiento.lugar, 'Bonfil · Almacén → Tulancingo · Oficina');
      expect(movimiento.fecha, isNotNull);
    });

    test('Existencia.fromJson calcula el stock bajo', () {
      final existencia = Existencia.fromJson(const {
        'id': 1,
        'articulo_id': 5,
        'ubicacion_id': 2,
        'cantidad': 3,
        'stock_minimo': 5,
        'articulos': {
          'codigo': 'MAT-001',
          'nombre': 'Tóner negro',
          'unidad_medida': 'Pieza',
        },
        'ubicaciones': {
          'nombre': 'Almacén',
          'sedes': {'nombre': 'Bonfil'},
        },
      });

      expect(existencia.articuloNombre, 'Tóner negro');
      expect(existencia.ubicacion, 'Almacén');
      expect(existencia.sede, 'Bonfil');
      expect(existencia.cantidad, 3);
      expect(existencia.stockBajo, isTrue);
    });

    test('fechaHoraCorta maneja fechas nulas', () {
      expect(fechaHoraCorta(null), '');
      expect(fechaHoraCorta(DateTime(2026, 11, 12, 16, 5)), '12/11/2026 16:05');
    });
  });

  // Simulan respuestas de Auth para no tocar la base real.
  group('Login', () {
    testWidgets('muestra el error controlado y no navega', (tester) async {
      var navego = false;

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            onLogin: (_) => navego = true,
            autenticar: (correo, contrasena) async {
              return const RespuestaAuth.error(
                'Correo o contraseña incorrectos.',
              );
            },
          ),
        ),
      );

      final boton = find.widgetWithText(FilledButton, 'Iniciar sesión');
      expect(tester.widget<FilledButton>(boton).onPressed, isNull);

      await tester.enterText(find.byType(TextField).at(0), 'demo@correo.com');
      await tester.enterText(find.byType(TextField).at(1), '12345678');
      await tester.pump();

      expect(tester.widget<FilledButton>(boton).onPressed, isNotNull);

      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
      expect(navego, isFalse);
    });

    testWidgets('navega solo cuando la autenticación es correcta', (
      tester,
    ) async {
      var navego = false;

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            onLogin: (_) => navego = true,
            autenticar: (correo, contrasena) async {
              return const RespuestaAuth.exito('Sesión iniciada.');
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'demo@correo.com');
      await tester.enterText(find.byType(TextField).at(1), '12345678');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
      await tester.pumpAndSettle();

      expect(navego, isTrue);
    });
  });

  group('Registro', () {
    testWidgets('muestra el error controlado al crear la cuenta', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: RegistroScreen(
            registrar: ({
              required String nombre,
              required String correo,
              required String contrasena,
            }) async {
              return const RespuestaAuth.error(
                'Ya existe una cuenta con ese correo.',
              );
            },
          ),
        ),
      );

      final campos = find.byType(TextField);
      await tester.enterText(campos.at(0), 'Ana López');
      await tester.enterText(campos.at(1), 'ana@correo.com');
      await tester.enterText(campos.at(2), '12345678');
      await tester.enterText(campos.at(3), '12345678');
      await tester.tap(find.byType(Checkbox));
      await tester.pump();

      final boton = find.widgetWithText(FilledButton, 'Crear cuenta');
      await tester.ensureVisible(boton);
      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(find.text('Ya existe una cuenta con ese correo.'), findsOneWidget);
    });
  });

  group('Inventario', () {
    testWidgets('busca equipos y muestra el estado vacío', (tester) async {
      final equipos = [Equipo.fromJson(_equipoJson)];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InventarioScreen(
              equipos: equipos,
              articulos: const [],
              existencias: const [],
              categorias: const [],
              sedes: const [],
              onRegistrarEquipo: () {},
              onRegistrarArticulo: () {},
              onAbrirEquipo: (_) {},
              onAbrirArticulo: (_) {},
              onRecargar: () async {},
              recargando: false,
            ),
          ),
        ),
      );

      expect(find.text('Laptop Lenovo'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'CPU');
      await tester.pumpAndSettle();
      expect(find.text('No hay equipos que coincidan'), findsOneWidget);

      await tester.tap(find.text('Limpiar filtros'));
      await tester.pumpAndSettle();
      expect(find.text('Laptop Lenovo'), findsOneWidget);
    });
  });

  group('Movimientos', () {
    testWidgets('muestra tipo, cantidad, referencia y origen → destino', (
      tester,
    ) async {
      final movimiento = Movimiento.fromJson(
        _movimientoJson,
        ubicaciones: const {1: 'Bonfil · Almacén', 2: 'Tulancingo · Oficina'},
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MovimientosScreen(
              movimientos: [movimiento],
              onInicio: () {},
            ),
          ),
        ),
      );

      expect(find.text('TRASLADO · x1'), findsOneWidget);
      expect(find.text('Laptop Lenovo'), findsOneWidget);
      expect(
        find.text('Bonfil · Almacén → Tulancingo · Oficina'),
        findsOneWidget,
      );
      expect(find.text('12/11/2026 16:05'), findsOneWidget);
    });
  });

  // Revisan que el QR se muestre sin errores de layout.
  group('QR', () {
    testWidgets('la pantalla de etiquetas muestra QRs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final equipo = Equipo.fromJson(_equipoJson);
      final existencia = Existencia.fromJson(const {
        'id': 2,
        'articulo_id': 5,
        'ubicacion_id': 2,
        'cantidad': 8,
        'stock_minimo': 2,
        'articulos': {
          'codigo': 'MAT-001',
          'nombre': 'Tóner negro',
          'unidad_medida': 'Pieza',
        },
        'ubicaciones': {
          'nombre': 'Almacén',
          'sedes': {'nombre': 'Bonfil'},
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          home: EtiquetasQrScreen(
            equipos: [equipo],
            articulos: const [],
            existencias: [existencia],
          ),
        ),
      );

      expect(find.byType(QrImageView), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('abre el diálogo sin errores de layout', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  onPressed: () => mostrarQrDialog(
                    context,
                    data: 'EQ|TI-001',
                    titulo: 'CPU Dell',
                    subtitulo: 'TI-001',
                  ),
                  child: const Text('Ver QR'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ver QR'));
      await tester.pumpAndSettle();

      expect(find.byType(QrImageView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
