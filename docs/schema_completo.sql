-- Antojito's Cakes — esquema COMPLETO exportado desde la BD en vivo (28/11/2026)
-- Generado con pg_catalog/information_schema desde el SQL Editor de Supabase.
-- Incluye: enums, tablas, constraints, indices, funciones, triggers, policies y grants.
-- Orden de aplicacion: types/tablas -> constraints/indices -> funciones/triggers/policies/grants.
-- Las migraciones de docs/migrations/ se aplican DESPUES de este archivo.
-- Los CHECK de sede con valores fijos se quitaron en docs/migrations/quitar_check_sedes.sql.
-- El borrado de sedes se desactivó en docs/migrations/sedes_sin_borrado.sql:
-- abajo puede verse la policy y los grants originales, que esa migración reemplaza.

create type public.categoria_ingrediente as enum ('materia_prima', 'empaque');
create type public.estado_fisico_ingrediente as enum ('liquido', 'solido');
create type public.estado_pedido as enum ('pendiente', 'confirmado', 'entregado', 'cancelado');
create type public.estado_plan as enum ('planificado', 'en_proceso', 'completado', 'cancelado');
create type public.rol_usuario as enum ('administrador', 'produccion', 'inventario', 'trabajador');
create type public.tipo_pedido as enum ('receta', 'personalizada');
create table if not exists public.perfiles (
  id uuid not null,
  nombre text not null,
  rol public.rol_usuario default 'produccion'::rol_usuario not null,
  activo boolean default true not null,
  created_at timestamp with time zone default now() not null,
  email text,
  sede text
);
create table if not exists public.ingredientes (
  id uuid default gen_random_uuid() not null,
  nombre text not null,
  unidad_medida text not null,
  costo_unitario numeric(10,4) not null,
  activo boolean default true not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  stock_actual numeric(12,4) default 0 not null,
  stock_minimo numeric(12,4),
  categoria public.categoria_ingrediente default 'materia_prima'::categoria_ingrediente not null,
  estado_fisico public.estado_fisico_ingrediente default 'solido'::estado_fisico_ingrediente not null
);
create table if not exists public.detalle_receta (
  id uuid default gen_random_uuid() not null,
  receta_id uuid not null,
  ingrediente_id uuid,
  cantidad numeric(10,4) not null,
  created_at timestamp with time zone default now() not null,
  seccion text default 'GENERAL'::text not null,
  es_empaque boolean default false not null,
  subreceta_id uuid,
  seccion_factor numeric(10,4) default 1 not null
);
create table if not exists public.tasa_cambio (
  id smallint default 1 not null,
  fuente text default 'BCV oficial (via dolarapi.com)'::text not null,
  tasa numeric(12,4) not null,
  fecha_tasa timestamp with time zone,
  actualizado_at timestamp with time zone default now() not null
);
create table if not exists public.logs (
  id bigint generated ALWAYS as identity not null,
  usuario_id uuid,
  usuario_nombre text,
  accion text not null,
  tabla text not null,
  registro_id text,
  datos_anteriores jsonb,
  datos_nuevos jsonb,
  created_at timestamp with time zone default now() not null
);
create table if not exists public.alertas (
  id bigint generated ALWAYS as identity not null,
  tipo text not null,
  nivel text default 'advertencia'::text not null,
  mensaje text not null,
  modulo text,
  referencia_id uuid,
  resuelta boolean default false not null,
  resuelta_por uuid,
  resuelta_at timestamp with time zone,
  created_at timestamp with time zone default now() not null
);
create table if not exists public.recetas (
  id uuid default gen_random_uuid() not null,
  nombre text not null,
  categoria text not null,
  porciones integer default 1 not null,
  descripcion text,
  costo_base numeric(10,4) default 0 not null,
  activo boolean default true not null,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  precio_venta numeric(10,2),
  escandallo_override jsonb,
  tamano_base_kg numeric(6,3),
  dias_alerta_exhibicion smallint
);
create table if not exists public.escandallo_parametros (
  id smallint default 1 not null,
  equipos numeric(10,2) default 1 not null,
  mano_obra numeric(10,2) default 1 not null,
  carga_social numeric(10,2) default 1 not null,
  imprevisto_pct numeric(5,2) default 25 not null,
  costos_admin numeric(10,2) default 3 not null,
  utilidad_pct numeric(5,2) default 70 not null,
  updated_at timestamp with time zone default now() not null
);
create table if not exists public.inventario_parametros (
  id smallint default 1 not null,
  dias_alerta_exhibicion smallint default 3 not null,
  updated_at timestamp with time zone default now() not null
);
create table if not exists public.lotes (
  id uuid default gen_random_uuid() not null,
  receta_id uuid not null,
  cantidad integer not null,
  sede text not null,
  fecha_ingreso date default CURRENT_DATE not null,
  retirado_at timestamp with time zone,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  motivo_retiro text,
  retiro_nota text
);
create table if not exists public.movimientos_inventario (
  id bigint generated ALWAYS as identity not null,
  ingrediente_id uuid not null,
  tipo text not null,
  cantidad numeric(12,4) not null,
  motivo text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  origen text default 'manual'::text not null,
  revertido_por bigint,
  movimiento_original_id bigint
);
create table if not exists public.planes_produccion (
  id uuid default gen_random_uuid() not null,
  nombre text not null,
  fecha_planificada date default CURRENT_DATE not null,
  estado public.estado_plan default 'planificado'::estado_plan not null,
  notas text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  completado_at timestamp with time zone
);
create table if not exists public.transferencias_productos (
  id uuid default gen_random_uuid() not null,
  receta_id uuid not null,
  cantidad integer not null,
  sede_origen text not null,
  sede_destino text not null,
  lote_origen_id uuid,
  lote_destino_id uuid,
  created_by uuid,
  created_at timestamp with time zone default now() not null
);
create table if not exists public.clientes (
  id uuid default gen_random_uuid() not null,
  nombre text not null,
  telefono text,
  email text,
  notas text,
  created_at timestamp with time zone default now() not null,
  cedula text not null
);
create table if not exists public.pedidos (
  id uuid default gen_random_uuid() not null,
  cliente_id uuid not null,
  fecha_entrega date not null,
  hora_entrega time without time zone,
  sede text not null,
  tipo public.tipo_pedido not null,
  receta_id uuid,
  descripcion_personalizada text,
  cantidad integer default 1 not null,
  precio numeric(10,2),
  anticipo numeric(10,2),
  notas text,
  estado public.estado_pedido default 'pendiente'::estado_pedido not null,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  es_domicilio boolean default false not null,
  direccion_entrega text
);
create table if not exists public.plan_items (
  id uuid default gen_random_uuid() not null,
  plan_id uuid not null,
  receta_id uuid not null,
  cantidad_planificada integer not null,
  cantidad_producida integer,
  sede text not null,
  cargado_a_inventario boolean default false not null,
  lote_id uuid,
  created_at timestamp with time zone default now() not null,
  pedido_id uuid,
  incidencia_tipo text,
  incidencia_nota text,
  incidencia_at timestamp with time zone,
  incidencia_por uuid
);
create table if not exists public.sedes (
  codigo text not null,
  nombre text not null,
  nombre_corto text,
  activo boolean default true not null,
  orden integer default 0 not null,
  created_at timestamp with time zone default now() not null
);

