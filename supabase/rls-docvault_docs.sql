-- DocVault · cerrar la tabla docvault_docs
-- Hoy cualquiera con la llave pública puede leer TODAS las bóvedas (blob + salt)
-- y probar PINs de 4 dígitos en su propia computadora, sin límite.
-- Con esto, cada petición solo ve la fila cuyo vault_id manda en el header x-vault-id
-- (la app ya lo manda desde la versión con archivos cifrados).
--
-- CÓMO: Supabase > SQL Editor > pegar todo > Run.
-- ANTES: publicar la versión nueva de la app (si no, la app vieja deja de abrir bóvedas).

alter table public.docvault_docs enable row level security;

-- Quita TODAS las políticas anteriores de esta tabla (las que dejaban leer todo)
do $$
declare p record;
begin
  for p in select policyname from pg_policies
           where schemaname = 'public' and tablename = 'docvault_docs'
  loop
    execute format('drop policy %I on public.docvault_docs', p.policyname);
  end loop;
end $$;

create policy dv_select_own on public.docvault_docs
  for select to anon
  using (vault_id = current_setting('request.headers', true)::json->>'x-vault-id');

create policy dv_insert_own on public.docvault_docs
  for insert to anon
  with check (vault_id = current_setting('request.headers', true)::json->>'x-vault-id');

create policy dv_update_own on public.docvault_docs
  for update to anon
  using (vault_id = current_setting('request.headers', true)::json->>'x-vault-id')
  with check (vault_id = current_setting('request.headers', true)::json->>'x-vault-id');

-- Sin política de DELETE: nadie puede borrar bóvedas con la llave pública.

-- PRUEBA después de correrlo (debe devolver 0 filas sin el header):
--   select count(*) from public.docvault_docs;   -- como anon, vía la API
