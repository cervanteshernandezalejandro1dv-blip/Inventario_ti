-- ============================================================
-- Inventario TI · Permisos, autorización y funciones
-- Ejecutar completo en Supabase → SQL Editor (como owner).
-- No borra tablas ni datos existentes.
-- ============================================================

-- 1. Tabla pequeña para saber qué cuentas están autorizadas.
create table if not exists public.usuarios_autorizados (
  user_id uuid primary key references auth.users (id) on delete cascade,
  correo text not null,
  nombre text,
  autorizado boolean not null default false,
  creado_en timestamptz not null default now()
);

alter table public.usuarios_autorizados enable row level security;

-- 2. Al registrarse, se crea el registro pendiente (autorizado = false).
create or replace function public.crear_autorizacion_usuario()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.usuarios_autorizados (user_id, correo, nombre)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'nombre', new.email)
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists crear_autorizacion_inventario on auth.users;
create trigger crear_autorizacion_inventario
after insert on auth.users
for each row execute function public.crear_autorizacion_usuario();

-- 3. Función que usan las políticas para saber si la cuenta está aprobada.
create or replace function public.es_usuario_autorizado()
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

revoke all on function public.es_usuario_autorizado() from public;
revoke all on function public.es_usuario_autorizado() from anon;
grant execute on function public.es_usuario_autorizado() to authenticated;

-- 4. Permisos de tablas (solo usuarios autenticados).
revoke all on public.categorias from anon;
revoke all on public.sedes from anon;
revoke all on public.responsables from anon;
revoke all on public.equipos from anon;
revoke all on public.movimientos from anon;
revoke all on public.usuarios_autorizados from anon;

grant usage on schema public to authenticated;
grant select on public.categorias, public.sedes, public.responsables
  to authenticated;
grant select, insert, update, delete on public.equipos to authenticated;
grant select, insert on public.movimientos to authenticated;
grant select on public.usuarios_autorizados to authenticated;

-- Las columnas id usan identity; se conceden sus secuencias si existen.
do $$
begin
  if to_regclass('public.equipos_id_seq') is not null then
    execute 'grant usage, select on sequence public.equipos_id_seq to authenticated';
  end if;
  if to_regclass('public.movimientos_id_seq') is not null then
    execute 'grant usage, select on sequence public.movimientos_id_seq to authenticated';
  end if;
end;
$$;

-- 5. Políticas RLS: solo cuentas autorizadas.
drop policy if exists "categorias_lectura_autorizados" on public.categorias;
create policy "categorias_lectura_autorizados"
on public.categorias for select to authenticated
using (public.es_usuario_autorizado());

drop policy if exists "sedes_lectura_autorizados" on public.sedes;
create policy "sedes_lectura_autorizados"
on public.sedes for select to authenticated
using (public.es_usuario_autorizado());

drop policy if exists "responsables_lectura_autorizados" on public.responsables;
create policy "responsables_lectura_autorizados"
on public.responsables for select to authenticated
using (public.es_usuario_autorizado());

drop policy if exists "equipos_lectura_autorizados" on public.equipos;
create policy "equipos_lectura_autorizados"
on public.equipos for select to authenticated
using (public.es_usuario_autorizado());

drop policy if exists "equipos_alta_autorizados" on public.equipos;
create policy "equipos_alta_autorizados"
on public.equipos for insert to authenticated
with check (public.es_usuario_autorizado());

drop policy if exists "equipos_edicion_autorizados" on public.equipos;
create policy "equipos_edicion_autorizados"
on public.equipos for update to authenticated
using (public.es_usuario_autorizado())
with check (public.es_usuario_autorizado());

drop policy if exists "equipos_baja_autorizados" on public.equipos;
create policy "equipos_baja_autorizados"
on public.equipos for delete to authenticated
using (public.es_usuario_autorizado());

drop policy if exists "movimientos_lectura_autorizados" on public.movimientos;
create policy "movimientos_lectura_autorizados"
on public.movimientos for select to authenticated
using (public.es_usuario_autorizado());

drop policy if exists "movimientos_alta_autorizados" on public.movimientos;
create policy "movimientos_alta_autorizados"
on public.movimientos for insert to authenticated
with check (public.es_usuario_autorizado());

-- Cada quien puede ver solo su propio estado de autorización.
drop policy if exists "mi_autorizacion_lectura" on public.usuarios_autorizados;
create policy "mi_autorizacion_lectura"
on public.usuarios_autorizados for select to authenticated
using (user_id = auth.uid());

-- 6. Funciones transaccionales del inventario.

create or replace function public.crear_equipo(
  p_codigo text,
  p_nombre text,
  p_marca text,
  p_modelo text,
  p_numero_serie text,
  p_estado text,
  p_categoria_id integer,
  p_sede_id integer,
  p_responsable_id integer default null
)
returns bigint
language plpgsql
set search_path = public
as $$
declare
  v_id bigint;
begin
  if not public.es_usuario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_estado not in ('Disponible', 'En uso', 'En mantenimiento', 'Baja') then
    raise exception 'Estado no válido';
  end if;

  insert into public.equipos (
    codigo, nombre, marca, modelo, numero_serie, estado,
    categoria_id, sede_id, responsable_id
  ) values (
    p_codigo, p_nombre, p_marca, p_modelo, p_numero_serie, p_estado,
    p_categoria_id, p_sede_id, p_responsable_id
  )
  returning id into v_id;

  insert into public.movimientos (
    equipo_id, tipo, sede_destino_id, responsable_id, observaciones
  ) values (
    v_id, 'Entrada', p_sede_id, p_responsable_id,
    'Registro inicial del equipo en el inventario'
  );

  return v_id;
