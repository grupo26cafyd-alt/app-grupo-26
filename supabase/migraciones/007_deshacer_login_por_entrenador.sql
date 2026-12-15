-- =====================================================================
-- 007_deshacer_login_por_entrenador.sql — PEDIDA por el grupo y aplicada
--
-- Deshace la 006: quita las políticas "solo lo mio", vuelve a crear las
-- políticas de las migraciones 002 a 005 (sin login se puede leer, añadir,
-- editar y borrar) y borra la columna id_usuario, que estaba vacía.
-- Supabase queda igual que antes de la 006.
-- =====================================================================

do $$
declare t text;
begin
  foreach t in array array['equipo','jugador','cuerpo_tecnico','entrenamiento','ejercicio','lesion','partido','asistencia','incluye','disputa','estadistica']
  loop
    execute format('drop policy "solo lo mio" on public.%I', t);
    -- 002: lectura publica + escritura con sesion
    execute format('grant select on public.%I to anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('create policy "lectura publica" on public.%I for select to anon, authenticated using (true)', t);
    execute format('create policy "escritura con sesion" on public.%I for all to authenticated using ((select auth.uid()) is not null) with check ((select auth.uid()) is not null)', t);
    -- 003/004: insertar sin login (permiso)
    execute format('grant insert on public.%I to anon', t);
    -- 005: editar y borrar sin login
    execute format('grant update, delete on public.%I to anon', t);
    execute format('create policy "editar sin login" on public.%I for update to anon using (true) with check (true)', t);
    execute format('create policy "borrar sin login" on public.%I for delete to anon using (true)', t);
  end loop;
end $$;

-- 003
create policy "anadir equipo sin login" on public.equipo for insert to anon with check (length(trim(nombre)) > 0);
-- 004
create policy "anadir sin login" on public.jugador for insert to anon with check (length(trim(nombre)) > 0);
create policy "anadir sin login" on public.cuerpo_tecnico for insert to anon with check (length(trim(nombre)) > 0);
create policy "anadir sin login" on public.ejercicio for insert to anon with check (length(trim(nombre)) > 0);
create policy "anadir sin login" on public.lesion for insert to anon with check (length(trim(tipo)) > 0);
create policy "anadir sin login" on public.entrenamiento for insert to anon with check (true);
create policy "anadir sin login" on public.partido for insert to anon with check (true);
create policy "anadir sin login" on public.asistencia for insert to anon with check (true);
create policy "anadir sin login" on public.incluye for insert to anon with check (true);
create policy "anadir sin login" on public.disputa for insert to anon with check (true);
create policy "anadir sin login" on public.estadistica for insert to anon with check (true);

-- 006: quitar la columna dueño (sus índices se borran con ella)
alter table public.equipo    drop column id_usuario;
alter table public.partido   drop column id_usuario;
alter table public.ejercicio drop column id_usuario;