alter table only public.alertas add constraint alertas_nivel_check CHECK ((nivel = ANY (ARRAY['info'::text, 'advertencia'::text, 'critica'::text])));
alter table only public.alertas add constraint alertas_pkey PRIMARY KEY (id);
alter table only public.alertas add constraint alertas_resuelta_por_fkey FOREIGN KEY (resuelta_por) REFERENCES perfiles(id);
alter table only public.alertas add constraint alertas_tipo_check CHECK ((tipo = ANY (ARRAY['stock'::text, 'pedido'::text, 'vencimiento'::text, 'sistema'::text])));
alter table only public.clientes add constraint clientes_pkey PRIMARY KEY (id);
alter table only public.clientes add constraint clientes_cedula_formato_check CHECK (((cedula IS NULL) OR (length(btrim(cedula)) >= 4) AND (length(btrim(cedula)) <= 20)));
alter table only public.clientes add constraint clientes_telefono_formato_check CHECK (((telefono IS NULL) OR (telefono ~ '^[0-9+()\s-]{7,20}$'::text)));
alter table only public.clientes add constraint clientes_telefono_key UNIQUE (telefono);
alter table only public.detalle_receta add constraint detalle_receta_cantidad_check CHECK ((cantidad > (0)::numeric));
alter table only public.detalle_receta add constraint detalle_receta_ingrediente_id_fkey FOREIGN KEY (ingrediente_id) REFERENCES ingredientes(id) ON DELETE RESTRICT;
alter table only public.detalle_receta add constraint detalle_receta_item_unico CHECK (((ingrediente_id IS NOT NULL) <> (subreceta_id IS NOT NULL)));
alter table only public.detalle_receta add constraint detalle_receta_pkey PRIMARY KEY (id);
alter table only public.detalle_receta add constraint detalle_receta_receta_id_fkey FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE;
alter table only public.detalle_receta add constraint detalle_receta_seccion_factor_pos CHECK ((seccion_factor > (0)::numeric));
alter table only public.detalle_receta add constraint detalle_receta_subreceta_id_fkey FOREIGN KEY (subreceta_id) REFERENCES recetas(id) ON DELETE RESTRICT;
alter table only public.detalle_receta add constraint detalle_receta_unico UNIQUE (receta_id, ingrediente_id, seccion);
alter table only public.escandallo_parametros add constraint escandallo_parametros_id_check CHECK ((id = 1));
alter table only public.escandallo_parametros add constraint escandallo_parametros_pkey PRIMARY KEY (id);
alter table only public.ingredientes add constraint ingredientes_costo_unitario_check CHECK ((costo_unitario >= (0)::numeric));
alter table only public.ingredientes add constraint ingredientes_nombre_key UNIQUE (nombre);
alter table only public.ingredientes add constraint ingredientes_pkey PRIMARY KEY (id);
alter table only public.ingredientes add constraint ingredientes_stock_minimo_check CHECK (((stock_minimo IS NULL) OR (stock_minimo >= (0)::numeric)));
alter table only public.inventario_parametros add constraint inventario_parametros_dias_alerta_exhibicion_check CHECK ((dias_alerta_exhibicion > 0));
alter table only public.inventario_parametros add constraint inventario_parametros_id_check CHECK ((id = 1));
alter table only public.inventario_parametros add constraint inventario_parametros_pkey PRIMARY KEY (id);
alter table only public.logs add constraint logs_accion_check CHECK ((accion = ANY (ARRAY['insert'::text, 'update'::text, 'delete'::text])));
alter table only public.logs add constraint logs_pkey PRIMARY KEY (id);
alter table only public.logs add constraint logs_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table only public.lotes add constraint lotes_cantidad_check CHECK ((cantidad > 0));
alter table only public.lotes add constraint lotes_created_by_fkey FOREIGN KEY (created_by) REFERENCES perfiles(id);
alter table only public.lotes add constraint lotes_motivo_retiro_check CHECK (((motivo_retiro IS NULL) OR (motivo_retiro = ANY (ARRAY['vendido'::text, 'transferido'::text, 'merma'::text, 'perdida_danado'::text, 'perdida_exhibicion'::text]))));
alter table only public.lotes add constraint lotes_pkey PRIMARY KEY (id);
alter table only public.lotes add constraint lotes_receta_id_fkey FOREIGN KEY (receta_id) REFERENCES recetas(id) ON DELETE CASCADE;
alter table only public.lotes add constraint lotes_sede_sedes_fkey FOREIGN KEY (sede) REFERENCES sedes(codigo) ON UPDATE CASCADE ON DELETE RESTRICT;
alter table only public.movimientos_inventario add constraint movimientos_inventario_cantidad_check CHECK ((cantidad > (0)::numeric));
alter table only public.movimientos_inventario add constraint movimientos_inventario_created_by_fkey FOREIGN KEY (created_by) REFERENCES perfiles(id);
alter table only public.movimientos_inventario add constraint movimientos_inventario_ingrediente_id_fkey FOREIGN KEY (ingrediente_id) REFERENCES ingredientes(id) ON DELETE CASCADE;
alter table only public.movimientos_inventario add constraint movimientos_inventario_movimiento_original_id_fkey FOREIGN KEY (movimiento_original_id) REFERENCES movimientos_inventario(id);
alter table only public.movimientos_inventario add constraint movimientos_inventario_origen_check CHECK ((origen = ANY (ARRAY['manual'::text, 'masivo'::text, 'reversion'::text, 'produccion'::text])));
alter table only public.movimientos_inventario add constraint movimientos_inventario_pkey PRIMARY KEY (id);
alter table only public.movimientos_inventario add constraint movimientos_inventario_revertido_por_fkey FOREIGN KEY (revertido_por) REFERENCES movimientos_inventario(id);
alter table only public.movimientos_inventario add constraint movimientos_inventario_tipo_check CHECK ((tipo = ANY (ARRAY['entrada'::text, 'salida'::text])));
alter table only public.pedidos add constraint pedidos_anticipo_check CHECK (((anticipo IS NULL) OR (anticipo >= (0)::numeric)));
alter table only public.pedidos add constraint pedidos_cantidad_check CHECK ((cantidad > 0));
alter table only public.pedidos add constraint pedidos_check CHECK ((((tipo = 'receta'::tipo_pedido) AND (receta_id IS NOT NULL) AND (descripcion_personalizada IS NULL)) OR ((tipo = 'personalizada'::tipo_pedido) AND (receta_id IS NULL) AND (descripcion_personalizada IS NOT NULL))));
alter table only public.pedidos add constraint pedidos_cliente_id_fkey FOREIGN KEY (cliente_id) REFERENCES clientes(id);
alter table only public.pedidos add constraint pedidos_created_by_fkey FOREIGN KEY (created_by) REFERENCES perfiles(id);
alter table only public.pedidos add constraint pedidos_direccion_si_domicilio CHECK (((NOT es_domicilio) OR (direccion_entrega IS NOT NULL)));
alter table only public.pedidos add constraint pedidos_pkey PRIMARY KEY (id);
alter table only public.pedidos add constraint pedidos_precio_check CHECK (((precio IS NULL) OR (precio >= (0)::numeric)));
alter table only public.pedidos add constraint pedidos_receta_id_fkey FOREIGN KEY (receta_id) REFERENCES recetas(id);
alter table only public.pedidos add constraint pedidos_sede_sedes_fkey FOREIGN KEY (sede) REFERENCES sedes(codigo) ON UPDATE CASCADE ON DELETE RESTRICT;
alter table only public.perfiles add constraint perfiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table only public.perfiles add constraint perfiles_pkey PRIMARY KEY (id);
alter table only public.perfiles add constraint perfiles_sede_sedes_fkey FOREIGN KEY (sede) REFERENCES sedes(codigo) ON UPDATE CASCADE ON DELETE RESTRICT;
alter table only public.plan_items add constraint plan_items_cantidad_planificada_check CHECK ((cantidad_planificada > 0));
alter table only public.plan_items add constraint plan_items_cantidad_producida_check CHECK (((cantidad_producida IS NULL) OR (cantidad_producida >= 0)));
alter table only public.plan_items add constraint plan_items_incidencia_por_fkey FOREIGN KEY (incidencia_por) REFERENCES perfiles(id) ON DELETE SET NULL;
alter table only public.plan_items add constraint plan_items_incidencia_tipo_check CHECK (((incidencia_tipo IS NULL) OR (incidencia_tipo = ANY (ARRAY['cancelado'::text, 'perdida'::text]))));
alter table only public.plan_items add constraint plan_items_lote_id_fkey FOREIGN KEY (lote_id) REFERENCES lotes(id) ON DELETE SET NULL;
alter table only public.plan_items add constraint plan_items_pedido_id_fkey FOREIGN KEY (pedido_id) REFERENCES pedidos(id) ON DELETE SET NULL;
alter table only public.plan_items add constraint plan_items_pkey PRIMARY KEY (id);
alter table only public.plan_items add constraint plan_items_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES planes_produccion(id) ON DELETE CASCADE;
alter table only public.plan_items add constraint plan_items_receta_id_fkey FOREIGN KEY (receta_id) REFERENCES recetas(id);
alter table only public.plan_items add constraint plan_items_sede_sedes_fkey FOREIGN KEY (sede) REFERENCES sedes(codigo) ON UPDATE CASCADE ON DELETE RESTRICT;
alter table only public.planes_produccion add constraint planes_produccion_created_by_fkey FOREIGN KEY (created_by) REFERENCES perfiles(id);
alter table only public.planes_produccion add constraint planes_produccion_pkey PRIMARY KEY (id);
alter table only public.recetas add constraint recetas_categoria_check CHECK ((categoria = ANY (ARRAY['racion'::text, 'torta_entera'::text, 'bebida'::text])));
alter table only public.recetas add constraint recetas_created_by_fkey FOREIGN KEY (created_by) REFERENCES perfiles(id);
alter table only public.recetas add constraint recetas_dias_alerta_exhibicion_check CHECK (((dias_alerta_exhibicion IS NULL) OR (dias_alerta_exhibicion > 0)));
alter table only public.recetas add constraint recetas_pkey PRIMARY KEY (id);
alter table only public.recetas add constraint recetas_porciones_check CHECK ((porciones > 0));
alter table only public.recetas add constraint recetas_precio_venta_check CHECK (((precio_venta IS NULL) OR (precio_venta >= (0)::numeric)));
alter table only public.recetas add constraint recetas_tamano_base_kg_check CHECK (((tamano_base_kg IS NULL) OR (tamano_base_kg > (0)::numeric)));
alter table only public.sedes add constraint sedes_pkey PRIMARY KEY (codigo);
alter table only public.tasa_cambio add constraint tasa_cambio_id_check CHECK ((id = 1));
alter table only public.tasa_cambio add constraint tasa_cambio_pkey PRIMARY KEY (id);
alter table only public.tasa_cambio add constraint tasa_cambio_tasa_check CHECK ((tasa > (0)::numeric));
alter table only public.transferencias_productos add constraint transferencias_productos_cantidad_check CHECK ((cantidad > 0));
alter table only public.transferencias_productos add constraint transferencias_productos_check CHECK ((sede_origen <> sede_destino));
alter table only public.transferencias_productos add constraint transferencias_productos_created_by_fkey FOREIGN KEY (created_by) REFERENCES perfiles(id);
alter table only public.transferencias_productos add constraint transferencias_productos_lote_destino_id_fkey FOREIGN KEY (lote_destino_id) REFERENCES lotes(id) ON DELETE SET NULL;
alter table only public.transferencias_productos add constraint transferencias_productos_lote_origen_id_fkey FOREIGN KEY (lote_origen_id) REFERENCES lotes(id) ON DELETE SET NULL;
alter table only public.transferencias_productos add constraint transferencias_productos_pkey PRIMARY KEY (id);
alter table only public.transferencias_productos add constraint transferencias_productos_receta_id_fkey FOREIGN KEY (receta_id) REFERENCES recetas(id);
alter table only public.transferencias_productos add constraint transferencias_productos_sede_destino_sedes_fkey FOREIGN KEY (sede_destino) REFERENCES sedes(codigo) ON UPDATE CASCADE ON DELETE RESTRICT;
alter table only public.transferencias_productos add constraint transferencias_productos_sede_origen_sedes_fkey FOREIGN KEY (sede_origen) REFERENCES sedes(codigo) ON UPDATE CASCADE ON DELETE RESTRICT;
CREATE INDEX alertas_pendientes_idx ON public.alertas USING btree (created_at DESC) WHERE (resuelta = false);
CREATE UNIQUE INDEX clientes_cedula_key ON public.clientes USING btree (lower(btrim(cedula))) WHERE (btrim(cedula) <> ''::text);
CREATE INDEX logs_created_at_idx ON public.logs USING btree (created_at DESC);
CREATE INDEX logs_tabla_idx ON public.logs USING btree (tabla);
CREATE INDEX logs_usuario_id_idx ON public.logs USING btree (usuario_id);
CREATE INDEX lotes_activos_idx ON public.lotes USING btree (fecha_ingreso) WHERE (retirado_at IS NULL);
CREATE INDEX movimientos_ingrediente_idx ON public.movimientos_inventario USING btree (ingrediente_id);
CREATE INDEX movimientos_origen_idx ON public.movimientos_inventario USING btree (origen);
CREATE INDEX pedidos_fecha_entrega_idx ON public.pedidos USING btree (fecha_entrega);
CREATE INDEX plan_items_pedido_idx ON public.plan_items USING btree (pedido_id);
CREATE INDEX plan_items_plan_idx ON public.plan_items USING btree (plan_id);
CREATE UNIQUE INDEX detalle_receta_receta_subreceta_uniq ON public.detalle_receta USING btree (receta_id, subreceta_id) WHERE (subreceta_id IS NOT NULL);

