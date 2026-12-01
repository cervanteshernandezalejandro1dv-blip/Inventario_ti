# Guía para entender y explicar Inventario TI

Esta guía está escrita como si alguien viera el proyecto por primera vez.
La idea es poder señalar un archivo y decir qué hace sin memorizar código.

## 1. Cómo arranca la app

1. `main.dart` llama a `WidgetsFlutterBinding.ensureInitialized()`.
2. Revisa si el enlace trae `type=recovery` (recuperación de contraseña).
3. Conecta con Supabase:
   - URL del proyecto,
   - clave pública (`publishableKey`).
4. Lee `shared_preferences` para saber si ya se vio el onboarding.
5. Si viene de recuperación, abre la pantalla de nueva contraseña; si no,
   muestra el Splash.

`MiAppInventario` es el widget raíz. Guarda:
- si ya se vio la introducción,
- si se está en modo recuperación,
- la escucha de eventos de Auth.

## 2. Flujo de pantallas

```text
Splash
  ├─ primera vez → Onboarding 1 → Onboarding 2 → Bienvenida
  ├─ sesión autorizada → MainShell
  └─ sin sesión → Bienvenida → Login → MainShell

MainShell
  ├─ Inicio
  ├─ Inventario
  ├─ Escanear
  ├─ Movimientos
  └─ Más → Catálogos / Etiquetas QR / Estados de ejemplo
```

## 3. Modelos: los moldes de los datos

Un modelo es una clase que representa una fila de la base.

### `models/equipo.dart`
- `Equipo` guarda código, nombre, marca, modelo, serie, categoría, ubicación,
  sede, responsable, estado, observaciones y fecha.
- `fromJson` convierte una fila de Supabase en un objeto.
- `_mapa` resuelve si un join viene como mapa o lista.
- `lugar` devuelve “Sede · Ubicación”.

### `models/articulo.dart`
- `Articulo` es material que no es equipo (tóner, cable, etc.).
- `Existencia` dice cuánto hay de un artículo en una ubicación.
- `stockBajo` compara `cantidad` con `stock_minimo`.

### `models/movimiento.dart`
- Guarda el historial.
- `codigoReferencia` y `nombreReferencia` permiten leer el historial aunque el
  equipo o artículo ya no exista.
- `lugar` arma “origen → destino”.

### `models/catalogo.dart`
- `Categoria`: clasifica equipos y artículos.
- `Sede`: lugar principal.
- `Ubicacion`: lugar dentro de una sede.
- `Responsable`: empleado que puede tener equipos.

Cada modelo tiene `fromJson` y los catálogos tienen `toMap` para guardar.

## 4. Servicios: los que hablan con Supabase

### `services/auth_service.dart`
- `autenticar`: inicia sesión y revisa `autorizado`.
- `estaAutorizado`: consulta `usuarios_autorizados`.
- `registrar`: crea la cuenta real.
- `enviarRecuperacion`: manda el correo.
- `actualizarContrasena`: guarda la nueva contraseña.
- `cerrarSesion`: cierra la sesión.
- `nombreActual`: busca el nombre del perfil.
- `_mensajeAuth`: traduce errores de Supabase a español.

### `services/inventario_service.dart`
Se divide en:

- **Lectura:**
  - `cargarEquipos`, `obtenerEquipo`,
  - `cargarArticulos`, `obtenerArticulo`,
  - `cargarExistencias`, `cargarExistenciasArticulo`,
  - `cargarMovimientos`,
  - `cargarCategorias`, `cargarSedes`, `cargarUbicaciones`,
    `cargarResponsables`.
- **Equipos con RPC:**
  - `crearEquipo`, `actualizarEquipo`, `eliminarEquipo`,
  - `asignarEquipo`, `devolverEquipo`, `trasladarEquipo`, `darBajaEquipo`.
- **Artículos:**
  - `crearArticulo`, `actualizarArticulo`, `eliminarArticulo`.
- **Stock con RPC:**
  - `entradaArticulo`, `salidaArticulo`, `trasladoArticulo`.
- **Catálogos:**
  - crear/editar/eliminar categorías, sedes, ubicaciones y responsables.
- **Errores:**
  - `mensajeError` convierte códigos de Supabase en mensajes claros.
  - `esSesionVencida` detecta si hay que volver a iniciar sesión.

**RPC** significa “función que vive en la base de datos”. Se usan para que el
cambio y su movimiento ocurran en una sola transacción.

## 5. Pantallas

### `splash_screen.dart`
Espera 2 segundos y decide a dónde ir. Revisa la sesión de Supabase y la
autorización. Si la cuenta no está autorizada, cierra sesión y avisa.

### `onboarding_screen.dart`
Dos páginas con imagen, título, descripción, puntos y botón. “Omitir” salta
la introducción.

### `bienvenida_screen.dart`
Presenta la app y el botón Entrar. Lleva al Login.

### `login_screen.dart`
- Campos de correo y contraseña.
- Valida el correo.
- Llama a `AuthService.autenticar`.
- Deshabilita el botón mientras procesa.
- Muestra el error sin revelar detalles internos.

### `registro_screen.dart`
Crea la cuenta real. Explica que queda pendiente de autorización. No crea una
cuenta aprobada automáticamente.

### `recuperar_screen.dart`
Pide el correo y llama a `enviarRecuperacion`.

### `nueva_contrasena_screen.dart`
Se abre desde el enlace del correo. Guarda la nueva contraseña y cierra esa
sesión.

### `main_shell.dart`
Es el centro de la app después del login.
- `_cargar` trae todos los datos.
- `IndexedStack` guarda las 5 pantallas y muestra una.
- La barra inferior cambia el índice.
- Abre formularios, detalles, catálogos y QR.
- Cierra sesión con confirmación.

