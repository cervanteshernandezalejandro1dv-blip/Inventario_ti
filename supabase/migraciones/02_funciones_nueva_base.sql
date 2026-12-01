-- ============================================================
-- Inventario TI · Funciones corregidas para la base nueva
-- Ejecutar completo en Supabase → SQL Editor.
-- No crea ni borra tablas ni datos existentes.
-- ============================================================

begin;

-- Ayuda para validar la autorización dentro de las funciones.
-- Devuelve true si la cuenta actual está autorizada.
create or replace function public.inventario_autorizado()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.usuarios_autorizados
    where user_id = auth.uid()
      and autorizado = true
  );
$$;

revoke all on function public.inventario_autorizado() from public;
grant execute on function public.inventario_autorizado() to authenticated;

-- ------------------------------------------------------------
-- EQUIPOS
-- ------------------------------------------------------------

-- Crea el equipo y su movimiento de Entrada en una transacción.
create or replace function public.crear_equipo(
  p_codigo text,
  p_nombre text,
  p_marca text,
  p_modelo text,
  p_numero_serie text,
  p_estado text,
  p_categoria_id integer,
  p_ubicacion_id integer,
  p_responsable_id integer default null,
  p_observaciones text default null
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id bigint;
  v_codigo text := nullif(btrim(p_codigo), '');
  v_nombre text := nullif(btrim(p_nombre), '');
  v_marca text := nullif(btrim(p_marca), '');
  v_modelo text := nullif(btrim(p_modelo), '');
  v_serie text := nullif(btrim(coalesce(p_numero_serie, '')), '');
  v_estado text := nullif(btrim(p_estado), '');
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if v_codigo is null then
    raise exception 'El código es obligatorio.';
  end if;
  if v_nombre is null then
    raise exception 'El nombre es obligatorio.';
  end if;
  if v_marca is null then
    raise exception 'La marca es obligatoria.';
  end if;
  if v_modelo is null then
    raise exception 'El modelo es obligatorio.';
  end if;
  if v_estado is null then
    raise exception 'El estado es obligatorio.';
  end if;
  if p_categoria_id is null then
    raise exception 'Selecciona una categoría.';
  end if;
  if p_ubicacion_id is null then
    raise exception 'Selecciona una ubicación.';
  end if;

  if v_estado not in ('Disponible', 'En uso', 'En mantenimiento', 'Baja') then
    raise exception 'Estado no válido: %', v_estado;
  end if;

  -- Consistencia entre estado y responsable.
  if v_estado = 'En uso' and p_responsable_id is null then
    raise exception 'Un equipo En uso debe tener responsable.';
  end if;
  if v_estado <> 'En uso' and p_responsable_id is not null then
    raise exception 'Solo un equipo En uso puede tener responsable.';
  end if;

  insert into public.equipos (
    codigo, nombre, categoria_id, marca, modelo, numero_serie,
    ubicacion_id, responsable_id, estado, observaciones
  ) values (
    v_codigo, v_nombre, p_categoria_id, v_marca, v_modelo, v_serie,
    p_ubicacion_id, p_responsable_id, v_estado, v_obs
  )
  returning id into v_id;

  insert into public.movimientos (
    equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_destino_id, responsable_destino_id, usuario_id, observaciones
  ) values (
    v_id, v_codigo, v_nombre, 'Entrada', 1,
    p_ubicacion_id, p_responsable_id, auth.uid(),
    coalesce(v_obs, 'Registro inicial del equipo')
  );

  return v_id;
end;
$$;

-- Edita el equipo y registra traslado, asignación, devolución o baja.
create or replace function public.actualizar_equipo(
  p_id integer,
  p_codigo text,
  p_nombre text,
  p_marca text,
  p_modelo text,
  p_numero_serie text,
  p_estado text,
  p_categoria_id integer,
  p_ubicacion_id integer,
  p_responsable_id integer default null,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text := nullif(btrim(p_codigo), '');
  v_nombre text := nullif(btrim(p_nombre), '');
  v_marca text := nullif(btrim(p_marca), '');
  v_modelo text := nullif(btrim(p_modelo), '');
  v_serie text := nullif(btrim(coalesce(p_numero_serie, '')), '');
  v_estado text := nullif(btrim(p_estado), '');
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');

  v_ubicacion_anterior integer;
  v_responsable_anterior integer;
  v_estado_anterior text;
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if v_codigo is null then
    raise exception 'El código es obligatorio.';
  end if;
  if v_nombre is null then
    raise exception 'El nombre es obligatorio.';
  end if;
  if v_marca is null then
    raise exception 'La marca es obligatoria.';
  end if;
  if v_modelo is null then
    raise exception 'El modelo es obligatorio.';
  end if;
  if v_estado is null then
    raise exception 'El estado es obligatorio.';
  end if;
  if p_categoria_id is null then
    raise exception 'Selecciona una categoría.';
  end if;
  if p_ubicacion_id is null then
    raise exception 'Selecciona una ubicación.';
  end if;

  if v_estado not in ('Disponible', 'En uso', 'En mantenimiento', 'Baja') then
    raise exception 'Estado no válido: %', v_estado;
  end if;

  if v_estado = 'En uso' and p_responsable_id is null then
    raise exception 'Un equipo En uso debe tener responsable.';
  end if;
  if v_estado <> 'En uso' and p_responsable_id is not null then
    raise exception 'Solo un equipo En uso puede tener responsable.';
  end if;

  select ubicacion_id, responsable_id, estado
    into v_ubicacion_anterior, v_responsable_anterior, v_estado_anterior
    from public.equipos
   where id = p_id
   for update;

  if not found then
    raise exception 'El equipo no existe.';
  end if;

  update public.equipos
     set codigo = v_codigo,
         nombre = v_nombre,
         marca = v_marca,
         modelo = v_modelo,
         numero_serie = v_serie,
         estado = v_estado,
         categoria_id = p_categoria_id,
         ubicacion_id = p_ubicacion_id,
         responsable_id = p_responsable_id,
         observaciones = v_obs
   where id = p_id;

  if p_ubicacion_id is distinct from v_ubicacion_anterior then
    insert into public.movimientos (
      equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
      ubicacion_origen_id, ubicacion_destino_id, usuario_id, observaciones
    ) values (
      p_id, v_codigo, v_nombre, 'Traslado', 1,
      v_ubicacion_anterior, p_ubicacion_id, auth.uid(),
      coalesce(v_obs, 'Cambio de ubicación al editar el equipo')
    );
  end if;

  if p_responsable_id is distinct from v_responsable_anterior then
    if v_responsable_anterior is not null then
      insert into public.movimientos (
        equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
        ubicacion_origen_id, responsable_origen_id, usuario_id, observaciones
      ) values (
        p_id, v_codigo, v_nombre, 'Devolución', 1,
        v_ubicacion_anterior, v_responsable_anterior, auth.uid(),
        'Devolución del equipo al editar'
      );
    end if;

    if p_responsable_id is not null then
      insert into public.movimientos (
        equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
        ubicacion_destino_id, responsable_origen_id, responsable_destino_id,
        usuario_id, observaciones
      ) values (
        p_id, v_codigo, v_nombre, 'Asignación', 1,
        p_ubicacion_id, v_responsable_anterior, p_responsable_id, auth.uid(),
        'Asignación de responsable al editar el equipo'
      );
    end if;
  end if;

  if v_estado = 'Baja' and v_estado_anterior <> 'Baja' then
    insert into public.movimientos (
      equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
      ubicacion_origen_id, responsable_origen_id, usuario_id, observaciones
    ) values (
      p_id, v_codigo, v_nombre, 'Baja', 1,
      v_ubicacion_anterior, v_responsable_anterior, auth.uid(),
      'Equipo dado de baja al editar el registro'
    );
  end if;
end;
$$;

-- Elimina el equipo; el historial conserva código y nombre.
create or replace function public.eliminar_equipo(p_id integer)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_filas integer;
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  -- El historial conserva código y nombre; solo se suelta la referencia.
  update public.movimientos
     set equipo_id = null
   where equipo_id = p_id;

  delete from public.equipos where id = p_id;
  get diagnostics v_filas = row_count;

  if v_filas = 0 then
    raise exception 'El equipo no existe o ya fue eliminado.';
  end if;
end;
$$;

-- Asigna responsable/ubicación; la Asignación lleva origen NULL.
create or replace function public.asignar_equipo(
  p_equipo_id integer,
  p_responsable_id integer,
  p_ubicacion_id integer,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text;
  v_nombre text;
  v_ubicacion integer;
  v_responsable integer;
  v_estado text;
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_responsable_id is null then
    raise exception 'Selecciona un responsable para asignar el equipo.';
  end if;
  if p_ubicacion_id is null then
    raise exception 'Selecciona una ubicación para asignar el equipo.';
  end if;

  select codigo, nombre, ubicacion_id, responsable_id, estado
    into v_codigo, v_nombre, v_ubicacion, v_responsable, v_estado
    from public.equipos
   where id = p_equipo_id
   for update;

  if not found then
    raise exception 'El equipo no existe.';
  end if;

  if v_estado in ('Baja', 'En mantenimiento') then
    raise exception 'No se puede asignar un equipo en estado %.', v_estado;
  end if;

  if v_responsable = p_responsable_id then
    raise exception 'El equipo ya está asignado a ese responsable.';
  end if;

  -- El cambio de ubicación se registra como Traslado.
  if p_ubicacion_id is distinct from v_ubicacion then
    insert into public.movimientos (
      equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
      ubicacion_origen_id, ubicacion_destino_id, usuario_id, observaciones
    ) values (
      p_equipo_id, v_codigo, v_nombre, 'Traslado', 1,
      v_ubicacion, p_ubicacion_id, auth.uid(),
      coalesce(v_obs, 'Traslado al asignar el equipo')
    );
  end if;

  update public.equipos
     set responsable_id = p_responsable_id,
         ubicacion_id = p_ubicacion_id,
         estado = 'En uso'
   where id = p_equipo_id;

  -- Asignación: origen NULL y destino con la ubicación actual.
  insert into public.movimientos (
    equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_origen_id, ubicacion_destino_id,
    responsable_origen_id, responsable_destino_id,
    usuario_id, observaciones
  ) values (
    p_equipo_id, v_codigo, v_nombre, 'Asignación', 1,
    null, p_ubicacion_id,
    v_responsable, p_responsable_id,
    auth.uid(), coalesce(v_obs, 'Asignación de equipo')
  );
end;
$$;

-- Solo devuelve equipos En uso con responsable; deja Disponible.
create or replace function public.devolver_equipo(
  p_equipo_id integer,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text;
  v_nombre text;
  v_ubicacion integer;
  v_responsable integer;
  v_estado text;
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  select codigo, nombre, ubicacion_id, responsable_id, estado
    into v_codigo, v_nombre, v_ubicacion, v_responsable, v_estado
    from public.equipos
   where id = p_equipo_id
   for update;

  if not found then
    raise exception 'El equipo no existe.';
  end if;

  if v_estado <> 'En uso' then
    raise exception 'Solo se pueden devolver equipos en estado En uso.';
  end if;
  if v_responsable is null then
    raise exception 'El equipo no tiene un responsable asignado.';
  end if;

  update public.equipos
     set responsable_id = null,
         estado = 'Disponible'
   where id = p_equipo_id;

  insert into public.movimientos (
    equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_origen_id, responsable_origen_id, usuario_id, observaciones
  ) values (
    p_equipo_id, v_codigo, v_nombre, 'Devolución', 1,
    v_ubicacion, v_responsable, auth.uid(),
    coalesce(v_obs, 'Devolución de equipo')
  );
end;
$$;

-- Cambia la ubicación y registra el Traslado.
create or replace function public.trasladar_equipo(
  p_equipo_id integer,
  p_ubicacion_id integer,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text;
  v_nombre text;
  v_ubicacion integer;
  v_estado text;
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_ubicacion_id is null then
    raise exception 'Selecciona la nueva ubicación.';
  end if;

  select codigo, nombre, ubicacion_id, estado
    into v_codigo, v_nombre, v_ubicacion, v_estado
    from public.equipos
   where id = p_equipo_id
   for update;

  if not found then
    raise exception 'El equipo no existe.';
  end if;

  if v_estado = 'Baja' then
    raise exception 'No se puede trasladar un equipo dado de baja.';
  end if;
  if p_ubicacion_id = v_ubicacion then
    raise exception 'El equipo ya está en esa ubicación.';
  end if;

  update public.equipos
     set ubicacion_id = p_ubicacion_id
   where id = p_equipo_id;

  insert into public.movimientos (
    equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_origen_id, ubicacion_destino_id, usuario_id, observaciones
  ) values (
    p_equipo_id, v_codigo, v_nombre, 'Traslado', 1,
    v_ubicacion, p_ubicacion_id, auth.uid(),
    coalesce(v_obs, 'Traslado de equipo')
  );
end;
$$;

-- Cambia a Baja y quita el responsable del equipo.
create or replace function public.dar_baja_equipo(
  p_equipo_id integer,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text;
  v_nombre text;
  v_ubicacion integer;
  v_responsable integer;
  v_estado text;
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  select codigo, nombre, ubicacion_id, responsable_id, estado
    into v_codigo, v_nombre, v_ubicacion, v_responsable, v_estado
    from public.equipos
   where id = p_equipo_id
   for update;

  if not found then
    raise exception 'El equipo no existe.';
  end if;

  if v_estado = 'Baja' then
    raise exception 'El equipo ya está dado de baja.';
  end if;

  update public.equipos
     set estado = 'Baja',
         responsable_id = null
   where id = p_equipo_id;

  insert into public.movimientos (
    equipo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_origen_id, responsable_origen_id, usuario_id, observaciones
  ) values (
    p_equipo_id, v_codigo, v_nombre, 'Baja', 1,
    v_ubicacion, v_responsable, auth.uid(),
    coalesce(v_obs, 'Equipo dado de baja')
  );
end;
$$;

-- ------------------------------------------------------------
-- ARTÍCULOS Y EXISTENCIAS
-- ------------------------------------------------------------

-- Suma stock en una ubicación y registra la Entrada.
create or replace function public.registrar_entrada_articulo(
  p_articulo_id integer,
  p_ubicacion_id integer,
  p_cantidad integer,
  p_stock_minimo integer default 0,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text;
  v_nombre text;
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_articulo_id is null then
    raise exception 'Selecciona un artículo.';
  end if;
  if p_ubicacion_id is null then
    raise exception 'Selecciona una ubicación.';
  end if;
  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'La cantidad debe ser mayor que cero.';
  end if;
  if p_stock_minimo is null or p_stock_minimo < 0 then
    raise exception 'El stock mínimo no puede ser negativo.';
  end if;

  select codigo, nombre into v_codigo, v_nombre
    from public.articulos
   where id = p_articulo_id;

  if not found then
    raise exception 'El artículo no existe.';
  end if;

  insert into public.existencias (
    articulo_id, ubicacion_id, cantidad, stock_minimo
  ) values (
    p_articulo_id, p_ubicacion_id, p_cantidad, p_stock_minimo
  )
  on conflict (articulo_id, ubicacion_id) do update
    set cantidad = existencias.cantidad + excluded.cantidad,
        stock_minimo = greatest(existencias.stock_minimo, excluded.stock_minimo);

  insert into public.movimientos (
    articulo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_destino_id, usuario_id, observaciones
  ) values (
    p_articulo_id, v_codigo, v_nombre, 'Entrada', p_cantidad,
    p_ubicacion_id, auth.uid(),
    coalesce(v_obs, 'Entrada de material')
  );
end;
$$;

-- Resta stock y registra la Salida.
create or replace function public.registrar_salida_articulo(
  p_articulo_id integer,
  p_ubicacion_id integer,
  p_cantidad integer,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text;
  v_nombre text;
  v_cantidad integer;
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_articulo_id is null then
    raise exception 'Selecciona un artículo.';
  end if;
  if p_ubicacion_id is null then
    raise exception 'Selecciona una ubicación.';
  end if;
  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'La cantidad debe ser mayor que cero.';
  end if;

  select a.codigo, a.nombre, e.cantidad
    into v_codigo, v_nombre, v_cantidad
    from public.existencias e
    join public.articulos a on a.id = e.articulo_id
   where e.articulo_id = p_articulo_id
     and e.ubicacion_id = p_ubicacion_id
   for update of e;

  if not found then
    raise exception 'No hay existencias de ese artículo en la ubicación.';
  end if;
  if v_cantidad < p_cantidad then
    raise exception 'No hay suficiente existencia. Disponible: %', v_cantidad;
  end if;

  update public.existencias
     set cantidad = cantidad - p_cantidad
   where articulo_id = p_articulo_id
     and ubicacion_id = p_ubicacion_id;

  insert into public.movimientos (
    articulo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_origen_id, usuario_id, observaciones
  ) values (
    p_articulo_id, v_codigo, v_nombre, 'Salida', p_cantidad,
    p_ubicacion_id, auth.uid(),
    coalesce(v_obs, 'Salida de material')
  );
end;
$$;

-- Resta en origen, suma en destino y registra el Traslado.
create or replace function public.registrar_traslado_articulo(
  p_articulo_id integer,
  p_origen_id integer,
  p_destino_id integer,
  p_cantidad integer,
  p_observaciones text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_codigo text;
  v_nombre text;
  v_cantidad integer;
  v_stock_minimo integer;
  v_obs text := nullif(btrim(coalesce(p_observaciones, '')), '');
begin
  if not public.inventario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_articulo_id is null then
    raise exception 'Selecciona un artículo.';
  end if;
  if p_origen_id is null or p_destino_id is null then
    raise exception 'Selecciona la ubicación de origen y destino.';
  end if;
  if p_origen_id = p_destino_id then
    raise exception 'La ubicación de origen y destino deben ser diferentes.';
  end if;
  if p_cantidad is null or p_cantidad <= 0 then
    raise exception 'La cantidad debe ser mayor que cero.';
  end if;

  select a.codigo, a.nombre, e.cantidad, e.stock_minimo
    into v_codigo, v_nombre, v_cantidad, v_stock_minimo
    from public.existencias e
    join public.articulos a on a.id = e.articulo_id
   where e.articulo_id = p_articulo_id
     and e.ubicacion_id = p_origen_id
   for update of e;

  if not found then
    raise exception 'No hay existencias de ese artículo en el origen.';
  end if;
  if v_cantidad < p_cantidad then
    raise exception 'No hay suficiente existencia. Disponible: %', v_cantidad;
  end if;

  update public.existencias
     set cantidad = cantidad - p_cantidad
   where articulo_id = p_articulo_id
     and ubicacion_id = p_origen_id;

  insert into public.existencias (
    articulo_id, ubicacion_id, cantidad, stock_minimo
  ) values (
    p_articulo_id, p_destino_id, p_cantidad, v_stock_minimo
  )
  on conflict (articulo_id, ubicacion_id) do update
    set cantidad = existencias.cantidad + excluded.cantidad,
        stock_minimo = greatest(existencias.stock_minimo, excluded.stock_minimo);

  insert into public.movimientos (
    articulo_id, codigo_referencia, nombre_referencia, tipo, cantidad,
    ubicacion_origen_id, ubicacion_destino_id, usuario_id, observaciones
  ) values (
    p_articulo_id, v_codigo, v_nombre, 'Traslado', p_cantidad,
    p_origen_id, p_destino_id, auth.uid(),
    coalesce(v_obs, 'Traslado de material')
  );
end;
$$;

-- ------------------------------------------------------------
-- PERMISOS
-- Las escrituras de equipos deben pasar por las RPC para que
-- también se registre el movimiento correspondiente.
-- ------------------------------------------------------------

revoke insert, update, delete on public.equipos from authenticated;
grant select on public.equipos to authenticated;

revoke insert, update, delete on public.existencias from authenticated;
revoke insert, update, delete on public.movimientos from authenticated;
grant select on public.existencias to authenticated;
grant select on public.movimientos to authenticated;

revoke all on function public.crear_equipo(
  text, text, text, text, text, text, integer, integer, integer, text
) from public;
revoke all on function public.actualizar_equipo(
  integer, text, text, text, text, text, text, integer, integer, integer, text
) from public;
revoke all on function public.eliminar_equipo(integer) from public;
revoke all on function public.asignar_equipo(integer, integer, integer, text)
  from public;
revoke all on function public.devolver_equipo(integer, text) from public;
revoke all on function public.trasladar_equipo(integer, integer, text)
  from public;
revoke all on function public.dar_baja_equipo(integer, text) from public;
revoke all on function public.registrar_entrada_articulo(
  integer, integer, integer, integer, text
) from public;
revoke all on function public.registrar_salida_articulo(
  integer, integer, integer, text
) from public;
revoke all on function public.registrar_traslado_articulo(
  integer, integer, integer, integer, text
) from public;

grant execute on function public.crear_equipo(
  text, text, text, text, text, text, integer, integer, integer, text
) to authenticated;
grant execute on function public.actualizar_equipo(
  integer, text, text, text, text, text, text, integer, integer, integer, text
) to authenticated;
grant execute on function public.eliminar_equipo(integer) to authenticated;
grant execute on function public.asignar_equipo(
  integer, integer, integer, text
) to authenticated;
grant execute on function public.devolver_equipo(integer, text)
  to authenticated;
grant execute on function public.trasladar_equipo(integer, integer, text)
  to authenticated;
grant execute on function public.dar_baja_equipo(integer, text)
  to authenticated;
grant execute on function public.registrar_entrada_articulo(
  integer, integer, integer, integer, text
) to authenticated;
grant execute on function public.registrar_salida_articulo(
  integer, integer, integer, text
) to authenticated;
grant execute on function public.registrar_traslado_articulo(
  integer, integer, integer, integer, text
) to authenticated;

notify pgrst, 'reload schema';

commit;