CREATE OR REPLACE FUNCTION public.borrar_incidencia_item(p_item_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if public.mi_rol() <> 'administrador' then raise exception 'Solo el administrador puede borrar la nota'; end if;
  update public.plan_items
  set incidencia_tipo = null, incidencia_nota = null, incidencia_at = null, incidencia_por = null
  where id = p_item_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.confirmar_item_produccion(p_item_id uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_item public.plan_items%rowtype;
  v_lote_id uuid;
  v_cantidad integer;
  v_nombre text;
begin
  if not (public.mi_rol() = any (array['administrador'::public.rol_usuario, 'produccion'::public.rol_usuario])) then
    raise exception 'No tienes permiso para confirmar producción';
  end if;

  select * into v_item from public.plan_items where id = p_item_id for update;
  if not found then raise exception 'Ítem de plan no encontrado'; end if;
  if v_item.cargado_a_inventario then raise exception 'Este ítem ya fue cargado a inventario'; end if;
  if v_item.incidencia_tipo is not null then raise exception 'Este ítem tiene una incidencia registrada; bórrala antes de cargarlo'; end if;

  v_cantidad := coalesce(v_item.cantidad_producida, v_item.cantidad_planificada);
  if v_cantidad is null or v_cantidad <= 0 then raise exception 'La cantidad a producir debe ser mayor a 0'; end if;

  select nombre into v_nombre from public.recetas where id = v_item.receta_id;

  insert into public.lotes (receta_id, cantidad, sede, fecha_ingreso, created_by)
  values (v_item.receta_id, v_cantidad, v_item.sede, current_date, auth.uid())
  returning id into v_lote_id;

  with recursive consumo(receta_id, multiplicador, profundidad) as (
    select v_item.receta_id, 1::numeric, 0
    union all
    select d.subreceta_id, c.multiplicador * d.cantidad * coalesce(d.seccion_factor, 1), c.profundidad + 1
    from public.detalle_receta d
    join consumo c on c.receta_id = d.receta_id
    where d.subreceta_id is not null and c.profundidad < 20
  ), movimientos as (
    select d.ingrediente_id,
           sum(d.cantidad * coalesce(d.seccion_factor, 1) * c.multiplicador * v_cantidad) as cantidad
    from consumo c
    join public.detalle_receta d on d.receta_id = c.receta_id and d.ingrediente_id is not null
    group by d.ingrediente_id
  )
  insert into public.movimientos_inventario (ingrediente_id, tipo, cantidad, motivo, origen, created_by)
  select m.ingrediente_id, 'salida', m.cantidad,
         'Producción: ' || coalesce(v_nombre, 'receta') || ' ×' || v_cantidad,
         'produccion', auth.uid()
  from movimientos m
  where m.cantidad > 0;

  update public.plan_items set cargado_a_inventario = true, lote_id = v_lote_id where id = p_item_id;
  return v_lote_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.confirmar_plan_produccion(p_plan_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_item record;
  v_total integer := 0;
begin
  if not (public.mi_rol() = any (array['administrador'::public.rol_usuario, 'produccion'::public.rol_usuario])) then
    raise exception 'No tienes permiso para confirmar producción';
  end if;
  for v_item in
    select id from public.plan_items
    where plan_id = p_plan_id and not cargado_a_inventario and incidencia_tipo is null
      and coalesce(cantidad_producida, cantidad_planificada) > 0
    order by created_at
    for update skip locked
  loop
    perform public.confirmar_item_produccion(v_item.id);
    v_total := v_total + 1;
  end loop;
  return v_total;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.evitar_ultimo_admin()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if old.rol = 'administrador' and old.activo = true then
    if (new.rol is distinct from 'administrador' or new.activo = false)
       and (select count(*) from public.perfiles where rol = 'administrador' and activo = true) <= 1 then
      raise exception 'No se puede quitar rol o desactivar al último administrador activo';
    end if;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.perfiles (id, nombre, email, rol, activo)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'nombre', new.email),
    new.email,
    'produccion',
    true
  );
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.limpiar_planes_completados()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  delete from public.planes_produccion
  where estado = 'completado' and completado_at < now() - interval '7 days';
end;
$function$
;

CREATE OR REPLACE FUNCTION public.marcar_completado_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if new.estado = 'completado' and old.estado is distinct from 'completado' then
    new.completado_at = now();
  elsif new.estado is distinct from 'completado' then
    new.completado_at = null;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.materiales_plan(p_plan_id uuid)
 RETURNS TABLE(ingrediente_id uuid, ingrediente text, unidad text, necesario numeric, stock_actual numeric, quedaria numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not (public.mi_rol() = any (array[
    'administrador'::public.rol_usuario,
    'produccion'::public.rol_usuario,
    'inventario'::public.rol_usuario
  ])) then
    raise exception 'No tienes permiso para ver los materiales del plan';
  end if;

  return query
  with recursive consumo(receta_id, multiplicador, profundidad) as (
    select pi.receta_id,
           coalesce(pi.cantidad_producida, pi.cantidad_planificada)::numeric,
           0
    from public.plan_items pi
    where pi.plan_id = p_plan_id
      and not pi.cargado_a_inventario
      and pi.incidencia_tipo is null
      and coalesce(pi.cantidad_producida, pi.cantidad_planificada) > 0
    union all
    select d.subreceta_id,
           c.multiplicador * d.cantidad * coalesce(d.seccion_factor, 1),
           c.profundidad + 1
    from public.detalle_receta d
    join consumo c on c.receta_id = d.receta_id
    where d.subreceta_id is not null
      and c.profundidad < 20
  ),
  materiales as (
    select d.ingrediente_id,
           sum(d.cantidad * coalesce(d.seccion_factor, 1) * c.multiplicador) as necesario
    from consumo c
    join public.detalle_receta d
      on d.receta_id = c.receta_id
     and d.ingrediente_id is not null
    group by d.ingrediente_id
  )
  select m.ingrediente_id,
         i.nombre,
         i.unidad_medida,
         m.necesario,
         i.stock_actual,
         i.stock_actual - m.necesario
  from materiales m
  join public.ingredientes i on i.id = m.ingrediente_id
  where m.necesario > 0
  order by (i.stock_actual - m.necesario) < 0 desc, i.nombre;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.consumos_plan(p_plan_id uuid)
 RETURNS TABLE(ingrediente_id uuid, ingrediente text, unidad text, cantidad numeric, costo_unitario numeric, costo_total numeric)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not (public.mi_rol() = any (array[
    'administrador'::public.rol_usuario,
    'produccion'::public.rol_usuario,
    'inventario'::public.rol_usuario
  ])) then
    raise exception 'No tienes permiso para ver el consumo del plan';
  end if;

  return query
  with recursive consumo(receta_id, multiplicador, profundidad) as (
    select pi.receta_id,
           coalesce(pi.cantidad_producida, pi.cantidad_planificada)::numeric,
           0
    from public.plan_items pi
    where pi.plan_id = p_plan_id
      and pi.cargado_a_inventario
      and coalesce(pi.cantidad_producida, pi.cantidad_planificada) > 0
    union all
    select d.subreceta_id,
           c.multiplicador * d.cantidad * coalesce(d.seccion_factor, 1),
           c.profundidad + 1
    from public.detalle_receta d
    join consumo c on c.receta_id = d.receta_id
    where d.subreceta_id is not null
      and c.profundidad < 20
  ),
  materiales as (
    select d.ingrediente_id,
           sum(d.cantidad * coalesce(d.seccion_factor, 1) * c.multiplicador) as cantidad
    from consumo c
    join public.detalle_receta d
      on d.receta_id = c.receta_id
     and d.ingrediente_id is not null
    group by d.ingrediente_id
  )
  select m.ingrediente_id,
         i.nombre,
         i.unidad_medida,
         m.cantidad,
         i.costo_unitario,
         m.cantidad * i.costo_unitario
  from materiales m
  join public.ingredientes i on i.id = m.ingrediente_id
  where m.cantidad > 0
  order by i.nombre;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.mi_rol()
 RETURNS rol_usuario
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select rol from public.perfiles where id = auth.uid();
$function$
;

CREATE OR REPLACE FUNCTION public.propagar_categoria_a_detalle()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if new.categoria is distinct from old.categoria then
    update public.detalle_receta
    set es_empaque = (new.categoria = 'empaque')
    where ingrediente_id = new.id;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.recalcular_costo_base(p_receta_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
begin
  update recetas
  set
    costo_base = coalesce((
      select sum(
        case
          when d.ingrediente_id is not null then d.cantidad * i.costo_unitario
          else d.cantidad * coalesce(sr.costo_base, 0)
        end * coalesce(d.seccion_factor, 1)
      )
      from detalle_receta d
      left join ingredientes i on i.id = d.ingrediente_id
      left join recetas sr on sr.id = d.subreceta_id
      where d.receta_id = p_receta_id
    ), 0),
    updated_at = now()
  where id = p_receta_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.recalcular_stock_ingrediente()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_id uuid := coalesce(new.ingrediente_id, old.ingrediente_id);
begin
  update public.ingredientes set stock_actual = coalesce((
    select sum(case when tipo = 'entrada' then cantidad else -cantidad end)
    from public.movimientos_inventario where ingrediente_id = v_id
  ), 0)
  where id = v_id;
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.registrar_incidencia_item(p_item_id uuid, p_tipo text, p_nota text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_nota text := btrim(coalesce(p_nota, ''));
  v_item public.plan_items%rowtype;
begin
  if not (public.mi_rol() = any (array['administrador'::public.rol_usuario, 'produccion'::public.rol_usuario])) then
    raise exception 'No tienes permiso para registrar incidencias';
  end if;
  if p_tipo not in ('cancelado', 'perdida') then raise exception 'El motivo debe ser cancelado o perdida'; end if;
  if v_nota = '' then raise exception 'Escribe una nota explicando el motivo'; end if;

  select * into v_item from public.plan_items where id = p_item_id for update;
  if not found then raise exception 'Ítem de plan no encontrado'; end if;
  if v_item.cargado_a_inventario then raise exception 'No se puede marcar un producto que ya está cargado a inventario'; end if;

  update public.plan_items
  set incidencia_tipo = p_tipo, incidencia_nota = v_nota, incidencia_at = now(), incidencia_por = auth.uid()
  where id = p_item_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.registrar_log()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_usuario_id uuid := auth.uid();
  v_usuario_nombre text;
begin
  select nombre into v_usuario_nombre from public.perfiles where id = v_usuario_id;
  insert into public.logs (usuario_id, usuario_nombre, accion, tabla, registro_id, datos_anteriores, datos_nuevos)
  values (
    v_usuario_id,
    coalesce(v_usuario_nombre, 'Sistema'),
    lower(tg_op),
    tg_table_name,
    (case when tg_op = 'DELETE' then old.id else new.id end),
    case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) else null end,
    case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) else null end
  );
  return coalesce(new, old);
end;
$function$
;

CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  new.updated_at = now();
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.sync_es_empaque_desde_ingrediente()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if new.ingrediente_id is null then
    new.es_empaque := coalesce(new.es_empaque, false);
    return new;
  end if;
  select (categoria = 'empaque') into new.es_empaque
  from public.ingredientes
  where id = new.ingrediente_id;
  new.es_empaque := coalesce(new.es_empaque, false);
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.transferir_producto(p_lote_origen_id uuid, p_cantidad integer, p_sede_destino text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_lote public.lotes%rowtype;
  v_lote_destino_id uuid;
  v_rol public.rol_usuario;
begin
  select rol into v_rol from public.perfiles where id = auth.uid();
  if v_rol is null or v_rol not in ('administrador', 'produccion', 'inventario') then
    raise exception 'No tienes permiso para transferir productos';
  end if;

  select * into v_lote from public.lotes where id = p_lote_origen_id for update;
  if not found or v_lote.retirado_at is not null then
    raise exception 'El lote no existe o ya fue retirado';
  end if;
  if p_sede_destino = v_lote.sede then
    raise exception 'La sede destino debe ser distinta a la sede de origen';
  end if;
  if p_cantidad <= 0 or p_cantidad > v_lote.cantidad then
    raise exception 'Cantidad inválida: el lote tiene % disponibles', v_lote.cantidad;
  end if;

  if p_cantidad = v_lote.cantidad then
    update public.lotes set retirado_at = now(), motivo_retiro = 'transferido'
    where id = v_lote.id;
  else
    update public.lotes set cantidad = cantidad - p_cantidad where id = v_lote.id;
  end if;

  insert into public.lotes (receta_id, cantidad, sede, fecha_ingreso, created_by)
  values (v_lote.receta_id, p_cantidad, p_sede_destino, v_lote.fecha_ingreso, auth.uid())
  returning id into v_lote_destino_id;

  insert into public.transferencias_productos
    (receta_id, cantidad, sede_origen, sede_destino, lote_origen_id, lote_destino_id, created_by)
  values
    (v_lote.receta_id, p_cantidad, v_lote.sede, p_sede_destino, v_lote.id, v_lote_destino_id, auth.uid());

  return v_lote_destino_id;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.trg_detalle_receta_evitar_ciclo()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
declare
v_ciclo boolean;
begin
if new.subreceta_id is null then
return new;
end if;
if new.subreceta_id = new.receta_id then
raise exception 'Una receta no puede ser sub-receta de sí misma';
end if;

with recursive descendientes(id, profundidad) as (
select d.subreceta_id, 1
from detalle_receta d
where d.receta_id = new.subreceta_id and d.subreceta_id is not null
union all
select d.subreceta_id, x.profundidad + 1
from detalle_receta d
join descendientes x on d.receta_id = x.id
where d.subreceta_id is not null and x.profundidad < 20
)
select exists (select 1 from descendientes where id = new.receta_id) into v_ciclo;

if v_ciclo then
raise exception 'Sub-receta inválida: generaría un ciclo entre recetas';
end if;
return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.trg_detalle_receta_recalc()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  perform recalcular_costo_base(coalesce(new.receta_id, old.receta_id));
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.trg_ingrediente_recalc()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if new.costo_unitario is distinct from old.costo_unitario then
    perform recalcular_costo_base(d.receta_id)
    from (select distinct receta_id from detalle_receta where ingrediente_id = new.id) d;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.trg_proteger_incidencia_plan_item()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if (old.incidencia_tipo is not null and new.incidencia_tipo is null)
     or (old.incidencia_nota is not null and new.incidencia_nota is null) then
    if public.mi_rol() <> 'administrador' then
      raise exception 'Solo el administrador puede borrar la nota de incidencia';
    end if;
  end if;
  return new;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.trg_subreceta_costo_recalc()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
AS $function$
begin
if new.costo_base is distinct from old.costo_base then
perform recalcular_costo_base(d.receta_id)
from (
select distinct receta_id
from detalle_receta
where subreceta_id = new.id
) d;
end if;
return new;
end;
$function$
;

CREATE TRIGGER detalle_receta_evitar_ciclo BEFORE INSERT OR UPDATE OF receta_id, subreceta_id ON public.detalle_receta FOR EACH ROW EXECUTE FUNCTION trg_detalle_receta_evitar_ciclo();

CREATE TRIGGER detalle_receta_recalc AFTER INSERT OR DELETE OR UPDATE ON public.detalle_receta FOR EACH ROW EXECUTE FUNCTION trg_detalle_receta_recalc();

CREATE TRIGGER ingrediente_recalc AFTER UPDATE ON public.ingredientes FOR EACH ROW EXECUTE FUNCTION trg_ingrediente_recalc();

CREATE TRIGGER subreceta_costo_recalc AFTER UPDATE OF costo_base ON public.recetas FOR EACH ROW EXECUTE FUNCTION trg_subreceta_costo_recalc();

CREATE TRIGGER trg_evitar_ultimo_admin BEFORE UPDATE ON public.perfiles FOR EACH ROW EXECUTE FUNCTION evitar_ultimo_admin();

CREATE TRIGGER trg_log_clientes AFTER INSERT OR DELETE OR UPDATE ON public.clientes FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_detalle_receta AFTER INSERT OR DELETE OR UPDATE ON public.detalle_receta FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_ingredientes AFTER INSERT OR DELETE OR UPDATE ON public.ingredientes FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_lotes AFTER INSERT OR DELETE OR UPDATE ON public.lotes FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_movimientos_inventario AFTER INSERT OR DELETE OR UPDATE ON public.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_pedidos AFTER INSERT OR DELETE OR UPDATE ON public.pedidos FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_perfiles AFTER INSERT OR DELETE OR UPDATE ON public.perfiles FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_plan_items AFTER INSERT OR DELETE OR UPDATE ON public.plan_items FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_planes AFTER INSERT OR DELETE OR UPDATE ON public.planes_produccion FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_recetas AFTER INSERT OR DELETE OR UPDATE ON public.recetas FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_log_transferencias AFTER INSERT OR DELETE OR UPDATE ON public.transferencias_productos FOR EACH ROW EXECUTE FUNCTION registrar_log();

CREATE TRIGGER trg_marcar_completado_at BEFORE UPDATE OF estado ON public.planes_produccion FOR EACH ROW EXECUTE FUNCTION marcar_completado_at();

CREATE TRIGGER trg_pedidos_updated_at BEFORE UPDATE ON public.pedidos FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_planes_updated_at BEFORE UPDATE ON public.planes_produccion FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_propagar_categoria AFTER UPDATE OF categoria ON public.ingredientes FOR EACH ROW EXECUTE FUNCTION propagar_categoria_a_detalle();

CREATE TRIGGER trg_proteger_incidencia_plan_item BEFORE UPDATE ON public.plan_items FOR EACH ROW EXECUTE FUNCTION trg_proteger_incidencia_plan_item();

CREATE TRIGGER trg_recalc_stock AFTER INSERT OR DELETE OR UPDATE ON public.movimientos_inventario FOR EACH ROW EXECUTE FUNCTION recalcular_stock_ingrediente();

CREATE TRIGGER trg_sync_es_empaque BEFORE INSERT OR UPDATE OF ingrediente_id ON public.detalle_receta FOR EACH ROW EXECUTE FUNCTION sync_es_empaque_desde_ingrediente();

create policy "actualizar movimientos" on public.movimientos_inventario as permissive for UPDATE to public using ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario]))) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario])));

