-- Cédula obligatoria y única en clientes.
-- Requiere haber completado la cédula de los clientes existentes.
-- Idempotente. Reversible con: alter table public.clientes alter column cedula drop not null;

begin;

do $$
begin
  if exists (select 1 from public.clientes where cedula is null or btrim(cedula) = '') then
    raise exception 'Hay clientes sin cédula; completalos antes de exigirla';
  end if;
end $$;

alter table public.clientes alter column cedula set not null;

-- Unicidad sin importar espacios ni mayúsculas/minúsculas.
drop index if exists public.clientes_cedula_key;
create unique index clientes_cedula_key
  on public.clientes (lower(btrim(cedula)))
  where btrim(cedula) <> '';

commit;

notify pgrst, 'reload schema';
