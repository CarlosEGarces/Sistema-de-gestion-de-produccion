-- Antojito's Cakes — Catálogo de sedes
-- Idempotente. Ejecutar en Supabase → SQL Editor ANTES de usar el módulo Sedes.
--
-- La clave es codigo (text) para no tener que migrar los valores ya guardados
-- en perfiles.sede, lotes.sede, plan_items.sede, pedidos.sede, etc.
-- Agregar una sede nueva = un INSERT aquí (o desde el módulo de administración).

begin;

-- 1) Tabla ------------------------------------------------------------------
create table if not exists public.sedes (
  codigo       text primary key,
  nombre       text not null,
  nombre_corto text,
  activo       boolean not null default true,
  orden        integer not null default 0,
  created_at   timestamptz not null default now()
);

comment on table public.sedes is 'Catálogo de sedes. codigo es el valor usado en las columnas sede de las demás tablas.';

-- 2) Sedes existentes (no sobreescribe cambios hechos desde el módulo) ------
insert into public.sedes (codigo, nombre, nombre_corto, activo, orden) values
  ('Orinokia',     'CC Orinokia Mall', 'CC Orinokia', true, 1),
  ('VillaAlianza', 'Villa Alianza',    'Villa Alianza', true, 2)
on conflict (codigo) do nothing;

-- 3) Seguridad --------------------------------------------------------------
alter table public.sedes enable row level security;

drop policy if exists "leer sedes" on public.sedes;
create policy "leer sedes" on public.sedes
  for select to authenticated using (true);

-- Sin borrado físico: las sedes se dan de baja con activo = false.
drop policy if exists "escribir sedes" on public.sedes;
drop policy if exists "crear sedes" on public.sedes;
create policy "crear sedes" on public.sedes
  for insert to authenticated
  with check (public.mi_rol() = 'administrador');
drop policy if exists "editar sedes" on public.sedes;
create policy "editar sedes" on public.sedes
  for update to authenticated
  using (public.mi_rol() = 'administrador')
  with check (public.mi_rol() = 'administrador');

grant select, insert, update on public.sedes to authenticated;
revoke delete on public.sedes from authenticated;
revoke delete on public.sedes from anon;

-- 4) Integridad referencial -------------------------------------------------
-- Solo se agregan FK si la columna existe (el esquema completo no está en el
-- repo; esta migración se adapta a lo que haya en la BD en vivo).
do $$
declare
  v_tabla text;
  v_columna text;
  v_constraint text;
begin
  for v_tabla, v_columna in
    select * from (values
      ('perfiles', 'sede'),
      ('lotes', 'sede'),
      ('plan_items', 'sede'),
      ('pedidos', 'sede'),
      ('transferencias_productos', 'sede_origen'),
      ('transferencias_productos', 'sede_destino')
    ) as v(tabla, columna)
  loop
    if exists (
      select 1 from information_schema.columns
      where table_schema = 'public'
        and table_name = v_tabla
        and column_name = v_columna
    ) then
      -- Si ya hay códigos que no están en el catálogo, los incorporamos como
      -- inactivos para que la FK no falle y aparezcan en el módulo para revisar.
      execute format(
        'insert into public.sedes(codigo, nombre, activo, orden) ' ||
        'select distinct %1$I, %1$I, false, 99 from public.%2$I ' ||
        'where %1$I is not null and %1$I not in (select codigo from public.sedes) ' ||
        'on conflict (codigo) do nothing',
        v_columna, v_tabla
      );

      v_constraint := left(v_tabla || '_' || v_columna || '_sedes_fkey', 63);
      if not exists (select 1 from pg_constraint where conname = v_constraint) then
        execute format(
          'alter table public.%I add constraint %I foreign key (%I) references public.sedes(codigo) on update cascade on delete restrict',
          v_tabla, v_constraint, v_columna
        );
      end if;
    end if;
  end loop;
end $$;

commit;