create policy "admin actualiza perfiles" on public.perfiles as permissive for UPDATE to public using ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario)) with check ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario));

create policy "admin lee logs" on public.logs as permissive for SELECT to public using ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario));

create policy "admin ve todos los perfiles" on public.perfiles as permissive for SELECT to public using ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario));

create policy "crear transferencias" on public.transferencias_productos as permissive for INSERT to public using (true) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario])));

create policy "editar inv parametros" on public.inventario_parametros as permissive for UPDATE to public using ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario)) with check ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario));

create policy "editar parametros" on public.escandallo_parametros as permissive for UPDATE to public using ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario)) with check ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario));

create policy "escribir alertas" on public.alertas as permissive for INSERT to public using (true) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario])));

create policy "escribir clientes" on public.clientes as permissive for ALL to public using ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario, 'trabajador'::rol_usuario]))) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario, 'trabajador'::rol_usuario])));

create policy "escribir detalle" on public.detalle_receta as permissive for ALL to public using ((mi_rol() = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario]))) with check ((mi_rol() = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario])));

create policy "escribir ingredientes" on public.ingredientes as permissive for ALL to public using ((mi_rol() = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario]))) with check ((mi_rol() = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario])));

create policy "escribir lotes" on public.lotes as permissive for ALL to public using (((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario])) AND ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario) OR (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) IS NULL) OR (sede = ( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())))))) with check (((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario])) AND ((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario) OR (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) IS NULL) OR (sede = ( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid()))))));

