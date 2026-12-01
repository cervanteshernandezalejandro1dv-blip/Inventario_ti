# Pruebas manuales · Inventario TI

## Antes de probar

1. Ejecutar en Supabase el archivo
   `supabase/migraciones/02_funciones_nueva_base.sql`.
2. Confirmar que las tablas tienen datos.
3. Registrarse en la app y autorizar la cuenta:

```sql
update public.usuarios_autorizados
   set autorizado = true
 where user_id = (
   select id from auth.users where email = 'tu-correo@ejemplo.com'
 );
```

4. Ejecutar `flutter run -d chrome`.

## Lista de pruebas

| # | Prueba | Resultado esperado | Estado |
| --- | --- | --- | --- |
| 1 | Login con contraseña incorrecta | Mensaje “Correo o contraseña incorrectos” | Pendiente |
| 2 | Cuenta sin autorizar | No entra al inventario y avisa que está pendiente | Pendiente |
| 3 | Login autorizado | Entra a Inicio con el nombre del perfil | Pendiente |
| 4 | Conteos | Se ven los equipos, artículos y 20 movimientos cargados | Pendiente |
| 5 | Crear equipo | Aparece al recargar y se crea su movimiento Entrada | Pendiente |
| 6 | Código o serie duplicados | La app marca el campo y no guarda | Pendiente |
| 7 | Editar equipo | Persiste al recargar; si cambia ubicación/responsable hay movimiento | Pendiente |
| 8 | Eliminar equipo | Pide confirmación y elimina; el movimiento conserva código y nombre | Pendiente |
| 9 | Baja de equipo | Cambia a Baja sin eliminar y conserva historial | Pendiente |
| 10 | Crear artículo | Aparece en el apartado Artículos | Pendiente |
| 11 | Entrada de artículo | Suma existencia y crea movimiento Entrada | Pendiente |
| 12 | Salida mayor al stock | Se rechaza con mensaje claro | Pendiente |
| 13 | Traslado de artículo | Resta en origen, suma en destino y crea Traslado | Pendiente |
| 14 | Stock bajo | Aparece en Inicio cuando cantidad <= mínimo | Pendiente |
| 15 | QR de equipo | Abre el detalle correcto; no modifica datos | Pendiente |
| 16 | QR de existencia | Abre el artículo y resalta la ubicación | Pendiente |
| 17 | Cámara bloqueada | Se puede buscar el código manualmente | Pendiente |
| 18 | Catálogo con dependencias | No se elimina y explica que tiene registros relacionados | Pendiente |
| 19 | Cerrar sesión | Regresa a Bienvenida y Atrás no vuelve al área privada | Pendiente |
| 20 | Error de conexión | Muestra Reintentar y no inventa datos | Pendiente |

## Casos adicionales de las reglas nuevas

| # | Prueba | Resultado esperado |
| --- | --- | --- |
| 21 | Asignar a un equipo en Baja | La RPC rechaza la operación |
| 22 | Asignar a un equipo En mantenimiento | La RPC rechaza la operación |
| 23 | Asignar sin responsable | La RPC rechaza la operación |
| 24 | Asignar al mismo responsable | La RPC rechaza la operación |
| 25 | Devolver un equipo Disponible | La RPC rechaza la operación |
| 26 | Devolver un equipo en Baja | No lo reactiva |
| 27 | Guardar En uso sin responsable | La app y SQL lo rechazan |
| 28 | Guardar Disponible con responsable | La app envía NULL; SQL lo valida |
| 29 | Equipo sin número de serie | Se guarda con `NULL` y no choca con el único |
| 30 | Escritura directa a equipos | Falla: solo quedó SELECT; se usa RPC |

## Conteos

Según los datos entregados, `movimientos` tiene 20 registros porque incluye las
entradas iniciales de equipos y artículos. No se eliminó historial para
ajustarlo. La verificación de conteos requiere una cuenta autorizada.

`usuarios_autorizados` todavía necesita cuentas de prueba reales. No se
insertaron UUID inventados ni credenciales directamente en `auth.users`.

## Capturas

Las capturas del reporte se guardan fuera del repositorio para no subir
imágenes que no forman parte de la app.

Faltan capturas de las pantallas privadas (Inicio, Inventario, detalle, stock,
movimientos y QR) porque requieren una cuenta autorizada. No se generaron
capturas falsas.

## Comprobado sin cuenta autorizada

- `flutter analyze`: sin problemas.
- `flutter test`: 12 pruebas aprobadas.
- `flutter build web`: compila.
- Onboarding y login visibles en Chrome.
- Login con credenciales incorrectas contra la instancia nueva.
- Pantalla de nueva contraseña al abrir `#type=recovery`.
