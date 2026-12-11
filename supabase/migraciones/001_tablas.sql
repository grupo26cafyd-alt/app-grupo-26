-- =====================================================================
-- 001_tablas.sql — Modelo de datos de la app del club de baloncesto
-- Grupo 26: Daniel Sambade, Marcos Piñeiro, Anton Rivas
-- Traducción del diagrama docs/modelo-er.png a PostgreSQL.
--
-- 11 tablas: 8 entidades + 3 correspondencias N:M.
-- Los atributos derivados del diagrama NO se guardan (se calculan en
-- index.html): "Estado calculado" del jugador, "Duración total" del
-- entrenamiento y "Puntos calculados" de las estadísticas individuales.
--
-- Cómo ejecutarlo: Supabase > SQL Editor > pegar todo > Run.
-- Va dentro de una transacción: o se crea todo, o no se crea nada.
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- ENTIDADES
-- ---------------------------------------------------------------------

-- Equipo: propios (aparecen en la pestaña Clubes) y rivales.
create table public.equipo (
  id_equipo    bigint generated always as identity primary key,
  nombre       text not null,                     -- "Nombre del equipo"
  categoria    text,
  temporada    text,                              -- p. ej. '2026-2027'
  competicion  text,
  tipo         text not null default 'propio'
               check (tipo in ('propio', 'rival'))
);

-- Equipo 1 --Tiene-- N Jugador
create table public.jugador (
  id_jugador        bigint generated always as identity primary key,
  id_equipo         bigint not null
                    references public.equipo (id_equipo) on delete restrict,
  nombre            text not null,
  dni               text unique,
  fecha_nacimiento  date,
  altura            numeric(3,2) check (altura between 1.00 and 2.50),  -- en metros
  peso              numeric(5,2) check (peso between 30 and 200),        -- en kg
  posicion          text,
  dorsal            smallint check (dorsal between 0 and 99)
  -- "Estado calculado (lesionado/no)" -> derivado: se calcula con la tabla lesion.
);

-- Equipo 1 --Cuenta-- N Cuerpo técnico
create table public.cuerpo_tecnico (
  id_cuerpo_tecnico  bigint generated always as identity primary key,
  id_equipo          bigint not null
                     references public.equipo (id_equipo) on delete restrict,
  nombre             text not null,
  dni                text unique,
  cargo              text,                        -- entrenador, ayudante, fisio...
  telefono           text
);

-- Equipo 1 --Organiza-- N Entrenamiento
create table public.entrenamiento (
  id_entrenamiento         bigint generated always as identity primary key,
  id_equipo                bigint not null
                           references public.equipo (id_equipo) on delete restrict,
  fecha                    date not null,
  hora                     time,
  objetivo                 text,
  valoracion_cuerpo_tecnico text
  -- "Duración total" -> derivado: suma de incluye.duracion.
);

-- Catálogo común de ejercicios (no depende de ningún equipo).
create table public.ejercicio (
  id_ejercicio  bigint generated always as identity primary key,
  nombre        text not null,
  descripcion   text,
  objetivo      text,
  intensidad    text,                             -- baja, media, alta...
  material      text,
  video_url     text      -- no está en el diagrama; la app lo usa (YouTube, Vimeo o mp4)
);

-- Jugador 1 --Sufre-- N Lesión
create table public.lesion (
  id_lesion            bigint generated always as identity primary key,
  id_jugador           bigint not null
                       references public.jugador (id_jugador) on delete cascade,
  tipo                 text not null,
  zona                 text,                      -- "Zona de la lesión"
  fecha_inicio         date not null,
  fecha_alta_prevista  date,
  fecha_alta_real      date,  -- no está en el diagrama; la app la usa. Vacía = sigue lesionado
  gravedad             text,                      -- leve, moderada, grave...
  check (fecha_alta_prevista is null or fecha_alta_prevista >= fecha_inicio),
  check (fecha_alta_real     is null or fecha_alta_real     >= fecha_inicio)
);

-- Los equipos que juegan y sus puntos van en la tabla "disputa".
-- (El diagrama pone ID_Equipo en Partido; no se guarda aquí porque ya
--  está en disputa y tenerlo dos veces podría contradecirse.)
create table public.partido (
  id_partido   bigint generated always as identity primary key,
  fecha        date not null,
  competicion  text,
  jornada      smallint check (jornada >= 1)
);