create policy "escribir movimientos" on public.movimientos_inventario as permissive for INSERT to public using (true) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario])));

create policy "escribir pedidos" on public.pedidos as permissive for ALL to public using ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario, 'trabajador'::rol_usuario]))) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario, 'trabajador'::rol_usuario])));

create policy "escribir plan_items" on public.plan_items as permissive for ALL to public using ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario]))) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario])));

create policy "escribir planes" on public.planes_produccion as permissive for ALL to public using ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario]))) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario])));

create policy "escribir recetas" on public.recetas as permissive for ALL to public using ((mi_rol() = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario]))) with check ((mi_rol() = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario])));

create policy "crear sedes" on public.sedes as permissive for INSERT to authenticated with check ((mi_rol() = 'administrador'::rol_usuario));
create policy "editar sedes" on public.sedes as permissive for UPDATE to authenticated using ((mi_rol() = 'administrador'::rol_usuario)) with check ((mi_rol() = 'administrador'::rol_usuario));

create policy "leer alertas" on public.alertas as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "leer catalogos" on public.ingredientes as permissive for SELECT to public using (((auth.uid() IS NOT NULL) AND (NOT ((mi_rol() = 'trabajador'::rol_usuario) AND (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) = 'Orinokia'::text)))));

create policy "leer clientes" on public.clientes as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "leer detalle" on public.detalle_receta as permissive for SELECT to public using (((auth.uid() IS NOT NULL) AND (NOT ((mi_rol() = 'trabajador'::rol_usuario) AND (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) = 'Orinokia'::text)))));

