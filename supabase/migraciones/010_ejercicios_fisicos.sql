-- =====================================================================
-- 010_ejercicios_fisicos.sql — APROBADA por el grupo y aplicada el 15-12-2026
--
-- Para separar en la app los ejercicios con balón (en pista) de los
-- ejercicios físicos (recorridos de varias estaciones).
-- No se crea ninguna tabla nueva: siguen siendo las 11 de siempre.
--
-- 1) Columna "tipo" en ejercicio: 'pista' (con balón) o 'fisico'.
--    Los ejercicios que ya existen quedan como 'pista'.
-- 2) Columna "recorrido" (jsonb) en ejercicio: solo la usan los físicos.
--    Ejemplo de lo que guarda:
--      { "vueltas": 2, "descanso_vuelta": 90,
--        "estaciones": [ {"nombre":"Sentadillas","series":3,"trabajo":40,"reps":null,"descanso":20} ] }
--    trabajo y descanso van en segundos; reps (repeticiones) es opcional.
--    La duración total NO se guarda: la calcula la app (atributo derivado).
--
-- Seguridad: no cambia. La política "solo lo mio" de ejercicio ya cubre
-- las columnas nuevas.
-- =====================================================================
alter table public.ejercicio
  add column tipo text not null default 'pista' check (tipo in ('pista', 'fisico')),
  add column recorrido jsonb check (recorrido is null or
    (jsonb_typeof(recorrido) = 'object' and jsonb_typeof(recorrido -> 'estaciones') = 'array'));
