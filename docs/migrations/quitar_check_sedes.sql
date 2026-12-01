-- Quitar los CHECK de sede con valores fijos.
--
-- Después de docs/migrations/sedes.sql, la integridad la garantiza la FK a
-- public.sedes(codigo). Estos CHECK son redundantes y, peor, impiden crear
-- una sede nueva: cualquier INSERT con un código nuevo falla aunque exista
-- en public.sedes.
--
-- Idempotente. Reversible: se pueden volver a crear con los ALTER TABLE
-- originales que aparecen en docs/schema_completo.sql.

begin;

alter table public.lotes                  drop constraint if exists lotes_sede_check;
alter table public.pedidos                drop constraint if exists pedidos_sede_check;
alter table public.perfiles               drop constraint if exists perfiles_sede_check;
alter table public.plan_items             drop constraint if exists plan_items_sede_check;
alter table public.transferencias_productos drop constraint if exists transferencias_productos_sede_origen_check;
alter table public.transferencias_productos drop constraint if exists transferencias_productos_sede_destino_check;

commit;

notify pgrst, 'reload schema';