create policy "leer inv parametros" on public.inventario_parametros as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "leer lotes" on public.lotes as permissive for SELECT to public using (((( SELECT mi_rol() AS mi_rol) = 'administrador'::rol_usuario) OR (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) IS NULL) OR (sede = ( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())))));

create policy "leer movimientos" on public.movimientos_inventario as permissive for SELECT to public using (((auth.uid() IS NOT NULL) AND (NOT ((mi_rol() = 'trabajador'::rol_usuario) AND (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) = 'Orinokia'::text)))));

create policy "leer parametros" on public.escandallo_parametros as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "leer pedidos" on public.pedidos as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "leer plan_items" on public.plan_items as permissive for SELECT to public using (((auth.uid() IS NOT NULL) AND (NOT ((mi_rol() = 'trabajador'::rol_usuario) AND (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) = 'Orinokia'::text)))));

create policy "leer planes" on public.planes_produccion as permissive for SELECT to public using (((auth.uid() IS NOT NULL) AND (NOT ((mi_rol() = 'trabajador'::rol_usuario) AND (( SELECT perfiles.sede
   FROM perfiles
  WHERE (perfiles.id = auth.uid())) = 'Orinokia'::text)))));

create policy "leer recetas" on public.recetas as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "leer sedes" on public.sedes as permissive for SELECT to authenticated using (true);

create policy "leer tasa" on public.tasa_cambio as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "leer transferencias" on public.transferencias_productos as permissive for SELECT to public using ((auth.uid() IS NOT NULL));

create policy "resolver alertas" on public.alertas as permissive for UPDATE to public using ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario]))) with check ((( SELECT mi_rol() AS mi_rol) = ANY (ARRAY['administrador'::rol_usuario, 'produccion'::rol_usuario, 'inventario'::rol_usuario])));

create policy "ver propio perfil" on public.perfiles as permissive for SELECT to public using ((id = auth.uid()));

grant DELETE on table public.alertas to anon;

grant DELETE on table public.alertas to authenticated;

grant DELETE on table public.alertas to service_role;

grant DELETE on table public.clientes to anon;

grant DELETE on table public.clientes to authenticated;

grant DELETE on table public.clientes to service_role;

grant DELETE on table public.detalle_receta to anon;

grant DELETE on table public.detalle_receta to authenticated;

grant DELETE on table public.detalle_receta to service_role;

grant DELETE on table public.escandallo_parametros to anon;

grant DELETE on table public.escandallo_parametros to authenticated;

grant DELETE on table public.escandallo_parametros to service_role;

grant DELETE on table public.ingredientes to anon;

grant DELETE on table public.ingredientes to authenticated;

grant DELETE on table public.ingredientes to service_role;

grant DELETE on table public.inventario_parametros to anon;

grant DELETE on table public.inventario_parametros to authenticated;

grant DELETE on table public.inventario_parametros to service_role;

grant DELETE on table public.logs to anon;

grant DELETE on table public.logs to authenticated;

grant DELETE on table public.logs to service_role;

grant DELETE on table public.lotes to anon;

grant DELETE on table public.lotes to authenticated;

grant DELETE on table public.lotes to service_role;

grant DELETE on table public.movimientos_inventario to anon;

grant DELETE on table public.movimientos_inventario to authenticated;

grant DELETE on table public.movimientos_inventario to service_role;

grant DELETE on table public.pedidos to anon;

grant DELETE on table public.pedidos to authenticated;

grant DELETE on table public.pedidos to service_role;

grant DELETE on table public.perfiles to anon;

grant DELETE on table public.perfiles to authenticated;

grant DELETE on table public.perfiles to service_role;

grant DELETE on table public.plan_items to anon;

grant DELETE on table public.plan_items to authenticated;

grant DELETE on table public.plan_items to service_role;

grant DELETE on table public.planes_produccion to anon;

grant DELETE on table public.planes_produccion to authenticated;

grant DELETE on table public.planes_produccion to service_role;

grant DELETE on table public.recetas to anon;

grant DELETE on table public.recetas to authenticated;

grant DELETE on table public.recetas to service_role;

-- grant DELETE on table public.sedes to anon; -- revocado: las sedes no se borran

-- grant DELETE on table public.sedes to authenticated; -- revocado: las sedes no se borran

grant DELETE on table public.sedes to service_role;

grant DELETE on table public.tasa_cambio to anon;

grant DELETE on table public.tasa_cambio to authenticated;

grant DELETE on table public.tasa_cambio to service_role;

grant DELETE on table public.transferencias_productos to anon;

grant DELETE on table public.transferencias_productos to authenticated;

grant DELETE on table public.transferencias_productos to service_role;

grant INSERT on table public.alertas to anon;

grant INSERT on table public.alertas to authenticated;

grant INSERT on table public.alertas to service_role;

grant INSERT on table public.clientes to anon;

grant INSERT on table public.clientes to authenticated;

grant INSERT on table public.clientes to service_role;

grant INSERT on table public.detalle_receta to anon;

grant INSERT on table public.detalle_receta to authenticated;

grant INSERT on table public.detalle_receta to service_role;

grant INSERT on table public.escandallo_parametros to anon;

grant INSERT on table public.escandallo_parametros to authenticated;

grant INSERT on table public.escandallo_parametros to service_role;

grant INSERT on table public.ingredientes to anon;

grant INSERT on table public.ingredientes to authenticated;

grant INSERT on table public.ingredientes to service_role;

grant INSERT on table public.inventario_parametros to anon;

