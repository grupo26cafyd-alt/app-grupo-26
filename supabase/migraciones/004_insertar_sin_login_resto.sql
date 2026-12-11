-- =====================================================================
-- 004_insertar_sin_login_resto.sql — APROBADA por el grupo y aplicada
--
-- index.html no tiene login: usa el rol "anon".
-- La 003 ya dejaba a "anon" añadir equipos. Esta hace lo mismo con las
-- otras 10 tablas: SOLO AÑADIR (insert). No permite editar ni borrar.
-- Ojo: cualquiera con el enlace de la web podrá añadir registros.
--
-- En "with check" va una condición que la fila nueva tiene que cumplir.
-- Donde hay un nombre o tipo, se exige que no esté vacío. En el resto se
-- pone "true" (cualquier fila vale) porque las demás reglas ya las
-- comprueban las restricciones de 001_tablas.sql (NOT NULL, CHECK, FK).
-- =====================================================================

grant insert on public.jugador, public.cuerpo_tecnico, public.entrenamiento,
                public.ejercicio, public.lesion, public.partido, public.asistencia,
                public.incluye, public.disputa, public.estadistica
  to anon;

create policy "anadir sin login" on public.jugador
  for insert to anon with check (length(trim(nombre)) > 0);

create policy "anadir sin login" on public.cuerpo_tecnico
  for insert to anon with check (length(trim(nombre)) > 0);

create policy "anadir sin login" on public.ejercicio
  for insert to anon with check (length(trim(nombre)) > 0);

create policy "anadir sin login" on public.lesion
  for insert to anon with check (length(trim(tipo)) > 0);

create policy "anadir sin login" on public.entrenamiento
  for insert to anon with check (true);

create policy "anadir sin login" on public.partido
  for insert to anon with check (true);

create policy "anadir sin login" on public.asistencia
  for insert to anon with check (true);

create policy "anadir sin login" on public.incluye
  for insert to anon with check (true);

create policy "anadir sin login" on public.disputa
  for insert to anon with check (true);

create policy "anadir sin login" on public.estadistica
  for insert to anon with check (true);
