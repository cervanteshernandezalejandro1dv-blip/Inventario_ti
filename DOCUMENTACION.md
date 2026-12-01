# Documentación breve de Inventario TI

## Carpetas

```text
lib/
  main.dart              Conexión a Supabase, tema y arranque
  models/                Equipo, Artículo, Existencia, Movimiento y catálogos
  services/              AuthService e InventarioService
  screens/               Pantallas y navegación
  widgets/               Tarjetas, QR, encabezado y cristal reutilizable
  theme/                 Colores, gradientes y sombras
  utils/                 Fechas, validaciones e iconos
supabase/migraciones/    SQL adicional para ejecutar en Supabase
docs/                    Pruebas manuales y capturas
```

## Modelos

- **Categoria:** id, nombre, descripción.
- **Sede:** id, nombre, dirección.
- **Ubicacion:** id, sede_id, nombre, descripción y nombre de la sede.
- **Responsable:** id, número de empleado, nombre, departamento y correo.
- **Equipo:** id, código, nombre, categoría, marca, modelo, serie (puede ser
  nula/vacía), ubicación, sede, responsable, estado, observaciones y fecha.
  Solo los equipos `En uso` llevan responsable; los demás lo guardan como NULL.
- **Articulo:** id, código, nombre, categoría, marca, modelo, unidad de medida,
  descripción y fecha.
- **Existencia:** artículo, ubicación, sede, cantidad y stock mínimo.
  `stockBajo` se calcula cuando `cantidad <= stock_minimo`.
- **Movimiento:** equipo o artículo, código y nombre de referencia, tipo,
  cantidad, ubicaciones, responsables, usuario, observaciones y fecha.

Todos los `fromJson` convierten las fechas a hora local y aceptan campos nulos
cuando la base los permite.

## Servicios

### AuthService

- `autenticar`: inicia sesión y verifica `autorizado=true`; si no, cierra sesión.
- `registrar`: crea la cuenta en Auth; el perfil queda pendiente.
- `enviarRecuperacion`: envía el enlace.
- `actualizarContrasena`: guarda la nueva contraseña.
- `estaAutorizado`, `nombreActual` y `cerrarSesion`.

### InventarioService

- Lectura: equipos, artículos, existencias, movimientos y catálogos.
- Equipos: crear, actualizar, eliminar, asignar, devolver, trasladar y baja.
- Artículos: crear, actualizar y eliminar con validación de dependencias.
- Stock: entrada, salida y traslado (RPC).
- Catálogos: CRUD de categorías, sedes, ubicaciones y responsables.
- `mensajeError` traduce errores de unicidad, claves foráneas, permisos,
  sesión vencida y cantidades.

## Comunicación con Supabase

1. La app inicia Supabase en `main.dart`.
2. Auth entrega una sesión; `AuthService` consulta el perfil del usuario.
3. `MainShell` carga en paralelo equipos, artículos, existencias y catálogos.
4. Los movimientos se leen después y sus IDs de ubicación/responsable se
   convierten a nombres con los catálogos cargados.
5. Las escrituras de equipos y stock llaman funciones SQL. Las funciones:
   - validan la autorización,
   - usan `auth.uid()` como usuario,
   - modifican la tabla y registran el movimiento en una transacción.
6. La app recarga desde Supabase después de cada operación; no inventa datos
   locales si una consulta falla.

## Funciones SQL

`supabase/migraciones/02_funciones_nueva_base.sql`:

| Función | Para qué sirve |
| --- | --- |
| `crear_equipo` | Equipo + movimiento de Entrada |
| `actualizar_equipo` | Edición + traslado/asignación/devolución/baja |
| `eliminar_equipo` | Elimina y conserva el historial por referencia |
| `asignar_equipo` | Responsable/ubicación + movimiento |
| `devolver_equipo` | Libera responsable + Devolución |
| `trasladar_equipo` | Cambia ubicación + Traslado |
| `dar_baja_equipo` | Estado Baja + movimiento |
| `registrar_entrada_articulo` | Suma stock + Entrada |
| `registrar_salida_articulo` | Resta stock + Salida |
| `registrar_traslado_articulo` | Resta origen, suma destino + Traslado |

Las funciones se ejecutan como `security definer` y verifican
`inventario_autorizado()`; así se pueden modificar existencias y movimientos
aunque la app solo tenga permiso de lectura en esas tablas.

Después de instalar el SQL, `authenticated` conserva solo `SELECT` sobre
`equipos`, `existencias` y `movimientos`. Las escrituras directas a equipos se
revocan; Flutter debe usar las RPC para crear, editar, eliminar, asignar,
devolver, trasladar o dar de baja. Los artículos y catálogos sí usan escrituras
directas porque el esquema lo permite.

## QR

- Equipo: `EQ|<código>`
- Existencia: `ART|<código>|<ubicacion_id>`

El lector busca en las listas cargadas y abre el detalle. No escribe en la base.
Si la cámara falla, se puede escribir el código.

## Diseño

- Fondo degradado lavanda, azul y rosa.
- `GlassCard` con desenfoque, transparencia y borde claro.
- Encabezados con degradado violeta/rosa.
- Navegación inferior: Inicio, Inventario, Escanear, Movimientos y Más.
- Formularios desplazables y botones grandes.