grant INSERT on table public.inventario_parametros to authenticated;

grant INSERT on table public.inventario_parametros to service_role;

grant INSERT on table public.logs to anon;

grant INSERT on table public.logs to authenticated;

grant INSERT on table public.logs to service_role;

grant INSERT on table public.lotes to anon;

grant INSERT on table public.lotes to authenticated;

grant INSERT on table public.lotes to service_role;

grant INSERT on table public.movimientos_inventario to anon;

grant INSERT on table public.movimientos_inventario to authenticated;

grant INSERT on table public.movimientos_inventario to service_role;

grant INSERT on table public.pedidos to anon;

grant INSERT on table public.pedidos to authenticated;

grant INSERT on table public.pedidos to service_role;

grant INSERT on table public.perfiles to anon;

grant INSERT on table public.perfiles to authenticated;

grant INSERT on table public.perfiles to service_role;

grant INSERT on table public.plan_items to anon;

grant INSERT on table public.plan_items to authenticated;

grant INSERT on table public.plan_items to service_role;

grant INSERT on table public.planes_produccion to anon;

grant INSERT on table public.planes_produccion to authenticated;

grant INSERT on table public.planes_produccion to service_role;

grant INSERT on table public.recetas to anon;

grant INSERT on table public.recetas to authenticated;

grant INSERT on table public.recetas to service_role;

grant INSERT on table public.sedes to anon;

grant INSERT on table public.sedes to authenticated;

grant INSERT on table public.sedes to service_role;

grant INSERT on table public.tasa_cambio to anon;

grant INSERT on table public.tasa_cambio to authenticated;

grant INSERT on table public.tasa_cambio to service_role;

grant INSERT on table public.transferencias_productos to anon;

grant INSERT on table public.transferencias_productos to authenticated;

grant INSERT on table public.transferencias_productos to service_role;

grant REFERENCES on table public.alertas to anon;

grant REFERENCES on table public.alertas to authenticated;

grant REFERENCES on table public.alertas to service_role;

grant REFERENCES on table public.clientes to anon;

grant REFERENCES on table public.clientes to authenticated;

grant REFERENCES on table public.clientes to service_role;

grant REFERENCES on table public.detalle_receta to anon;

grant REFERENCES on table public.detalle_receta to authenticated;

grant REFERENCES on table public.detalle_receta to service_role;

grant REFERENCES on table public.escandallo_parametros to anon;

grant REFERENCES on table public.escandallo_parametros to authenticated;

grant REFERENCES on table public.escandallo_parametros to service_role;

grant REFERENCES on table public.ingredientes to anon;

grant REFERENCES on table public.ingredientes to authenticated;

grant REFERENCES on table public.ingredientes to service_role;

grant REFERENCES on table public.inventario_parametros to anon;

grant REFERENCES on table public.inventario_parametros to authenticated;

grant REFERENCES on table public.inventario_parametros to service_role;

grant REFERENCES on table public.logs to anon;

grant REFERENCES on table public.logs to authenticated;

grant REFERENCES on table public.logs to service_role;

grant REFERENCES on table public.lotes to anon;

grant REFERENCES on table public.lotes to authenticated;

grant REFERENCES on table public.lotes to service_role;

grant REFERENCES on table public.movimientos_inventario to anon;

grant REFERENCES on table public.movimientos_inventario to authenticated;

grant REFERENCES on table public.movimientos_inventario to service_role;

grant REFERENCES on table public.pedidos to anon;

grant REFERENCES on table public.pedidos to authenticated;

grant REFERENCES on table public.pedidos to service_role;

grant REFERENCES on table public.perfiles to anon;

grant REFERENCES on table public.perfiles to authenticated;

grant REFERENCES on table public.perfiles to service_role;

grant REFERENCES on table public.plan_items to anon;

grant REFERENCES on table public.plan_items to authenticated;

grant REFERENCES on table public.plan_items to service_role;

grant REFERENCES on table public.planes_produccion to anon;

grant REFERENCES on table public.planes_produccion to authenticated;

grant REFERENCES on table public.planes_produccion to service_role;

grant REFERENCES on table public.recetas to anon;

grant REFERENCES on table public.recetas to authenticated;

grant REFERENCES on table public.recetas to service_role;

grant REFERENCES on table public.sedes to anon;

grant REFERENCES on table public.sedes to authenticated;

grant REFERENCES on table public.sedes to service_role;

grant REFERENCES on table public.tasa_cambio to anon;

grant REFERENCES on table public.tasa_cambio to authenticated;

grant REFERENCES on table public.tasa_cambio to service_role;

grant REFERENCES on table public.transferencias_productos to anon;

grant REFERENCES on table public.transferencias_productos to authenticated;

grant REFERENCES on table public.transferencias_productos to service_role;

grant SELECT on table public.alertas to anon;

grant SELECT on table public.alertas to authenticated;

grant SELECT on table public.alertas to service_role;

grant SELECT on table public.clientes to anon;

grant SELECT on table public.clientes to authenticated;

grant SELECT on table public.clientes to service_role;

grant SELECT on table public.detalle_receta to anon;

grant SELECT on table public.detalle_receta to authenticated;

grant SELECT on table public.detalle_receta to service_role;

grant SELECT on table public.escandallo_parametros to anon;

grant SELECT on table public.escandallo_parametros to authenticated;

grant SELECT on table public.escandallo_parametros to service_role;

grant SELECT on table public.ingredientes to anon;

grant SELECT on table public.ingredientes to authenticated;

grant SELECT on table public.ingredientes to service_role;

grant SELECT on table public.inventario_parametros to anon;

grant SELECT on table public.inventario_parametros to authenticated;

grant SELECT on table public.inventario_parametros to service_role;

grant SELECT on table public.logs to anon;

grant SELECT on table public.logs to authenticated;

grant SELECT on table public.logs to service_role;

grant SELECT on table public.lotes to anon;

grant SELECT on table public.lotes to authenticated;

grant SELECT on table public.lotes to service_role;

grant SELECT on table public.movimientos_inventario to anon;

grant SELECT on table public.movimientos_inventario to authenticated;

grant SELECT on table public.movimientos_inventario to service_role;

grant SELECT on table public.pedidos to anon;

grant SELECT on table public.pedidos to authenticated;

grant SELECT on table public.pedidos to service_role;

grant SELECT on table public.perfiles to anon;

grant SELECT on table public.perfiles to authenticated;

grant SELECT on table public.perfiles to service_role;

grant SELECT on table public.plan_items to anon;

grant SELECT on table public.plan_items to authenticated;

grant SELECT on table public.plan_items to service_role;

grant SELECT on table public.planes_produccion to anon;

grant SELECT on table public.planes_produccion to authenticated;

grant SELECT on table public.planes_produccion to service_role;

grant SELECT on table public.recetas to anon;

grant SELECT on table public.recetas to authenticated;

grant SELECT on table public.recetas to service_role;

grant SELECT on table public.sedes to anon;

grant SELECT on table public.sedes to authenticated;

grant SELECT on table public.sedes to service_role;

grant SELECT on table public.tasa_cambio to anon;

grant SELECT on table public.tasa_cambio to authenticated;

grant SELECT on table public.tasa_cambio to service_role;

grant SELECT on table public.transferencias_productos to anon;

grant SELECT on table public.transferencias_productos to authenticated;

grant SELECT on table public.transferencias_productos to service_role;

grant TRIGGER on table public.alertas to anon;

grant TRIGGER on table public.alertas to authenticated;

grant TRIGGER on table public.alertas to service_role;

grant TRIGGER on table public.clientes to anon;

grant TRIGGER on table public.clientes to authenticated;

grant TRIGGER on table public.clientes to service_role;

grant TRIGGER on table public.detalle_receta to anon;

grant TRIGGER on table public.detalle_receta to authenticated;

grant TRIGGER on table public.detalle_receta to service_role;

grant TRIGGER on table public.escandallo_parametros to anon;

grant TRIGGER on table public.escandallo_parametros to authenticated;

grant TRIGGER on table public.escandallo_parametros to service_role;

