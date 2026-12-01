# Inventario TI

Aplicación Flutter para administrar equipos, artículos y existencias de TI.
Esta versión usa la base nueva de Supabase, con autenticación real, CRUD de
equipos, control de stock por ubicación, movimientos y etiquetas QR.

## Tecnologías

- Flutter + Material 3 (diseño Liquid Glass).
- Supabase Auth y PostgreSQL.
- `supabase_flutter`, `shared_preferences`, `qr_flutter` y `mobile_scanner`.

## Conexión

La conexión está en `lib/main.dart`:

```dart
await Supabase.initialize(
  url: 'https://luhulxicfjkljrbsbzzq.supabase.co',
  publishableKey: 'sb_publishable_dsyNcAuHd6-FO5AW8qICAA_LAtvehZV',
);
```

Es una clave pública. No se usa `service_role` ni contraseñas de la base.

## Pantallas

- Splash, onboarding y bienvenida.
- Login, registro, recuperación y nueva contraseña.
- Inicio: equipos por estado, artículos, stock bajo y movimientos recientes.
- Inventario: equipos y artículos, búsqueda y filtros por sede, categoría y estado.
- Detalle de equipo: datos, QR, editar, asignar, devolver, trasladar, baja y eliminar.
- Detalle de artículo: existencias por ubicación, entradas, salidas, traslados,
  edición, eliminación y QR por existencia.
- Escanear: cámara y búsqueda manual de códigos.
- Movimientos: historial con filtro por tipo.
- Etiquetas QR: lista con vista previa de equipos y existencias.
- Más: etiquetas QR, catálogos y cierre de sesión.
- Catálogos: categorías, sedes, ubicaciones y responsables.

## Base de datos usada

```text
categorias ─┬─ equipos
            └─ articulos
sedes ── ubicaciones ─┬─ equipos
                      ├─ existencias
                      └─ movimientos (origen/destino)
responsables ── equipos y movimientos
auth.users ── usuarios_autorizados
equipos / articulos ── movimientos
articulos ── existencias ── ubicaciones
```

- `equipos.ubicacion_id` es obligatorio; la sede se obtiene desde
  `ubicaciones.sede_id`.
- El número de serie puede quedar vacío: la app lo envía como `NULL` para no
  chocar con la restricción única.
- Solo los equipos `En uso` llevan responsable. Los demás estados lo envían
  como `NULL` y la función SQL lo valida.
- `existencias` tiene una fila por artículo y ubicación.
- `movimientos` conserva `codigo_referencia` y `nombre_referencia` para que el
  historial siga siendo legible aunque se elimine el equipo o artículo.
- Las fechas son `timestamptz`; la app las muestra en hora local.

## SQL adicional necesario

El archivo que debes ejecutar es:

`supabase/migraciones/02_funciones_nueva_base.sql`

Se ejecuta en **Supabase → SQL Editor**. Está dentro de `BEGIN`/`COMMIT`, no
crea ni borra tablas y no modifica los datos existentes. Incluye:

- `inventario_autorizado()` para validar la cuenta.
- `crear_equipo`, `actualizar_equipo`, `eliminar_equipo`.
- `asignar_equipo`, `devolver_equipo`, `trasladar_equipo`, `dar_baja_equipo`.
- `registrar_entrada_articulo`, `registrar_salida_articulo`,
  `registrar_traslado_articulo`.

Las funciones son necesarias porque `existencias` y `movimientos` son de solo
lectura para la app, y porque las escrituras de equipos deben generar su
movimiento en la misma transacción. También se revocan `INSERT`, `UPDATE` y
`DELETE` directos sobre `equipos`; la app usa RPC para todo eso.

El archivo `supabase/obsoletos/01_permisos_base_anterior.sql` pertenece a la
base anterior. **No lo ejecutes en esta base.**

## Autorizar cuentas

El registro crea automáticamente el perfil en `usuarios_autorizados` con
`autorizado = false`. Después de registrar una cuenta, autorízala desde el SQL
Editor:

