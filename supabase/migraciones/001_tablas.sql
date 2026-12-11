-- =====================================================================
-- 001_tablas.sql — Modelo de datos de la app del club de baloncesto
-- Grupo 26: Daniel Sambade, Marcos Piñeiro, Anton Rivas
--
-- 11 tablas: 8 entidades + 3 correspondencias N:M.
-- Los atributos derivados (estado del jugador, duración total, resultado,
-- puntos, porcentajes, medias...) NO se guardan: se calculan en index.html.
--
-- Cómo ejecutarlo: Supabase > SQL Editor > pegar todo > Run.
-- Va dentro de una transacción: o se crea todo, o no se crea nada.
-- =====================================================================

begin;

-- ---------------------------------------------------------------------
-- ENTIDADES
-- ---------------------------------------------------------------------

-- Equipos propios (es_propio = true, aparecen en la pestaña Clubes)
-- y equipos rivales (es_propio = false).
create table public.equipo (
  id          bigint generated always as identity primary key,
  nombre      text    not null,
  categoria   text,                               -- p. ej. "Junior", "Senior"
  ciudad      text,
  es_propio   boolean not null default false,
  creado_en   timestamptz not null default now()
);

create table public.jugador (
  id               bigint generated always as identity primary key,
  equipo_id        bigint not null
                   references public.equipo (id) on delete restrict,
  nombre           text not null,
  apellidos        text,
  dorsal           smallint check (dorsal between 0 and 99),
  posicion         text check (posicion in ('base', 'escolta', 'alero', 'ala-pivot', 'pivot')),
  fecha_nacimiento date,
  altura_cm        smallint check (altura_cm between 100 and 250),
  creado_en        timestamptz not null default now()
  -- "estado" (disponible / lesionado) es derivado: se calcula con la tabla lesion.
);

create table public.cuerpo_tecnico (
  id         bigint generated always as identity primary key,
  equipo_id  bigint not null
             references public.equipo (id) on delete restrict,
  nombre     text not null,
  apellidos  text,
  rol        text not null default 'entrenador',  -- entrenador, ayudante, preparador fisico, fisioterapeuta, delegado...
  telefono   text,
  email      text,
  creado_en  timestamptz not null default now()
);

create table public.entrenamiento (
  id          bigint generated always as identity primary key,
  equipo_id   bigint not null
              references public.equipo (id) on delete restrict,
  fecha       date not null,
  hora_inicio time,
  lugar       text,
  objetivo    text,
  creado_en   timestamptz not null default now()
  -- "duracion total" es derivada: suma de incluye.duracion_min.
);

-- Catálogo común de ejercicios, reutilizable en cualquier entrenamiento.
create table public.ejercicio (
  id           bigint generated always as identity primary key,
  nombre       text not null,
  descripcion  text,
  tipo         text,                              -- tiro, defensa, fisico, tactica...
  video_url    text,                              -- YouTube, Vimeo o mp4
  creado_en    timestamptz not null default now()
);

create table public.lesion (
  id                   bigint generated always as identity primary key,
  jugador_id           bigint not null
                       references public.jugador (id) on delete cascade,
  tipo                 text not null,             -- esguince, rotura fibrilar...
  descripcion          text,
  fecha_lesion         date not null,
  fecha_alta_prevista  date,
  fecha_alta_real      date,                      -- vacía mientras siga lesionado
  creado_en            timestamptz not null default now(),
  check (fecha_alta_prevista is null or fecha_alta_prevista >= fecha_lesion),
  check (fecha_alta_real     is null or fecha_alta_real     >= fecha_lesion)
);

-- Los equipos que juegan y sus puntos van en la tabla "disputa".
create table public.partido (
  id           bigint generated always as identity primary key,
  fecha        date not null,
  hora         time,
  lugar        text,
  competicion  text,                              -- liga, copa, amistoso...
  jornada      smallint,
  creado_en    timestamptz not null default now()
  -- "resultado" (victoria/derrota) es derivado: se comparan los puntos de disputa.
);

