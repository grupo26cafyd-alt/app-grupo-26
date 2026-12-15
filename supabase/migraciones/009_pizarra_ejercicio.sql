-- =====================================================================
-- 009_pizarra_ejercicio.sql — APROBADA por el grupo ("haz lo que haga falta") y aplicada el 15-12-2026
--
-- Para que cada entrenador pueda dibujar la pizarra de un ejercicio con el
-- editor de la app, el dibujo se tiene que guardar en algún sitio.
--
-- Qué hace: añade a la tabla ejercicio una columna "pizarra" de tipo jsonb
-- (un texto con formato JSON que Postgres entiende). Ejemplo de lo que guarda:
--   { "v": 1, "el": [ {"t":"O","x":120,"y":110},
--                     {"t":"pase","x1":120,"y1":110,"x2":42,"y2":80} ] }
--   t = O atacante | X defensor | B balón | C cono | mov | pase | bote | tiro
--
-- Es opcional (puede estar vacía): si un ejercicio no tiene pizarra, la app
-- sigue usando el dibujo automático. No hace falta tocar las políticas: la
-- regla "solo lo mio" de ejercicio ya protege la fila entera.
-- =====================================================================

alter table public.ejercicio add column pizarra jsonb;

-- Comprobación sencilla: si hay pizarra, debe ser un objeto con una lista "el"
alter table public.ejercicio add constraint ejercicio_pizarra_formato
  check (pizarra is null or (jsonb_typeof(pizarra) = 'object' and jsonb_typeof(pizarra -> 'el') = 'array'));