-- Jugador 1 --Registra-- N Asistencia  y  Asistencia N --Corresponde-- 1 Entrenamiento
create table public.asistencia (
  id_asistencia     bigint generated always as identity primary key,
  id_jugador        bigint not null
                    references public.jugador (id_jugador) on delete cascade,
  id_entrenamiento  bigint not null
                    references public.entrenamiento (id_entrenamiento) on delete cascade,
  presente          boolean not null default true,   -- "Presente/ausente"
  justificada       boolean not null default false,  -- falta justificada (si no vino)
  retraso           boolean not null default false,  -- llegó tarde (si vino)
  unique (id_jugador, id_entrenamiento),             -- un solo registro por jugador y sesión
  check (not (presente and justificada)),            -- si vino, no hay falta que justificar
  check (presente or not retraso)                    -- si no vino, no puede llegar tarde
);

-- ---------------------------------------------------------------------
-- CORRESPONDENCIAS N:M
-- ---------------------------------------------------------------------

-- Entrenamiento N --Incluye-- M Ejercicio
create table public.incluye (
  id_entrenamiento  bigint not null
                    references public.entrenamiento (id_entrenamiento) on delete cascade,
  id_ejercicio      bigint not null
                    references public.ejercicio (id_ejercicio) on delete restrict,
  duracion          smallint not null check (duracion > 0),   -- en minutos
  orden             smallint not null check (orden >= 1),
  repeticiones      smallint not null default 1 check (repeticiones >= 1),
  primary key (id_entrenamiento, id_ejercicio),
  unique (id_entrenamiento, orden)                  -- no puede haber dos ejercicios en el mismo puesto
);

-- Equipo N --Disputa-- M Partido (en cada partido juegan 2 equipos)
create table public.disputa (
  id_equipo   bigint not null
              references public.equipo (id_equipo) on delete restrict,
  id_partido  bigint not null
              references public.partido (id_partido) on delete cascade,
  es_local    boolean not null,                     -- "Local/visitante": true = local, false = visitante
  puntos      smallint check (puntos >= 0),         -- vacío hasta que se juegue
  primary key (id_equipo, id_partido)
);

-- Como mucho un equipo local y uno visitante por partido.
create unique index disputa_un_equipo_por_lado
  on public.disputa (id_partido, es_local);

-- Jugador N --Juegan-- M Partido ("Estadísticas individuales")
create table public.estadistica (
  id_estadistica       bigint generated always as identity primary key,
  id_jugador           bigint not null
                       references public.jugador (id_jugador) on delete cascade,
  id_partido           bigint not null
                       references public.partido (id_partido) on delete cascade,
  minutos              smallint not null default 0 check (minutos between 0 and 60),
  rebotes              smallint not null default 0 check (rebotes >= 0),
  asistencias          smallint not null default 0 check (asistencias >= 0),
  robos                smallint not null default 0 check (robos >= 0),
  tapones              smallint not null default 0 check (tapones >= 0),
  perdidas             smallint not null default 0 check (perdidas >= 0),
  faltas               smallint not null default 0 check (faltas between 0 and 6),
  tiros_libres_intentados smallint not null default 0,
  tiros_libres_anotados   smallint not null default 0,
  tiros_2_intentados      smallint not null default 0,
  tiros_2_anotados        smallint not null default 0,
  tiros_3_intentados      smallint not null default 0,
  tiros_3_anotados        smallint not null default 0,
  unique (id_jugador, id_partido),                 -- una sola fila por jugador y partido
  check (tiros_libres_anotados between 0 and tiros_libres_intentados),
  check (tiros_2_anotados      between 0 and tiros_2_intentados),
  check (tiros_3_anotados      between 0 and tiros_3_intentados)
  -- "Puntos calculados" = tiros_libres_anotados + 2*tiros_2_anotados + 3*tiros_3_anotados -> JS
  -- Porcentajes = anotados / intentados -> JS
);

-- ---------------------------------------------------------------------
-- ÍNDICES en claves foráneas
-- PostgreSQL no los crea solo; aceleran los filtros por club, jugador, etc.
-- (Las columnas que ya empiezan una clave primaria o un unique no lo necesitan.)
-- ---------------------------------------------------------------------
create index jugador_equipo_idx            on public.jugador (id_equipo);
create index cuerpo_tecnico_equipo_idx     on public.cuerpo_tecnico (id_equipo);
create index entrenamiento_equipo_idx      on public.entrenamiento (id_equipo);
create index lesion_jugador_idx            on public.lesion (id_jugador);
create index asistencia_entrenamiento_idx  on public.asistencia (id_entrenamiento);
create index incluye_ejercicio_idx         on public.incluye (id_ejercicio);
create index estadistica_partido_idx       on public.estadistica (id_partido);

commit;