-- Pase de lista: un jugador en un entrenamiento.
create table public.asistencia (
  id                bigint generated always as identity primary key,
  jugador_id        bigint not null
                    references public.jugador (id) on delete cascade,
  entrenamiento_id  bigint not null
                    references public.entrenamiento (id) on delete cascade,
  presente          boolean not null default true,
  justificada       boolean not null default false,  -- falta justificada (si no vino)
  retraso           boolean not null default false,  -- llegó tarde (si vino)
  observaciones     text,
  unique (jugador_id, entrenamiento_id),             -- un solo registro por jugador y sesión
  check (not (presente and justificada)),            -- si vino, no hay falta que justificar
  check (presente or not retraso)                    -- si no vino, no puede llegar tarde
);

-- ---------------------------------------------------------------------
-- CORRESPONDENCIAS N:M
-- ---------------------------------------------------------------------

-- entrenamiento N:M ejercicio
create table public.incluye (
  entrenamiento_id  bigint not null
                    references public.entrenamiento (id) on delete cascade,
  ejercicio_id      bigint not null
                    references public.ejercicio (id) on delete restrict,
  orden             smallint not null check (orden >= 1),
  duracion_min      smallint not null check (duracion_min > 0),
  repeticiones      smallint not null default 1 check (repeticiones >= 1),
  primary key (entrenamiento_id, ejercicio_id),
  unique (entrenamiento_id, orden)                   -- no puede haber dos ejercicios en el mismo puesto
);

-- equipo N:M partido (en cada partido participan 2 equipos)
create table public.disputa (
  partido_id  bigint not null
              references public.partido (id) on delete cascade,
  equipo_id   bigint not null
              references public.equipo (id) on delete restrict,
  es_local    boolean not null default false,
  puntos      smallint check (puntos >= 0),          -- vacío hasta que se juegue
  primary key (partido_id, equipo_id)
);

-- Como mucho un equipo local por partido.
create unique index disputa_un_local_por_partido
  on public.disputa (partido_id) where es_local;

-- jugador N:M partido
create table public.estadistica (
  jugador_id     bigint not null
                 references public.jugador (id) on delete cascade,
  partido_id     bigint not null
                 references public.partido (id) on delete cascade,
  minutos        smallint not null default 0 check (minutos between 0 and 60),
  tl_anotados    smallint not null default 0 check (tl_anotados >= 0),
  tl_intentados  smallint not null default 0 check (tl_intentados >= tl_anotados),
  t2_anotados    smallint not null default 0 check (t2_anotados >= 0),
  t2_intentados  smallint not null default 0 check (t2_intentados >= t2_anotados),
  t3_anotados    smallint not null default 0 check (t3_anotados >= 0),
  t3_intentados  smallint not null default 0 check (t3_intentados >= t3_anotados),
  rebotes        smallint not null default 0 check (rebotes >= 0),
  asistencias    smallint not null default 0 check (asistencias >= 0),
  robos          smallint not null default 0 check (robos >= 0),
  tapones        smallint not null default 0 check (tapones >= 0),
  perdidas       smallint not null default 0 check (perdidas >= 0),
  faltas         smallint not null default 0 check (faltas between 0 and 6),
  primary key (jugador_id, partido_id)
  -- "puntos" = tl_anotados + 2*t2_anotados + 3*t3_anotados  -> derivado (JS)
  -- "% de tiro" = anotados / intentados                     -> derivado (JS)
);

-- ---------------------------------------------------------------------
-- ÍNDICES en claves foráneas
-- PostgreSQL no los crea solo; aceleran los filtros por club, jugador, etc.
-- (Las columnas que ya empiezan una clave primaria o unique no lo necesitan.)
-- ---------------------------------------------------------------------
create index jugador_equipo_idx            on public.jugador (equipo_id);
create index cuerpo_tecnico_equipo_idx     on public.cuerpo_tecnico (equipo_id);
create index entrenamiento_equipo_idx      on public.entrenamiento (equipo_id);
create index lesion_jugador_idx            on public.lesion (jugador_id);
create index asistencia_entrenamiento_idx  on public.asistencia (entrenamiento_id);
create index incluye_ejercicio_idx         on public.incluye (ejercicio_id);
create index disputa_equipo_idx            on public.disputa (equipo_id);
create index estadistica_partido_idx       on public.estadistica (partido_id);

commit;
