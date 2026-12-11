-- =====================================================================
-- 003_equipo_insertar_sin_login.sql — PROPUESTA, pendiente de aprobación
--
-- Problema: index.html no tiene login, así que usa el rol "anon".
-- Con 002_seguridad.sql, "anon" puede LEER equipo pero no AÑADIR.
--
-- Esta migración permite SOLO una cosa más: que "anon" AÑADA equipos.
-- No le deja editar ni borrar, ni tocar ninguna otra tabla.
-- Ojo: cualquiera con el enlace de la web podrá añadir equipos.
-- =====================================================================

grant insert on public.equipo to anon;

create policy "anadir equipo sin login" on public.equipo
  for insert to anon
  with check (length(trim(nombre)) > 0);   -- el nombre no puede estar vacío