### `inicio_screen.dart`
- Cuenta equipos por estado.
- Muestra artículos registrados.
- Lista stock bajo.
- Muestra movimientos recientes.
- Accesos rápidos.

### `inventario_screen.dart`
- Dos apartados: Equipos y Artículos.
- Buscador.
- Filtros por categoría, sede y estado.
- Lista tarjetas y botón para agregar.
- `_stockTotal` suma cantidades por artículo.

### `detalle_equipo_screen.dart`
- Datos completos y QR.
- Editar.
- Asignar responsable y ubicación.
- Devolver.
- Trasladar.
- Dar de baja.
- Eliminar.
- Después de cada acción recarga el equipo y avisa a `MainShell`.

### `registrar_equipo_screen.dart`
- Formulario de alta/edición.
- Categoría, ubicación, estado y observaciones.
- Solo muestra responsable cuando el estado es **En uso**.
- Valida duplicados y longitudes.
- Llama a la RPC de crear o actualizar.

### `detalle_articulo_screen.dart`
- Datos del artículo.
- Existencias por ubicación.
- Entrada, salida y traslado.
- QR por existencia.
- Editar y eliminar.

### `registrar_articulo_screen.dart`
Formulario del catálogo de artículos.

### `movimientos_screen.dart`
Línea de tiempo con filtro por tipo. Muestra referencia, cantidad, fecha,
origen/destino, responsable y observaciones.

### `escanear_screen.dart`
- Cámara con `mobile_scanner`.
- Interpreta `EQ|codigo` y `ART|codigo|ubicacion`.
- También permite escribir el código.
- No modifica nada: solo abre el detalle.

### `etiquetas_qr_screen.dart`
Lista los QR de equipos y existencias con vista previa. Se abre desde Más.

### `catalogos_screen.dart`
CRUD de categorías, sedes, ubicaciones y responsables. Si un registro tiene
dependencias, la base no lo deja borrar y la app lo explica.

### `mas_screen.dart`
Menú con catálogos, etiquetas QR, estados de ejemplo y cerrar sesión.

## 6. Widgets reutilizables

- `GlassCard`: tarjeta translúcida con desenfoque.
- `GlassBackground`: fondo degradado.
- `AppHeader`: encabezado con título, subtítulo y acción opcional.
- `EquipoCard`: tarjeta de equipo.
- `ArticuloCard`: tarjeta de artículo con stock.
- `EstadoChip`: etiqueta de estado.
- `FadeSlideIn`: animación de entrada.
- `ModoDemo`: aviso informativo.
- `QrEtiqueta`: genera el QR.
- `mostrarQrDialog`: abre el QR en un Dialog de ancho fijo.

## 7. Tema y utilidades

- `theme/app_colors.dart`: colores, gradientes y sombras.
- `utils/fecha.dart`: fechas en formato local.
- `utils/validaciones.dart`: validación del correo.
- `utils/equipo_ui.dart`: iconos y colores por categoría, estado y movimiento.

## 8. SQL adicional

Archivo: `supabase/migraciones/02_funciones_nueva_base.sql`.

- `inventario_autorizado`: revisa `autorizado=true`.
- `crear_equipo`: equipo + Entrada.
- `actualizar_equipo`: cambios + movimientos.
- `eliminar_equipo`: borra y conserva referencias.
- `asignar_equipo`: Asignación con origen NULL.
- `devolver_equipo`: solo En uso con responsable.
- `trasladar_equipo`: Traslado.
- `dar_baja_equipo`: Baja y quita responsable.
- `registrar_entrada_articulo`, `registrar_salida_articulo`,
  `registrar_traslado_articulo`: stock + movimiento.

El script está dentro de `BEGIN`/`COMMIT`. Revoca escrituras directas a
`equipos`, `existencias` y `movimientos`; por eso Flutter usa RPC.

## 9. QR

- Equipo: `EQ|TI-001`.
- Existencia: `ART|MAT-003|2`.

El QR solo identifica; el lector abre el detalle. No cambia cantidades.

## 10. Pruebas

`test/widget_test.dart` no usa credenciales reales.
- Modelos: leen JSON.
- Login/registro: usan respuestas falsas.
- Inventario: búsqueda y estado vacío.
- Movimientos: formato de la línea de tiempo.
- QR: pantalla y diálogo sin errores de layout.

## 11. Cómo explicarlo en 5 minutos

1. “La app empieza en `main.dart`, que conecta Supabase y muestra el Splash.”
2. “El usuario se registra; la cuenta queda pendiente. Un administrador la
   autoriza en `usuarios_autorizados`.”
3. “Al entrar, `MainShell` carga equipos, artículos, existencias, catálogos y
   movimientos.”
4. “Los modelos convierten las filas en objetos; los servicios separan las
   consultas de las pantallas.”
5. “Para crear un equipo, la app llama a una función SQL que guarda el equipo y
   su movimiento de Entrada juntos.”
6. “Para el stock, las funciones SQL restan/suman existencias y registran el
   movimiento en la misma transacción.”
7. “El diseño usa tarjetas de cristal con desenfoque sobre un degradado.”
8. “Los QR identifican equipos y existencias; el escáner solo abre el detalle.”

## 12. Cosas que debes recordar al exponer

- No digas que el CRUD está probado si no ejecutaste el SQL y no usaste una
  cuenta autorizada.
- El número de serie puede ser nulo; por eso se guarda como NULL.
- Solo los equipos En uso llevan responsable.
- Eliminar un equipo no es lo mismo que darlo de baja.
- `movimientos` conserva código y nombre aunque se elimine el registro.
- Los conteos de prueba (20 movimientos) no se modificaron.
