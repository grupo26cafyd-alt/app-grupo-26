# CLAUDE.md — App de gestión de un club de baloncesto (Grupo 26)

## Qué es la app

Aplicación web para gestionar un club de baloncesto, hecha como práctica de la
asignatura **Tecnología en Actividad Física**. Todo el código está en un único
archivo, `index.html`, conectado a una base de datos Supabase.

Pestañas:

- **Acceso** (primera pantalla): iniciar sesión o crear una cuenta con
  correo y contraseña. Cada entrenador solo ve sus propios equipos.
- **Clubes**: elegir qué club propio se está viendo y crear clubes nuevos. El
  resto de pestañas muestran solo los datos del club elegido.
- **Inicio**: resumen con jugadores disponibles y lesionados, balance de
  victorias y derrotas, próximo entrenamiento, último partido, máximos
  anotadores y enfermería.
- **Plantilla**: jugadores con su estado (calculado a partir de las lesiones) y
  ficha con estadísticas partido a partido, totales y medias.
- **Cuerpo técnico**: entrenadores y demás miembros.
- **Entrenamientos**: sesiones con sus ejercicios (duración, orden y
  repeticiones), duración total calculada y pase de asistencia (presente,
  justificada, retraso).
- **Ejercicios**: catálogo reutilizable con dos pestañas, **con balón (en
  pista)** y **físicos (recorridos)** (columna `ejercicio.tipo`: `pista` o
  `fisico`, migración 010); cada ejercicio puede tener un vídeo de YouTube,
  Vimeo o mp4.
  Un ejercicio físico es un recorrido de varias estaciones guardado en
  `ejercicio.recorrido` (jsonb): cada estación con series, trabajo (s),
  repeticiones opcionales y descanso (s), más vueltas y descanso entre
  vueltas. La duración total se calcula en JavaScript.
  Cada ejercicio de pista tiene una pizarra: por defecto un dibujo automático según el
  tipo de ejercicio, que el entrenador puede editar (mover jugadores, añadir
  flechas de movimiento, pase, bote y tiro, conos...). Si la edita, se guarda en
  la columna `ejercicio.pizarra` (jsonb, migración 009); si no, queda `null`.
- **Lesiones**: fecha de alta prevista y fecha de alta real.
- **Partidos**: el club propio contra un rival; el resultado se calcula
  comparando puntos; estadísticas por jugador (minutos, tiros libres, de 2 y de
  3, rebotes, asistencias, robos, tapones, pérdidas y faltas) con puntos y
  porcentajes calculados automáticamente.
- **Equipos**: equipos propios y rivales.

## Miembros del grupo

- Daniel Sambade
- Marcos Piñeiro
- Anton Rivas

## Tecnología

- Página estática: HTML + CSS + JavaScript, **sin compilación** (no hay npm,
  ni bundler, ni framework).
- `supabase-js` cargado desde un **CDN** con una etiqueta `<script>`.
- Publicada en **Cloudflare Pages**.
- Base de datos PostgreSQL en **Supabase**. Los scripts SQL están en
  `supabase/migraciones/` (se ejecutan a mano en el SQL Editor de Supabase).

### Conexión a Supabase

- Organización: `grupo-26` (plan gratuito). Proyecto: `app-grupo-26`,
  región `eu-west-3` (París). Migraciones aplicadas: `001_tablas`, `002_seguridad`,
  `003_equipo_insertar_sin_login`, `004_insertar_sin_login_resto`,
  `005_editar_borrar_sin_login`, `006_login_por_entrenador` (deshecha por la
  `007_deshacer_login_por_entrenador`), `008_volver_login_por_entrenador`,
  `009_pizarra_ejercicio` y `010_ejercicios_fisicos`.
