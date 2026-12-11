-- =====================================================================
-- 002_seguridad.sql — Row Level Security (RLS) y políticas iniciales
-- Ejecutar DESPUÉS de 001_tablas.sql (Supabase > SQL Editor > Run).
--
-- Idea básica:
--   * Con RLS activado, una tabla está CERRADA para la API pública hasta que
--     una política (policy) permita algo concreto.
--   * La app usa en el navegador la clave pública (publishable / anon). Esa
--     clave la puede ver cualquiera, así que lo que protege los datos son
--     estas políticas, no la clave.
--   * Roles de Supabase:
--       anon          -> visitante sin iniciar sesión
--       authenticated -> usuario que ha iniciado sesión (Supabase Auth)
--
-- Políticas iniciales (las mismas para las 11 tablas):
--   1) "lectura publica":   anon y authenticated pueden LEER (select).
--   2) "escritura con sesion": solo authenticated puede CREAR, EDITAR y
--      BORRAR (insert, update, delete).
--
-- Al final hay un bloque OPCIONAL, comentado, por si la app no tiene login.
-- =====================================================================

begin;

-- equipo ------------------------------------------------------------
alter table public.equipo enable row level security;

grant select on public.equipo to anon;
grant select, insert, update, delete on public.equipo to authenticated;

create policy "lectura publica" on public.equipo
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.equipo
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- jugador ------------------------------------------------------------
alter table public.jugador enable row level security;

grant select on public.jugador to anon;
grant select, insert, update, delete on public.jugador to authenticated;

create policy "lectura publica" on public.jugador
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.jugador
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- cuerpo_tecnico ------------------------------------------------------------
alter table public.cuerpo_tecnico enable row level security;

grant select on public.cuerpo_tecnico to anon;
grant select, insert, update, delete on public.cuerpo_tecnico to authenticated;

create policy "lectura publica" on public.cuerpo_tecnico
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.cuerpo_tecnico
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- entrenamiento ------------------------------------------------------------
alter table public.entrenamiento enable row level security;

grant select on public.entrenamiento to anon;
grant select, insert, update, delete on public.entrenamiento to authenticated;

create policy "lectura publica" on public.entrenamiento
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.entrenamiento
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- ejercicio ------------------------------------------------------------
alter table public.ejercicio enable row level security;

grant select on public.ejercicio to anon;
grant select, insert, update, delete on public.ejercicio to authenticated;

create policy "lectura publica" on public.ejercicio
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.ejercicio
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- lesion ------------------------------------------------------------
alter table public.lesion enable row level security;

grant select on public.lesion to anon;
grant select, insert, update, delete on public.lesion to authenticated;

create policy "lectura publica" on public.lesion
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.lesion
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- partido ------------------------------------------------------------
alter table public.partido enable row level security;

grant select on public.partido to anon;
grant select, insert, update, delete on public.partido to authenticated;

create policy "lectura publica" on public.partido
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.partido
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- asistencia ------------------------------------------------------------
alter table public.asistencia enable row level security;

grant select on public.asistencia to anon;
grant select, insert, update, delete on public.asistencia to authenticated;

create policy "lectura publica" on public.asistencia
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.asistencia
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- incluye ------------------------------------------------------------
alter table public.incluye enable row level security;

grant select on public.incluye to anon;
grant select, insert, update, delete on public.incluye to authenticated;

create policy "lectura publica" on public.incluye
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.incluye
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- disputa ------------------------------------------------------------
alter table public.disputa enable row level security;

grant select on public.disputa to anon;
grant select, insert, update, delete on public.disputa to authenticated;

create policy "lectura publica" on public.disputa
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.disputa
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

-- estadistica ------------------------------------------------------------
alter table public.estadistica enable row level security;

grant select on public.estadistica to anon;
grant select, insert, update, delete on public.estadistica to authenticated;

create policy "lectura publica" on public.estadistica
  for select to anon, authenticated
  using (true);

create policy "escritura con sesion" on public.estadistica
  for all to authenticated
  using ((select auth.uid()) is not null)
  with check ((select auth.uid()) is not null);

commit;

-- =====================================================================
-- OPCIONAL — SOLO si la app NO tiene inicio de sesión.
-- Sin login, el navegador siempre usa el rol "anon" y no podría guardar
-- nada con las políticas de arriba. Este bloque deja que CUALQUIERA con el
-- enlace de la web cree, edite y borre datos. Aceptable para una práctica
-- con datos de prueba; NO para datos reales de personas.
-- Para usarlo: quitar los "--" del principio de cada línea y ejecutarlo.
-- =====================================================================
-- do $$
-- declare t text;
-- begin
--   foreach t in array array['equipo','jugador','cuerpo_tecnico','entrenamiento',
--     'ejercicio','lesion','partido','asistencia','incluye','disputa','estadistica']
--   loop
--     execute format('grant insert, update, delete on public.%I to anon', t);
--     execute format('create policy "escritura sin login" on public.%I
--                       for all to anon using (true) with check (true)', t);
--   end loop;
-- end $$;