end;
$$;

create or replace function public.actualizar_equipo(
  p_id integer,
  p_codigo text,
  p_nombre text,
  p_marca text,
  p_modelo text,
  p_numero_serie text,
  p_estado text,
  p_categoria_id integer,
  p_sede_id integer,
  p_responsable_id integer default null
)
returns void
language plpgsql
set search_path = public
as $$
declare
  v_sede_anterior integer;
  v_responsable_anterior integer;
  v_estado_anterior text;
begin
  if not public.es_usuario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if p_estado not in ('Disponible', 'En uso', 'En mantenimiento', 'Baja') then
    raise exception 'Estado no válido';
  end if;

  select sede_id, responsable_id, estado
    into v_sede_anterior, v_responsable_anterior, v_estado_anterior
    from public.equipos
   where id = p_id
   for update;

  if not found then
    raise exception 'El equipo no existe';
  end if;

  update public.equipos
     set codigo = p_codigo,
         nombre = p_nombre,
         marca = p_marca,
         modelo = p_modelo,
         numero_serie = p_numero_serie,
         estado = p_estado,
         categoria_id = p_categoria_id,
         sede_id = p_sede_id,
         responsable_id = p_responsable_id
   where id = p_id;

  if p_sede_id is distinct from v_sede_anterior then
    insert into public.movimientos (
      equipo_id, tipo, sede_origen_id, sede_destino_id, observaciones
    ) values (
      p_id, 'Traslado', v_sede_anterior, p_sede_id,
      'Cambio de sede al editar el equipo'
    );
  end if;

  if p_responsable_id is distinct from v_responsable_anterior then
    if v_responsable_anterior is not null then
      insert into public.movimientos (
        equipo_id, tipo, sede_origen_id, responsable_id, observaciones
      ) values (
        p_id, 'Devolución', v_sede_anterior, v_responsable_anterior,
        'Devolución del equipo al editar'
      );
    end if;

    if p_responsable_id is not null then
      insert into public.movimientos (
        equipo_id, tipo, sede_destino_id, responsable_id, observaciones
      ) values (
        p_id, 'Asignación', p_sede_id, p_responsable_id,
        'Asignación de responsable al editar el equipo'
      );
    end if;
  end if;

  if p_estado = 'Baja' and v_estado_anterior <> 'Baja' then
    insert into public.movimientos (
      equipo_id, tipo, sede_origen_id, observaciones
    ) values (
      p_id, 'Baja', v_sede_anterior,
      'Equipo dado de baja al editar el registro'
    );
  end if;
end;
$$;

create or replace function public.eliminar_equipo(p_id integer)
returns void
language plpgsql
set search_path = public
as $$
declare
  v_filas integer;
begin
  if not public.es_usuario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  if exists (select 1 from public.movimientos where equipo_id = p_id) then
    raise exception
      'El equipo tiene movimientos registrados y no se puede eliminar. '
      'Puedes marcarlo como Baja para conservar el historial.';
  end if;

  delete from public.equipos where id = p_id;
  get diagnostics v_filas = row_count;

  if v_filas = 0 then
    raise exception 'El equipo no existe o ya fue eliminado.';
  end if;
end;
$$;

create or replace function public.marcar_equipo_baja(p_id integer)
returns void
language plpgsql
set search_path = public
as $$
declare
  v_estado text;
  v_sede integer;
begin
  if not public.es_usuario_autorizado() then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  select estado, sede_id into v_estado, v_sede
    from public.equipos
   where id = p_id
   for update;

  if not found then
    raise exception 'El equipo no existe.';
  end if;

  if v_estado = 'Baja' then
    raise exception 'El equipo ya está dado de baja.';
  end if;

  update public.equipos set estado = 'Baja' where id = p_id;

  insert into public.movimientos (
    equipo_id, tipo, sede_origen_id, observaciones
  ) values (
    p_id, 'Baja', v_sede,
    'Equipo marcado como Baja para conservar su historial'
  );
end;
$$;

revoke all on function public.crear_equipo(
  text, text, text, text, text, text, integer, integer, integer
) from public;
revoke all on function public.actualizar_equipo(
  integer, text, text, text, text, text, text, integer, integer, integer
) from public;
revoke all on function public.eliminar_equipo(integer) from public;
revoke all on function public.marcar_equipo_baja(integer) from public;

grant execute on function public.crear_equipo(
  text, text, text, text, text, text, integer, integer, integer
) to authenticated;
grant execute on function public.actualizar_equipo(
  integer, text, text, text, text, text, text, integer, integer, integer
) to authenticated;
grant execute on function public.eliminar_equipo(integer) to authenticated;
grant execute on function public.marcar_equipo_baja(integer) to authenticated;

-- 7. Refrescar el cache de la API.
notify pgrst, 'reload schema';

-- ============================================================
-- Autorizar la primera cuenta (ejecutar después de registrarte):
-- update public.usuarios_autorizados
--    set autorizado = true
--  where correo = 'tu-correo@ejemplo.com';
-- ============================================================