- **Inicio de sesión (desde la 008)**: cada entrenador entra con correo y
  contraseña (Supabase Auth). `equipo`, `partido` y `ejercicio` tienen la
  columna `id_usuario` (dueño, por defecto `auth.uid()`); las demás tablas
  cuelgan de ellas. Cada tabla tiene una sola política, "solo lo mio", para
  `authenticated`: cada uno solo lee, añade, edita y borra lo suyo. Sin
  iniciar sesión (`anon`) no se puede hacer nada. Los datos de ejemplo de
  CB Facultad pertenecen a la cuenta del grupo.
- **Project URL**: `https://pvlwkgoyyxexmxrgmcjh.supabase.co`
- **Publishable key** (pública, se puede poner en `index.html`):
  `sb_publishable_R0QqDANl3NMVP8VNG2vsmQ_ovmsec1n`

```js
const supabase = window.supabase.createClient(
  'https://pvlwkgoyyxexmxrgmcjh.supabase.co',
  'sb_publishable_R0QqDANl3NMVP8VNG2vsmQ_ovmsec1n'
);
```

La **secret key** no se apunta aquí ni se usa nunca: daría acceso total
saltándose las políticas RLS.

## Modelo de datos (resumen)

11 tablas. **Sus nombres no se cambian.** Nombres en español, en minúsculas y
sin tildes. Diagrama entidad-relación: `docs/modelo-er.png`. Las claves
primarias se llaman `id_<tabla>` (p. ej. `id_jugador`) y las foráneas igual
que la clave a la que apuntan.

Entidades (8):

| Tabla            | Qué guarda                                         | Depende de                 |
|------------------|----------------------------------------------------|----------------------------|
| `equipo`         | Clubes propios (`tipo = 'propio'`) y rivales       | —                          |
| `jugador`        | Jugadores de un equipo                             | `equipo`                   |
| `cuerpo_tecnico` | Entrenadores y demás miembros de un equipo         | `equipo`                   |
| `entrenamiento`  | Sesiones de entrenamiento de un equipo             | `equipo`                   |
| `ejercicio`      | Catálogo reutilizable de ejercicios (+ vídeo)      | —                          |
| `lesion`         | Lesiones de un jugador (alta prevista y real)      | `jugador`                  |
| `partido`        | Datos del partido (fecha, competición, jornada)    | —                          |
| `asistencia`     | Pase de lista de un jugador en un entrenamiento    | `jugador`, `entrenamiento` |

Correspondencias N:M (3):

| Tabla         | Une                          | Atributos propios                             |
|---------------|------------------------------|-----------------------------------------------|
| `incluye`     | `entrenamiento` ↔ `ejercicio`| orden, duración, repeticiones                 |
| `disputa`     | `equipo` ↔ `partido`         | puntos, local/visitante (`es_local`)          |
| `estadistica` | `jugador` ↔ `partido`        | minutos, tiros, rebotes, asistencias, etc.    |

**Atributos derivados**: NO se guardan en la base de datos, se calculan en el
JavaScript de `index.html`. Por ejemplo: estado del jugador (según lesiones
activas), duración total de un entrenamiento, resultado del partido
(comparando puntos en `disputa`), duración total de un recorrido físico, duración total, puntos y porcentajes de tiro de un jugador,
balance de victorias y derrotas, totales y medias.

## Reglas para trabajar en este proyecto

1. **Explicar cada cambio para principiantes**: qué se ha cambiado, dónde y por
   qué, con palabras sencillas y sin dar nada por sabido.
2. **No cambiar tablas sin aprobación**: nada de crear, borrar ni modificar
   tablas, columnas o políticas en Supabase sin que el grupo lo apruebe antes.
   Si un cambio necesita una columna nueva, se entrega el SQL para que el grupo
   lo ejecute en Supabase.
3. **No usar nunca la secret key de Supabase** (ni la antigua `service_role`).
   En el navegador solo se usa la clave pública (publishable / `anon`); la
   seguridad la ponen las políticas RLS.
4. Cambios pequeños y seguros, solo en `index.html`, publicados con commit y
   push a `main` (salvo que el grupo pida trabajar en otra rama).
5. Los atributos derivados se calculan en JavaScript, no se guardan.
