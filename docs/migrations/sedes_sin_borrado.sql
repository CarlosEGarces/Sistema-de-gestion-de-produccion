-- Sedes: baja lógica, sin borrado físico.
--
-- El módulo ya no tiene botón "Borrar": una sede se desactiva y deja de
-- aparecer en los formularios, pero permanece en el catálogo para el
-- historial. Esta migración lo hace cumplir también en la base de datos:
-- authenticated puede crear y editar sedes, pero NO borrarlas.
--
-- Idempotente. Reversible: volver a otorgar DELETE y la policy original
-- "escribir sedes" (ambas están en docs/schema_completo.sql).

begin;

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

revoke delete on public.sedes from authenticated;
revoke delete on public.sedes from anon;

commit;

notify pgrst, 'reload schema';
