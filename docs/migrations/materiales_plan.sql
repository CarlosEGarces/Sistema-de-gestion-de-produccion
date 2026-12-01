-- Producción: proyección de materiales de un plan
-- Devuelve, por ingrediente, cuánto consumirían los ítems pendientes del plan,
-- cuánto hay en stock y cuánto quedaría. Usa la MISMA expansión de recetas y
-- sub-recetas que confirmar_item_produccion(), para que la lista no difiera del
-- descuento real.
--
-- Idempotente. Ejecutar en el SQL Editor de Supabase antes de usar el panel
-- "Materiales del plan".

begin;

create or replace function public.materiales_plan(p_plan_id uuid)
returns table (
  ingrediente_id uuid,
  ingrediente    text,
  unidad         text,
  necesario      numeric,
  stock_actual   numeric,
  quedaria       numeric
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
    raise exception 'No tienes permiso para ver los materiales del plan';
  end if;

  return query
  with recursive consumo(receta_id, multiplicador, profundidad) as (
    -- Cada ítem pendiente arranca con su cantidad a producir como multiplicador.
    select pi.receta_id,
           coalesce(pi.cantidad_producida, pi.cantidad_planificada)::numeric,
           0
    from public.plan_items pi
    where pi.plan_id = p_plan_id
      and not pi.cargado_a_inventario
      and pi.incidencia_tipo is null
      and coalesce(pi.cantidad_producida, pi.cantidad_planificada) > 0
    union all
    -- Las sub-recetas se expanden con su cantidad y factor de sección.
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
$fn$;

revoke all on function public.materiales_plan(uuid) from public;
revoke all on function public.materiales_plan(uuid) from anon;
grant execute on function public.materiales_plan(uuid) to authenticated;
grant execute on function public.materiales_plan(uuid) to service_role;

commit;
