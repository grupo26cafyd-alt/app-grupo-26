-- =====================================================================
-- 005_editar_borrar_sin_login.sql — PROPUESTA, pendiente de aprobación
--
-- La app copiada tiene botones de Editar y Borrar, y guarda la asistencia
-- y las estadísticas con "upsert" (crear o, si ya existe, actualizar).
-- Hasta ahora el rol "anon" (página sin login) solo podía leer y añadir.
--
-- Esta migración permite a "anon" EDITAR (update) y BORRAR (delete) en
-- las 11 tablas. Ojo: cualquiera con el enlace de la web podrá cambiar y
-- borrar datos. Aceptable para la práctica con datos inventados; para
-- datos reales habría que añadir inicio de sesión.
--
-- Las reglas de las tablas siguen funcionando: no se puede borrar un
-- equipo con jugadores ni un ejercicio usado en un entrenamiento
-- (ON DELETE RESTRICT), y siguen todos los CHECK.
-- =====================================================================

do $$
declare t text;
begin
  foreach t in array array['equipo','jugador','cuerpo_tecnico','entrenamiento',
    'ejercicio','lesion','partido','asistencia','incluye','disputa','estadistica']
  loop
    execute format('grant update, delete on public.%I to anon', t);
    execute format('create policy "editar sin login" on public.%I
                      for update to anon using (true) with check (true)', t);
    execute format('create policy "borrar sin login" on public.%I
                      for delete to anon using (true)', t);
  end loop;
end $$;
