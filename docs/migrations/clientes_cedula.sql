-- Antojito's Cakes — cédula en el catálogo de clientes.
--
-- Prepara la tabla para facturación futura: cada cliente puede tener cédula,
-- teléfono y correo, sin romper los pedidos ya existentes.
-- Idempotente y no destructivo: solo agrega una columna, un CHECK y un índice.

begin;

alter table public.clientes add column if not exists cedula text;

do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'clientes_cedula_formato_check'
  ) then
    alter table public.clientes add constraint clientes_cedula_formato_check
      check (cedula is null or length(btrim(cedula)) between 4 and 20);
  end if;
end $$;

-- Única cuando está cargada; se ignoran vacíos y espacios.
create unique index if not exists clientes_cedula_key
  on public.clientes (btrim(cedula))
  where cedula is not null and btrim(cedula) <> '';

commit;

notify pgrst, 'reload schema';