```sql
update public.usuarios_autorizados
   set autorizado = true
 where user_id = (
   select id from auth.users where email = 'tu-correo@ejemplo.com'
 );
```

No inventes UUID ni insertes usuarios directamente en `auth.users`.

## Recuperación de contraseña

En **Authentication → URL Configuration**:

- Site URL: la dirección de la app.
- Redirect URLs: la misma dirección (por ejemplo `http://localhost:8080`).

En web, el enlace abre la pantalla **Nueva contraseña**. En Android se usa el
esquema `io.supabase.inventario://login-callback`, pero falta registrar el
intent-filter si se compila para celular; esta versión se probó en web.

## QR

Formatos generados:

- Equipo: `EQ|TI-010`
- Existencia de artículo: `ART|MAT-003|2` (código del artículo e id de ubicación)

El QR se puede ver en el detalle de equipo, en cada existencia de artículo y en
la pantalla **Etiquetas QR** (Más). El lector acepta cámara o código manual y
**solo abre el detalle**; no modifica inventario. En web la cámara requiere `localhost` o HTTPS. En Android se agregó
el permiso `CAMERA` al manifest. No se probó cámara en dispositivo físico.

## Conteos de prueba

Según los datos que indicaste, `movimientos` tiene 20 registros por las entradas
iniciales de equipos y artículos. No eliminé historial ni ajusté conteos.

No pude verificar los conteos desde la app porque se necesita una cuenta
autorizada y las políticas RLS están activas. Tampoco creé cuentas ni inventé
UUID. La tabla `usuarios_autorizados` queda pendiente de completar con cuentas
de prueba reales.

## Cómo ejecutar

```bash
flutter pub get
flutter run -d chrome
```

## Funciones implementadas

- Login, registro, recuperación y cambio de contraseña con Supabase Auth.
- Restauración de sesión y verificación de `autorizado=true`.
- Cierre de sesión y bloqueo de pantallas privadas.
- Lectura real de catálogos, equipos, artículos, existencias y movimientos.
- Búsqueda y filtros de inventario.
- CRUD de equipos y artículos.
- Eliminación física de equipos conservando referencias del historial.
- Baja de equipo distinta de eliminación.
- Asignación, devolución y traslado de equipos con movimiento transaccional.
- Entradas, salidas y traslados de artículos con funciones SQL transaccionales.
- Alertas de stock bajo.
- Etiquetas QR y lector con cámara/manual.
- Catálogos con aviso cuando no se puede borrar por dependencias.
- Diseño Liquid Glass con degradado lavanda, azul y rosa.

## Pendientes y límites

- Ejecutar el SQL adicional; sin él fallan las operaciones de equipos y stock.
- Autorizar cuentas reales y completar `usuarios_autorizados`.
- Probar CRUD, stock y QR con una cuenta autorizada en la base nueva.
- Probar la cámara en un dispositivo físico; en web depende del navegador.
- Configurar el esquema profundo de recuperación en Android si se usa allí.
- No hay panel administrativo para autorizar cuentas.

## Verificación

- `flutter analyze`: sin problemas.
- `flutter test`: 12 pruebas aprobadas (validaciones, modelos, login y registro
  controlados, búsqueda y movimientos).
- `flutter build web`: compila.
- En Chrome: onboarding, login con credenciales incorrectas contra la nueva
  instancia y apertura de la pantalla de nueva contraseña con `type=recovery`.

No se probó el CRUD ni el stock contra la base real porque requiere ejecutar el
SQL y usar una cuenta autorizada. No se probó en dispositivo físico.

## Documentos de apoyo

- `GUIA_CODIGO.md`: explicación paso a paso para entender y exponer el código.
- `DOCUMENTACION.md`: carpetas, modelos y comunicación con Supabase.
- `docs/PRUEBAS_MANUALES.md`: lista de pruebas manuales.
- Las capturas del reporte se guardan fuera del repositorio.
