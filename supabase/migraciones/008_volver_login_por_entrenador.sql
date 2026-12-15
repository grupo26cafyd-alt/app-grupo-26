-- =====================================================================
-- 008_volver_login_por_entrenador.sql — APROBADA por el grupo y aplicada (vuelve a poner la 006, que la 007 había deshecho)
--
-- Objetivo: cada entrenador inicia sesión con su correo y contraseña
-- (Supabase Auth) y SOLO ve y cambia SUS datos.
--
-- Qué hace:
--   1) Añade la columna id_usuario (el "dueño") a las 3 tablas que no
--      cuelgan de otra: equipo, partido y ejercicio. Su valor por defecto
--      es auth.uid(), el id del usuario que ha iniciado sesión, así que la
--      app no tiene que enviarlo: Supabase lo rellena solo al insertar.
--      El resto de tablas cuelgan de estas (un jugador es de un equipo, una
--      lesión es de un jugador...), así que no necesitan columna nueva.
--   2) Borra TODAS las políticas antiguas (las de "sin login") y quita los
--      permisos al rol anon: sin iniciar sesión ya no se ve nada.
--   3) Crea una política por tabla para el rol authenticated:
--        "solo lo mio": puedes leer, añadir, editar y borrar una fila
--        solo si es tuya (directamente o a través de su equipo/partido).
--
-- Los datos que ya existen se quedan con id_usuario vacío (nadie los ve)
-- hasta que se asignen a una cuenta con el bloque del final.
-- =====================================================================

begin;

-- 1) Columna dueño ----------------------------------------------------
alter table public.equipo    add column id_usuario uuid default auth.uid() references auth.users (id) on delete cascade;
alter table public.partido   add column id_usuario uuid default auth.uid() references auth.users (id) on delete cascade;
alter table public.ejercicio add column id_usuario uuid default auth.uid() references auth.users (id) on delete cascade;

create index equipo_id_usuario_idx    on public.equipo (id_usuario);
create index partido_id_usuario_idx   on public.partido (id_usuario);
create index ejercicio_id_usuario_idx on public.ejercicio (id_usuario);

-- 2) Fuera las políticas antiguas y los permisos de anon ----------------
do $$
declare p record;
begin
  for p in select policyname, tablename from pg_policies
           where schemaname = 'public' and tablename in ('equipo','jugador','cuerpo_tecnico','entrenamiento',
             'ejercicio','lesion','partido','asistencia','incluye','disputa','estadistica')
  loop
    execute format('drop policy %I on public.%I', p.policyname, p.tablename);
  end loop;
end $$;

revoke all on public.equipo, public.jugador, public.cuerpo_tecnico, public.entrenamiento, public.ejercicio,
              public.lesion, public.partido, public.asistencia, public.incluye, public.disputa, public.estadistica
  from anon;
grant select, insert, update, delete on public.equipo, public.jugador, public.cuerpo_tecnico, public.entrenamiento,
  public.ejercicio, public.lesion, public.partido, public.asistencia, public.incluye, public.disputa, public.estadistica
  to authenticated;

-- 3) Una política "solo lo mio" por tabla --------------------------------
-- (select auth.uid()) se escribe entre paréntesis para que Postgres lo
-- calcule una vez por consulta y no una vez por fila (más rápido).

-- Tablas con dueño directo
create policy "solo lo mio" on public.equipo for all to authenticated
  using (id_usuario = (select auth.uid())) with check (id_usuario = (select auth.uid()));
create policy "solo lo mio" on public.partido for all to authenticated
  using (id_usuario = (select auth.uid())) with check (id_usuario = (select auth.uid()));
create policy "solo lo mio" on public.ejercicio for all to authenticated
  using (id_usuario = (select auth.uid())) with check (id_usuario = (select auth.uid()));

-- Tablas que cuelgan de un equipo: es mío si el equipo es mío
create policy "solo lo mio" on public.jugador for all to authenticated
  using (exists (select 1 from public.equipo e where e.id_equipo = jugador.id_equipo and e.id_usuario = (select auth.uid())))
  with check (exists (select 1 from public.equipo e where e.id_equipo = jugador.id_equipo and e.id_usuario = (select auth.uid())));
create policy "solo lo mio" on public.cuerpo_tecnico for all to authenticated
  using (exists (select 1 from public.equipo e where e.id_equipo = cuerpo_tecnico.id_equipo and e.id_usuario = (select auth.uid())))
  with check (exists (select 1 from public.equipo e where e.id_equipo = cuerpo_tecnico.id_equipo and e.id_usuario = (select auth.uid())));
create policy "solo lo mio" on public.entrenamiento for all to authenticated
  using (exists (select 1 from public.equipo e where e.id_equipo = entrenamiento.id_equipo and e.id_usuario = (select auth.uid())))
  with check (exists (select 1 from public.equipo e where e.id_equipo = entrenamiento.id_equipo and e.id_usuario = (select auth.uid())));

-- disputa: el equipo y el partido tienen que ser míos
create policy "solo lo mio" on public.disputa for all to authenticated
  using (exists (select 1 from public.equipo e where e.id_equipo = disputa.id_equipo and e.id_usuario = (select auth.uid())))
  with check (exists (select 1 from public.equipo e where e.id_equipo = disputa.id_equipo and e.id_usuario = (select auth.uid()))
          and exists (select 1 from public.partido p where p.id_partido = disputa.id_partido and p.id_usuario = (select auth.uid())));

-- Tablas que cuelgan de un jugador: es mío si el jugador es mío
-- (la consulta a jugador ya pasa por su propia política "solo lo mio")
create policy "solo lo mio" on public.lesion for all to authenticated
  using (exists (select 1 from public.jugador j where j.id_jugador = lesion.id_jugador))
  with check (exists (select 1 from public.jugador j where j.id_jugador = lesion.id_jugador));
create policy "solo lo mio" on public.estadistica for all to authenticated
  using (exists (select 1 from public.jugador j where j.id_jugador = estadistica.id_jugador))
  with check (exists (select 1 from public.jugador j where j.id_jugador = estadistica.id_jugador)
          and exists (select 1 from public.partido p where p.id_partido = estadistica.id_partido));
create policy "solo lo mio" on public.asistencia for all to authenticated
  using (exists (select 1 from public.jugador j where j.id_jugador = asistencia.id_jugador))
  with check (exists (select 1 from public.jugador j where j.id_jugador = asistencia.id_jugador)
          and exists (select 1 from public.entrenamiento x where x.id_entrenamiento = asistencia.id_entrenamiento));

-- incluye: el entrenamiento y el ejercicio tienen que ser míos
create policy "solo lo mio" on public.incluye for all to authenticated
  using (exists (select 1 from public.entrenamiento x where x.id_entrenamiento = incluye.id_entrenamiento))
  with check (exists (select 1 from public.entrenamiento x where x.id_entrenamiento = incluye.id_entrenamiento)
          and exists (select 1 from public.ejercicio j where j.id_ejercicio = incluye.id_ejercicio));

commit;

-- =====================================================================
-- DESPUÉS, ya aplicado: los datos que existían (CB Facultad, sus 3 rivales,
-- sus 3 partidos y los 6 ejercicios) se asignaron a la cuenta del grupo:
--
-- update public.equipo    set id_usuario = (select id from auth.users where email = 'CORREO') where id_usuario is null;
-- update public.partido   set id_usuario = (select id from auth.users where email = 'CORREO') where id_usuario is null;
-- update public.ejercicio set id_usuario = (select id from auth.users where email = 'CORREO') where id_usuario is null;
-- =====================================================================