grant TRIGGER on table public.ingredientes to anon;

grant TRIGGER on table public.ingredientes to authenticated;

grant TRIGGER on table public.ingredientes to service_role;

grant TRIGGER on table public.inventario_parametros to anon;

grant TRIGGER on table public.inventario_parametros to authenticated;

grant TRIGGER on table public.inventario_parametros to service_role;

grant TRIGGER on table public.logs to anon;

grant TRIGGER on table public.logs to authenticated;

grant TRIGGER on table public.logs to service_role;

grant TRIGGER on table public.lotes to anon;

grant TRIGGER on table public.lotes to authenticated;

grant TRIGGER on table public.lotes to service_role;

grant TRIGGER on table public.movimientos_inventario to anon;

grant TRIGGER on table public.movimientos_inventario to authenticated;

grant TRIGGER on table public.movimientos_inventario to service_role;

grant TRIGGER on table public.pedidos to anon;

grant TRIGGER on table public.pedidos to authenticated;

grant TRIGGER on table public.pedidos to service_role;

grant TRIGGER on table public.perfiles to anon;

grant TRIGGER on table public.perfiles to authenticated;

grant TRIGGER on table public.perfiles to service_role;

grant TRIGGER on table public.plan_items to anon;

grant TRIGGER on table public.plan_items to authenticated;

grant TRIGGER on table public.plan_items to service_role;

grant TRIGGER on table public.planes_produccion to anon;

grant TRIGGER on table public.planes_produccion to authenticated;

grant TRIGGER on table public.planes_produccion to service_role;

grant TRIGGER on table public.recetas to anon;

grant TRIGGER on table public.recetas to authenticated;

grant TRIGGER on table public.recetas to service_role;

grant TRIGGER on table public.sedes to anon;

grant TRIGGER on table public.sedes to authenticated;

grant TRIGGER on table public.sedes to service_role;

grant TRIGGER on table public.tasa_cambio to anon;

grant TRIGGER on table public.tasa_cambio to authenticated;

grant TRIGGER on table public.tasa_cambio to service_role;

grant TRIGGER on table public.transferencias_productos to anon;

grant TRIGGER on table public.transferencias_productos to authenticated;

grant TRIGGER on table public.transferencias_productos to service_role;

grant TRUNCATE on table public.alertas to anon;

grant TRUNCATE on table public.alertas to authenticated;

grant TRUNCATE on table public.alertas to service_role;

grant TRUNCATE on table public.clientes to anon;

grant TRUNCATE on table public.clientes to authenticated;

grant TRUNCATE on table public.clientes to service_role;

grant TRUNCATE on table public.detalle_receta to anon;

grant TRUNCATE on table public.detalle_receta to authenticated;

grant TRUNCATE on table public.detalle_receta to service_role;

grant TRUNCATE on table public.escandallo_parametros to anon;

grant TRUNCATE on table public.escandallo_parametros to authenticated;

grant TRUNCATE on table public.escandallo_parametros to service_role;

grant TRUNCATE on table public.ingredientes to anon;

grant TRUNCATE on table public.ingredientes to authenticated;

grant TRUNCATE on table public.ingredientes to service_role;

grant TRUNCATE on table public.inventario_parametros to anon;

grant TRUNCATE on table public.inventario_parametros to authenticated;

grant TRUNCATE on table public.inventario_parametros to service_role;

grant TRUNCATE on table public.logs to anon;

grant TRUNCATE on table public.logs to authenticated;

grant TRUNCATE on table public.logs to service_role;

grant TRUNCATE on table public.lotes to anon;

grant TRUNCATE on table public.lotes to authenticated;

grant TRUNCATE on table public.lotes to service_role;

grant TRUNCATE on table public.movimientos_inventario to anon;

grant TRUNCATE on table public.movimientos_inventario to authenticated;

grant TRUNCATE on table public.movimientos_inventario to service_role;

grant TRUNCATE on table public.pedidos to anon;

grant TRUNCATE on table public.pedidos to authenticated;

grant TRUNCATE on table public.pedidos to service_role;

grant TRUNCATE on table public.perfiles to anon;

grant TRUNCATE on table public.perfiles to authenticated;

grant TRUNCATE on table public.perfiles to service_role;

grant TRUNCATE on table public.plan_items to anon;

grant TRUNCATE on table public.plan_items to authenticated;

grant TRUNCATE on table public.plan_items to service_role;

grant TRUNCATE on table public.planes_produccion to anon;

grant TRUNCATE on table public.planes_produccion to authenticated;

grant TRUNCATE on table public.planes_produccion to service_role;

grant TRUNCATE on table public.recetas to anon;

grant TRUNCATE on table public.recetas to authenticated;

grant TRUNCATE on table public.recetas to service_role;

grant TRUNCATE on table public.sedes to anon;

grant TRUNCATE on table public.sedes to authenticated;

grant TRUNCATE on table public.sedes to service_role;

grant TRUNCATE on table public.tasa_cambio to anon;

grant TRUNCATE on table public.tasa_cambio to authenticated;

grant TRUNCATE on table public.tasa_cambio to service_role;

grant TRUNCATE on table public.transferencias_productos to anon;

grant TRUNCATE on table public.transferencias_productos to authenticated;

grant TRUNCATE on table public.transferencias_productos to service_role;

grant UPDATE on table public.alertas to anon;

grant UPDATE on table public.alertas to authenticated;

grant UPDATE on table public.alertas to service_role;

grant UPDATE on table public.clientes to anon;

grant UPDATE on table public.clientes to authenticated;

grant UPDATE on table public.clientes to service_role;

grant UPDATE on table public.detalle_receta to anon;

grant UPDATE on table public.detalle_receta to authenticated;

grant UPDATE on table public.detalle_receta to service_role;

grant UPDATE on table public.escandallo_parametros to anon;

grant UPDATE on table public.escandallo_parametros to authenticated;

grant UPDATE on table public.escandallo_parametros to service_role;

grant UPDATE on table public.ingredientes to anon;

grant UPDATE on table public.ingredientes to authenticated;

grant UPDATE on table public.ingredientes to service_role;

grant UPDATE on table public.inventario_parametros to anon;

grant UPDATE on table public.inventario_parametros to authenticated;

grant UPDATE on table public.inventario_parametros to service_role;

grant UPDATE on table public.logs to anon;

grant UPDATE on table public.logs to authenticated;

grant UPDATE on table public.logs to service_role;

grant UPDATE on table public.lotes to anon;

grant UPDATE on table public.lotes to authenticated;

grant UPDATE on table public.lotes to service_role;

grant UPDATE on table public.movimientos_inventario to anon;

grant UPDATE on table public.movimientos_inventario to authenticated;

grant UPDATE on table public.movimientos_inventario to service_role;

grant UPDATE on table public.pedidos to anon;

grant UPDATE on table public.pedidos to authenticated;

grant UPDATE on table public.pedidos to service_role;

grant UPDATE on table public.perfiles to anon;

grant UPDATE on table public.perfiles to authenticated;

grant UPDATE on table public.perfiles to service_role;

grant UPDATE on table public.plan_items to anon;

grant UPDATE on table public.plan_items to authenticated;

grant UPDATE on table public.plan_items to service_role;

grant UPDATE on table public.planes_produccion to anon;

grant UPDATE on table public.planes_produccion to authenticated;

grant UPDATE on table public.planes_produccion to service_role;

grant UPDATE on table public.recetas to anon;

grant UPDATE on table public.recetas to authenticated;

grant UPDATE on table public.recetas to service_role;

grant UPDATE on table public.sedes to anon;

grant UPDATE on table public.sedes to authenticated;

grant UPDATE on table public.sedes to service_role;

grant UPDATE on table public.tasa_cambio to anon;

grant UPDATE on table public.tasa_cambio to authenticated;

grant UPDATE on table public.tasa_cambio to service_role;

grant UPDATE on table public.transferencias_productos to anon;

grant UPDATE on table public.transferencias_productos to authenticated;

grant UPDATE on table public.transferencias_productos to service_role;
