-- ─────────────────────────────────────────────────────────────
-- Consumo real del plan
--
-- Devuelve la materia prima que YA se descontó de Inventario al
-- cargar ítems del plan (confirmar_item_produccion). Se calcula con
-- la misma expansión de recetas y sub-recetas que el descuento real,
-- por lo que no necesita tabla nueva ni backfill.
--
-- El consumo queda ligado al plan: al "Repetir otro día" se crea un
-- plan nuevo con ítems sin cargar, así que el panel empieza en cero.
-- ─────────────────────────────────────────────────────────────

begin;

create or replace function public.consumos_plan(p_plan_id uuid)
returns table (
  ingrediente_id uuid,
  ingrediente text,
  unidad text,
  cantidad numeric,
  costo_unitario numeric,
  costo_total numeric
)
language plpgsql
stable
security definer
set search_path = ''
as $fn$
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
$fn$;

revoke all on function public.consumos_plan(uuid) from public;
revoke all on function public.consumos_plan(uuid) from anon;
grant execute on function public.consumos_plan(uuid) to authenticated;
grant execute on function public.consumos_plan(uuid) to service_role;

commit;
