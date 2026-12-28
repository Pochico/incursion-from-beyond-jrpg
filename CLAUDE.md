# CLAUDE.md — Incursion From Beyond

Contexto para Claude (Claude Code en local o en la nube). Léelo entero antes de
trabajar. **Mantenlo al día**: no se puede subir nada al repositorio sin
actualizarlo (ver «Regla de contexto antes de subir»).

## Qué es

JRPG híbrido con novela visual y dungeon crawler, ambientado en un Leganés
cotidiano y ligeramente futurista atravesado por entidades de cinco naturalezas
(biológica, mecánica, digital, psíquica y ARQ/mística). Referencias: *Persona*,
*Shin Megami Tensei*, *Digimon*, cyberpunk; exploración tipo *Dragon Ruins*.
Protagonista: **Ren**. Capítulo 1 jugable, mundo libre por ubicaciones, combate
por turnos, móvil (las «terminales» son los ordenadores de las mazmorras), relaciones, mapa 3D de la ciudad y modo
mazmorra en la grieta de Colinas. **No hay ninguna torre** (ni en el mapa ni en
los diálogos): el usuario la quitó; no la vuelvas a meter.

El **README.md** describe con detalle todo lo jugable, las herramientas y la
estructura: es la referencia de «qué hay». Este archivo es la de «cómo
trabajar».

## Motor y entorno

- **Godot 4.7** estable (versión estándar, sin .NET). `config/features` = 4.7, renderizador **GL Compatibility**.
- Ventana base 1920×1080, `stretch canvas_items` + `aspect expand`: las interfaces se maquetan sobre 1920×1080 con anclajes.
- **GDScript con tipos** e indentación con tabuladores (`.editorconfig`).
- Plugin **Dialogue Manager 4.2** en `addons/dialogue_manager/` (autoload `DialogueManager`). No modificar el addon.
- Autoloads: `App`, `GameState`, `Story`, `SceneRouter`, `Music`, `Sfx`, `DialogueManager`.
- **Música** (`Music`, `src/autoload/music.gd`): `assets/music/world/` (de día, una al azar tras otra), `night/` (franja de noche, en bucle) y `combat/` (mientras se ve un `CombatView`, que se mete en el grupo `Music.COMBAT_GROUP`; una al azar en bucle). Fundido al cambiar. Para añadir canciones basta con dejarlas en su carpeta.
- **Efectos de sonido** (`Sfx`, `src/autoload/sfx.gd`): `Sfx.play("id")`, bus `Efectos`. Suena `assets/sfx/<id>.ogg` (variantes `<id>_2`… al azar) y, si no hay, la receta sintetizada de `src/data/tablas/sfx_db.gd`. Los archivos los genera **`tools/sonido/disenar_sfx.py`** (diseño por capas + packs CC0 de Kenney; procedencia en `assets/sfx/CREDITOS.md`): para cambiar un sonido, se toca su función y se regenera con `--solo <id>`. En combate, cada golpe suena según lo que es (`SfxDB.hit_for`: disparo, corte, cañonazo…), no por naturaleza. El móvil tiene sus sonidos (`movil_*`, cristalinos). Gusto del usuario: golpes secos y físicos (nada «viscoso»), disparos que suenen a disparo, móvil cristalino y tecnológico. Solo sonidos con licencia libre (CC0 o similar).
- Acciones de entrada propias en `project.godot`: `open_map` (M), `open_phone` (T).
- El usuario trabaja en **macOS** (atajos con Cmd: ejecutar proyecto Cmd+B, escena actual Cmd+R).

## Idioma y tono

- **Todo en español de España**: interfaz, diálogos, comentarios, documentación, mensajes de commit y respuestas al usuario.
- Textos del juego: naturales, coloquiales cuando toca, sin anglicismos innecesarios.
- En narración, «: » se escribe «\: » o Dialogue Manager lo toma por un personaje hablando. `ConversationView.play` pone `Story.speaker` (para `{{Story.speaker}}` en general.dialogue).
- **Estilo de los diálogos (el del usuario)**: frases cortas y reacciones reales («¿Y eso? ¿Ha pasado algo?») antes que remates ingeniosos; jerga de barrio («loco», «socio», «my brodel», «No me jodas», «echa el freno magdaleno», «Obvio»); sin detalles de más. Lo que el usuario escribe en el editor web (`dia8_despertar`, `dia8_clase`, `dia8_camas`) es la referencia: no lo reescribas.
- **Ren solo habla de lo que sabe** (decisión del usuario): ni Ren ni las opciones mencionan algo que todavía no le han contado o no ha visto (la banda de Akane, el salón de uñas de Rika, una canción que no ha oído…). Lo que se cuenta en una escena o en una rama pone un indicador (`akane_banda`, `akane_oida_tocar`, `akane_cancion`, `rika_salon`…) y lo que lo da por sabido va con `[if Story.flag("…") /]` o en la regla `# cuando:`; si una pregunta se queda sin opciones, añade una que no lo presuponga.
- **Sitios por su nombre de verdad**: `parque` es **Bowls** (no hay «Ribera» ni río); la residencia del abuelo de Shiori está al lado de Bowls. Los nombres que se ven salen de `mapa3d.json` (`names`), no de `LocationDB`.
- **Sin presagios ni misterio inventado** (decisión del usuario): en el mundo real no hay señales, interferencias, luces que parpadean, voces en los cascos, máquinas que escriben solas, sueños raros ni pisos de más. Lo único que anuncia a un monstruo es que aparece (pum, monstruo). Las criaturas no sueltan frases enigmáticas («aquí oyen», «las luces rojas nos obligan») ni lore: son lo que son (las de la grieta, máquinas de un mundo de máquinas). Del trasfondo solo vale lo que da el guion del usuario (un dios que va arrasando dimensiones y sus habitantes huyen de unas a otras); lo demás lo mete el usuario. Las leyendas de Shiori son solo leyendas.
- **Retratos** en `assets/characters/<id>.png` (recortados, fondo transparente) y en `CharacterDB`: `portrait`, `face` (cuadrado de la cara, para miniaturas) y `scene.height`. Tienen retrato también la profesora, el dependiente del Pidl (`dependiente_pidl`, en el `cast` del Pidl), Wez, Delta, Kaito, Emi y los extras salvo Sora.
- **Nombres** de personajes y secundarios: japoneses (Haruto, el abuelo Tetsuo, Mio, Natsuki, la señora Fumiko…), aunque la ciudad y los sitios son de Leganés.
- **Indicadores con valor**: `Story.flag` es verdad para `true`, números ≠ 0 y textos no vacíos (Bonds guarda ids: `celoso_kenji` = "yuna"; `Story.flag_name(id)` da el nombre). Contadores en diálogos: `$> Story.add("haruto_disfrute", 2)` e `if Story.count("haruto_disfrute") >= 4`; `Story.clear_flag`, `Story.partner_name`. Variantes al azar con `%` (respuestas del móvil `<id>_movil_plan`); las de una línea, con espacio: `% Rika: ...`. Escenas de confianza `<id>_confianza_1/2/3` (segunda charla del día y umbral de afecto; ver «Escenas de confianza» en `personajes_y_relaciones.md`).
- **Números y accesibilidad**: presentado ≠ tener el número (`Acquaintance`: «amigo» = tiene su número; Relaciones lista a los conocidos, Contactos solo a los amigos). El número se pide y lo pueden negar (`access.numero` de la ficha, con algo de azar por partida). Fichas: `identity.fidelity` (fiel | normal | infiel) y `access` (`numero`, `pareja`). Escenas de líos: `<id>_cita_lio`, `<id>_hablar_cuernos`, `<id>_hablar_pillado_lio`.
- **Líneas con estilo**: las líneas de los demás pueden llevar estilo (`Kenji: Pues vale. [#cortante]`, `[#bromista, #alude=rika]`): los presentes con ficha reaccionan hacia quien habla (`Social.on_line`). Peleas entre ellos: `flag pelea_<id>` (= el otro), `Story.feud_of(id)`, respuesta `"pelea"` a los planes de Ren. Los días guardados (`fase_dia:*`, días de planes…) cuentan desde `GameState.start_date`; si un dato nuevo guarda un día, añádelo a `_migrate_v1`.
- **Partidas de prueba**: `src/data/contenido/partidas_prueba/*.json` (una partida guardada con `titulo`); el título muestra un botón por cada una. Se generan con escenas de `tests/partidas_prueba/` que montan el estado con las funciones del juego (`set_phase` en su día, `grant_xp`...): si cambia `GameState`, regéneralas. *Recorrido de tutoriales* usa `TutorialTour.setup`.
- **Ayudas**: texto nuevo que el jugador tenga que aprender → una ficha en `TutorialDB` con su condición en `Tutorial` (ver «Tutorial» en `docs/arquitectura.md`). Las fichas, frases claras y neutras, sin voz de personaje.
- **Extras** (`LifeDB.EXTRAS`, `extra` en CharacterDB: Daichi, Nanami, Sora, Takumi, Hana): van a los planes de los demás y Ren se los encuentra si va al sitio (`<id>_encuentro` / `_encuentro_otra` en su `.dialogue`), pero **no se les habla directamente** (decisión del usuario). Kaito y Emi no son extras: se les habla y tienen ficha completa.
- **Clases**: Ren, Rika, Shiori, Kaito y Emi son de 2.º B; Kenji y Yuna, de 2.º A. Solo coinciden en Matemáticas II (juntan las clases); en el resto, Kenji y Yuna se asoman desde el pasillo. Después de clase (mediodía de días lectivos) los de 2.º B se quedan en el instituto (`School.staying`).
- **Variedad**: los momentos que se repiten llevan muchas variantes `%` en el archivo de cada personaje, con su voz; al añadir un personaje con móvil, dale `<id>_movil` con 5 variantes o más (hay prueba).
- **Traducciones**: el español es la clave. Diálogos e interfaz se traducen solos (`.github/workflows/traducir.yml` + `tools/traduccion/traducir.py`, con Haiku 5.5 por coste y subida a otro modelo solo de lo que falle; secreto `ANTHROPIC_API_KEY`) a `src/data/traducciones/<idioma>.po`. Texto nuevo de interfaz que se dibuje o se componga: `Idioma.t(...)` / `Idioma.f(formato, valores)`, con frases enteras (sin plurales pegados tipo «carga%s»). Detalle en `docs/arquitectura.md` («Idiomas y traducciones»).
- **Móvil y terminales**: en la interfaz el teléfono de Ren es «Móvil»; «terminal» es solo un ordenador de las mazmorras (puntos de guardado, consolas). No los mezcles.
- **Desamor** (decisión del usuario): nadie se rinde ni acepta que le dejen sin más por defecto. Cada personaje tiene su carácter en el desamor (`citas.desamor`: dependiente, tóxico, agresivo, frío u orgulloso, según el ánimo) y sus escenas lo leen con `Story.heartbreak(id)`. Al escribir una ruptura, unos cuernos o un ex, ramifica por carácter y no pongas solo «Vale, lo entiendo». Detalle en «Desamor y despecho» de `personajes_y_relaciones.md`. Igual con los celos al ver ligar (`citas.celos`, `Story.jealousy_*`; Akane territorial, Yuna yandere ligera; «Ligar delante de su pareja»). Si añades lógica de relaciones, apunta lo que pasa en la `Bitacora` con frases sencillas en español. **Sin orientación** (decisión del usuario): cualquiera puede gustarle a cualquiera; no vuelvas a meter `attracted_to` ni filtros por género. En frases genéricas que valen para cualquiera, concuerda con `Story.g(id, "roja", "rojo")` / `Story.speaker_g(...)`. Tejos: «Tirarse los tejos» en `personajes_y_relaciones.md`.
- **Dónde está cada uno**: lo dice `Schedule` (agenda semanal desde la rutina de `ScheduleDB`; manda un plan con Ren o con otros, luego la clase, luego la rutina). Nadie puede estar en dos sitios a la vez (decisión del usuario): no metas a nadie en el `cast` de un sitio a mano; cambia su rutina.
- **Ren**: perdió a su padre hace tiempo y lo está superando. Es alegre, bromista y algo sarcástico; el padre sale poco y con cariño (la foto de la entrada, la gorra del Lega), sin dramatizar. Los demás **no** le tratan de ermitaño ni insisten en «sacarle de casa».

## Dónde va cada cosa

**Antes de tocar código, lee `docs/arquitectura.md`**: capas, quién llama a
quién, el paso del tiempo, las partes de cada pantalla, las pruebas y el detalle
técnico de cada sistema (antes estaba en esta tabla). Si cambias algo de eso,
actualízalo allí.

| Carpeta | Contenido | Reglas |
|---|---|---|
| `src/autoload/` | `App`, `GameState` (estado; guardado en 4 ranuras `user://partida_<n>.json`, la en uso es `save_slot`), `Story` (lo que ven los diálogos), `SceneRouter`, `Music`, `Sfx` (efectos de sonido) | El estado global, solo en `GameState`. Las pruebas guardan en la ranura 99 y la borran. |
| `src/systems/` | Lógica sin interfaz: `Social`, `Romance`, `Lies`, `Invites`, `Acquaintance`, `StoryBeats`, `Training`, `Pressure`, `RelationEvents`, `Bonds`, `NpcLife` (planes de los demás sin Ren, gente que Ren no conoce, peleas, encuentros al llegar al sitio de un plan; datos en `LifeDB`), `Fidelity` (fiel/normal/infiel y líos), `Tagalong` (Kenji trae a Yuna a los planes hasta que es del grupo), `Heartbreak` (desamor y despecho: cómo se lo toma cada uno según `citas.desamor` de su ficha y su ánimo; datos en `HeartbreakDB`), `Jealousy` (celos al ver ligar a su pareja, liga Ren o cualquiera, según `citas.celos`; datos en `JealousyDB`), `Flirting` (se tiran los tejos por su cuenta, a Ren y entre ellos, según atracción, atrevimiento, fidelidad, ánimo y quién está delante; datos en `FlirtDB`), `Anecdotes` (lo que pasa en las quedadas sin Ren se lo cuentan a veces por el móvil, con varias piezas de `anecdotas.dialogue`, y Ren puede contestar; datos en `AnecdoteDB`), `Bitacora` (registro legible de lo que pasa entre personajes, en la Salida al jugar desde el editor: `Bitacora.nota("Área", "Frase")`), `Schedule` (dónde está cada uno en cada franja: plan, salida, clase o su rutina de la semana de `ScheduleDB`; nadie en dos sitios), `Battle`, `Capture`, `Bestiary` (lo que se sabe de cada criatura), `Team` (criaturas en el equipo, quién lucha y negativas), `Merchants`, `RiftCall`, `DayCycle` (paso del tiempo), `StoryRules` (selector de conversaciones), `School` (clases de lunes a viernes por la mañana: escena de la profesora y pasa la franja), `Quests` (lo que lista la app Misiones: misiones y planes de hoy; y la Agenda de 7 días), `Idioma` (idioma y traducción de textos dibujados o compuestos), `Ajustes` (opciones: volumen, visualización, velocidad del texto, temblores, vibración, pantalla completa, ayudas, idioma; las enseñan Opciones del título y el móvil), `Tutorial` (fichas de ayuda la primera vez que pasa algo, una cada vez; textos en `TutorialDB`; ficha `TutorialCard` y guiado del primer combate y la primera mazmorra con `CoachLine`; Móvil → Guía), `TutorialTour` (recorrido de tutoriales: «Tutorial» del menú de inicio y partida de prueba; lecciones con «Siguiente lección» [N]), `DialogueEdit` (editar el texto de una línea de diálogo o de una ficha sobre la marcha, solo en pruebas; ventana `TextEditPopup`; guarda en el archivo desde Godot o en `main` por la API de GitHub desde la APK/web) | Devuelven datos o eventos; la vista los anima. Nada de interfaz aquí. |
| `src/data/` | `tablas/` (las `*_db.gd`: balance **provisional**, centralizado aquí; `ChapterDB` es la puerta de entrada del guion), `capitulo1/` (pasos, planes, sucesos y mensajes del capítulo 1, que expone `ChapterDB`) y `contenido/` (fichas `personajes/<id>.json`, `mazmorras/*.json`, `mapa3d.json`, `partidas_prueba/*.json`) | Datos, no lógica de juego. Los editores web leen y guardan en estas rutas. |
| `src/dialogue/` | `.dialogue`: uno por personaje (las clases, en `profesora`) + `general` + `mazmorra` + `anecdotas` (lo que le cuentan a Ren de las quedadas sin él) + la historia del capítulo 1 en `capitulo1_*.dialogue` (`semana1` (días 1–7), `semana2` (días 8–14), `incursiones` (incursiones y lo que no tiene día fijo), `grieta`, `entreno`, `amistad`) | Cada conversación con su regla `# cuando:`. Todo texto que diga un personaje va aquí, no en código. Nombres: lo que tiene día fijo, `diaN_<qué>` con el día real (1–14), también los planes y pasos; ver «Nombres de la historia» en `docs/arquitectura.md`. |
| `src/screens/` | `titulo`, `mundo` (con sus partes `mundo_*.gd`), `mazmorra` (con `mazmorra_*.gd`), `combate`, `conversacion`, `movil`, `mapa` | En `mundo`, fondo, objetos y personajes van en `Backdrop`; se muestran u ocultan con `_fade_room` / `_fade_cast`, nunca tocando `modulate` a mano. |
| `src/ui/` | `UIStyle` (paleta, fuentes, dibujo), `UIIcons`, `components/`, `shaders/` | Reutilizar componentes y `UIStyle` antes de crear estilos nuevos. |
| `src/dungeon/` | Motor 3D de las mazmorras (mapa, construcción, exploración, texturas, modelos; al aire libre: cielo, techo abierto, altura de muros, barandillas, ventanas con cristal, mapas en alto, cielo solo en algunas plantas (la grieta acaba en un mirador exterior), niebla baja y decorados con `DecorKit`, cuyo kit low poly está en `tablas/decor_db.gd`, más los megalitos de fondo `assets/models/scenery/*.glb`) | Compartido por el juego y el editor de mazmorras. |
| `src/map3d/`, `src/rooms/` | Mapa 3D de Leganés; escenas `layout` de cada lugar | Datos OSM en `assets/map/` (ODbL, mantener el crédito). |
| `src/tools/` | Herramientas en Godot: `texture_studio`, `editor_relieve`, `editor_mapa` y `editor_mazmorras` (en su rama) | Se abren con F6 o desde el menú de inicio (solo desde el editor). |
| `tests/` | Pruebas sin ventana (`tests/ejecutar.sh`), paridad del editor y generadores de partidas de prueba | Ver «Cómo probar los cambios». |
| `tools/` | Scripts externos (Python, Node, git…; `traduccion/`: traducción automática; `sonido/`: diseño de los efectos) | Tiene `.gdignore`. No poner escenas aquí. |
| `assets/` | Por tipo y con nombres en inglés: `characters/`, `enemies/`, `backgrounds/`, `poses/<lugar>/`, `props/`, `items/`, `phone/`, `dungeon/` (puertas y consolas), `models/{enemies,items}/`, `dungeon/skies/` (cielos panorámicos 2:1 de las mazmorras al aire libre), `textures/<tema>/`, `music/{world,night,combat}/`, `sfx/` (efectos `<id>.ogg` y variantes `<id>_2`…; sin archivo, se sintetiza), `fonts/`, `map/` | Medidas de texturas en `src/data/tablas/texture_formats.gd`. Nombres de carpeta en inglés; los de los archivos, como están (ids del juego). |
| `docs/` | Diseño, arquitectura, referencias de UI, capturas, portada de Pages | Tiene `.gdignore`. |

## Documentos de diseño (`docs/diseno/`)

Léelos antes de tocar su área. Distinguen lo **[DEFINIDO]** de las propuestas y
lo **[PENDIENTE]**: no conviertas valores tentativos ni ideas abiertas en reglas
definitivas sin preguntar.

| Documento | Cuándo leerlo |
|---|---|
| `../arquitectura.md` (`docs/arquitectura.md`) | **Siempre antes de tocar código**: capas, sistemas, pantallas, pruebas, combate, editor de escenas. |
| `sistema_de_naturalezas_y_asimilacion_parte_1.md` | Naturalezas, subtipos, asimilación, compatibilidad de efectos. |
| `habilidades_1.md` | Habilidades, fórmulas de nivel 1–60, `SkillDB`. Cita `inicio_y_progresion_de_la_historia.md`, que **no está en el repo**. |
| `habilidades_tiers.md` | Las 32 habilidades por tipo (PSY, ARQ, BIO, CYBER, MECH) con tier 1–5, escalado por nivel, límites de acumulación y pruebas obligatorias. Efectos sincronizados con la tabla del usuario; números pendientes de prueba de combate. |
| `capitulo_1_hoja_de_ruta.md` | **Plan del capítulo 1** (roadmap del usuario): arco, calendario, fases de trabajo con lo que hay y lo que falta, arquitectura prevista (sucesos de guion, desbloqueos, grupo de 4, entrenamiento semanal, tienda, captura) y decisiones abiertas. Léelo antes de tocar historia o progresión, y marca lo que se haga. |
| `demo.md` | Propuesta de demo de unos 30 minutos (cuatro actos: día 8, tarde libre, incursión 1, grieta), lo que falta y decisiones abiertas. Nada montado aún. |
| `experiencia_y_niveles.md` | Progresión: curva de EXP, EXP por combate y exploración, crecimiento de atributos y nivel de las criaturas por zona (`ProgressionDB`, `GameState.levels`). Casi todo es [PROPUESTA] con valores provisionales. |
| `personajes_y_relaciones.md` | Fichas, relaciones, ánimo, cansancio, reglas `# cuando:` de los diálogos. |
| `Diseno_Dungeon_Crawler_Godot.md` | Mazmorras: movimiento por casillas, bordes, puertas, texturas, editor. |

Referencias visuales de interfaz en `docs/ui/referencias/` (combate, mapa,
conversación, estado, escenario, móvil…). La estética: grafito oscuro, lima
`#c6f432`, violeta `#9b5cf0`, cursivas, paralelogramos «/», marcas «///» y
líneas finas con quiebro (ver «Guía de estilo» del README).

El usuario guarda material de referencia local en `/context/` y `/refs/`
(ignorados por git): si te lo pasa, no lo subas.

## Herramientas en ramas y publicación (móvil, sin Godot ni PC)

- Cada herramienta con versión web vive **sola** en su rama:
  `herramientas/editor-dialogos` (`docs/editor-dialogos/`),
  `herramientas/editor-mazmorras` (`src/tools/editor_mazmorras/`) y
  `herramientas/captura-movimiento` (`tools/captura-movimiento/`). En `main`
  esas carpetas están en `.gitignore`.
- **Captura de movimiento** (`tools/captura-movimiento/`): app web en
  TypeScript + React + three.js + MediaPipe Holistic, basada en
  [MotionBridge](https://github.com/adonisglobal/motionbridge) (MIT: conservar
  `LICENSE` y `THIRD_PARTY_NOTICES.md`). Vídeo del móvil (grabar o galería) →
  esqueleto 3D → modelo `.glb`/`.fbx` con su esqueleto o con **rig automático**
  (`src/character3d/autorig.ts`: esqueleto estimado por la forma, pesos por
  distancia a los huesos, articulaciones editables en el modo «Esqueleto» de
  `src/ui3d/CharacterPreview3D.tsx`; modo «Pintar»: pincel de zonas del
  cuerpo sobre la malla, `src/character3d/paint.ts`, `AutoRigSource.paint`,
  articulaciones en las fronteras entre zonas con `jointsFromPaint` y pesos por
  zona con degradado `paintedSkinWeights`; modo «Probar»: tirar de una parte
  con fuerza que decae hacia el centro, `src/character3d/pull.ts`) → GLB
  animado para Godot. Solo el espacio
  3D de MotionBridge (`src/app/Workspace.tsx`). Detección con MediaPipe Pose
  *heavy* (`pose_landmarker_heavy.task`, GPU con vuelta a CPU; no Holistic) y
  correcciones propias: frente/espaldas e izquierda/derecha antes de suavizar
  (`src/motion3d/facing.ts`), rodillas y brazos que no atraviesan el cuerpo
  (`constrainBody` en `solver.ts`) y giro del tronco suavizado al final sin
  retraso (`smooth.ts`). En local: `npm ci
  --ignore-scripts`, `npm run setup:assets`, `npm test`, `npm run dev`
  (`node_modules`, `dist` y el modelo no se suben; `EXCLUIR` en `lista.sh`).
  Dependencias revisadas (`npm audit` limpio, todo del registro de npm con
  integridad): si se añaden, revisarlas igual y no ejecutar scripts de
  instalación. La publicación la compila con Node 24 y pasa sus pruebas.
- **No se tocan en `main`**. Para tenerlas en local: `tools/herramientas/traer.sh`
  (no pisa cambios locales sin `--forzar`). Para subir cambios hechos en local:
  `tools/herramientas/llevar.sh <herramienta> "mensaje"` (commit y push a su
  rama desde una copia aparte; la rama no tiene CLAUDE.md: si el cambio afecta
  al contexto, actualiza este archivo en `main`). Lista en `tools/herramientas/lista.sh`.
- **Publicación** (`.github/workflows/publicar.yml`, al subir a `main` o, con
  `avisar.yml` de cada rama, al subir a una herramienta): junta cada
  herramienta con el código y los datos de `main`, regenera las miniaturas de
  las caras, exporta el editor de mazmorras a web con Godot 4.7 (preset
  `tools/herramientas/editor_mazmorras_web.cfg`, escena principal cambiada solo
  en la nube, ETC2/ASTC) y publica en GitHub Pages: `/` (portada
  `docs/index.html` y el resto de `docs/` de main), `/editor-dialogos/`,
  `/editor-mazmorras/`. Un trabajo aparte pasa la prueba de paridad (avisa, no
  frena). Requiere Pages con *Source: GitHub Actions*.
- **Datos**: los editores web leen y guardan directamente en `main` con la API
  de GitHub (un commit por guardado, con `[contexto-ok]`; mismo token en el
  navegador para los dos: `localStorage` «editor-dialogos:token»). El editor de
  mazmorras web usa `GithubStore` (`src/tools/editor_mazmorras/github_store.gd`
  en su rama): sin Estudio de texturas ni relieve; con barra táctil (Borrar =
  clic derecho, Mover plano, zoom, Deshacer) y cruceta al probar.
- Antes de trabajar en `main`, `git pull`: los guardados desde el móvil son commits en `main`.
- **Carpeta de modelos** (releases `modelos-enemigos`, `-objetos`, `-personajes`, `-escenarios`, `-otros`; `tools/modelos/carpeta.py`): desde la nube no se pueden adjuntar archivos por la API. Se crea una rama `subir-modelos/<algo>` desde `main` con los `.glb` en `subir/` y su nombre final (`enemigo-<naturaleza>-<nombre>.glb`…) y se empuja (`git push origin subir-modelos/<algo>`, permitido sin preguntar en `.claude/settings.json` a petición del usuario); la acción `modelos_subir.yml` los adjunta, ordena la carpeta y borra la rama. Nunca los subas a `main`.

## Exportar (APK y web) y rama `pruebas-movil`

- Godot no exporta el archivo original de un recurso importado: los `.dialogue`
  viajarían solo compilados, sin las reglas `# cuando:`. El complemento
  `addons/incursion_export` (activado en `project.godot`) añade su texto al
  paquete. No lo quites o, en una versión exportada, no saldrá ninguna
  conversación del selector.
- La rama **`pruebas-movil`** tiene lo necesario para móvil: cruceta táctil en
  la mazmorra (`App.is_touch()`), «atrás» de Android = Esc, orientación
  horizontal, ETC2/ASTC y `export_presets.cfg` (Android arm64 sin Gradle y Web
  sin hilos, con aviso de «gira el móvil»; los dos con la característica
  `pruebas`, que activa lo de probar: `App.pruebas()`, botón Editar de `DialogueEdit`,
  partidas de prueba del título y app «Mapa nuevo»; y «Web público», igual que «Web»
  pero **sin** `pruebas`: el juego para jugadores). Firma por variables de entorno
  (`GODOT_ANDROID_KEYSTORE_RELEASE_*`), nunca claves en el repo.
- **El juego web no está en el repositorio**: lo exporta la
  publicación (`publicar.yml`, desde la rama `pruebas-movil` con `main` fusionado en
  el momento) en `/pruebas/web/` (preset «Web») y en `/jugar/web/` (preset «Web
  público», para los amigos del usuario; página `docs/jugar/index.html`) de Pages
  en cada publicación. Salió del repositorio el 2 de
  diciembre de 2026 (pesaba ~85 MB por exportación) y también del historial
  (`tools/git/limpiar_historial.sh`, ya hecho): **no vuelvas a subir
  `docs/pruebas/web/`**. Página: `docs/pruebas/index.html`.
- **La APK no se sube al repositorio** (ni a la rama ni a `main`): se genera y
  se le pasa al usuario directamente (el usuario pidió borrar del historial la
  que se subió). **Para generarla: `tools/apk/generar.sh [destino.apk] [--subir-rama]`**:
  fusiona `main` en `pruebas-movil` en una copia aparte (los conflictos de `.import`
  los resuelve con la versión de main y reimporta), exporta, comprueba firma,
  diálogos y partidas de prueba. Necesita `GODOT`, `APKSIGNER` (o en el PATH) y
  las variables de firma; en la nube, el almacén de depuración del scratchpad.
- En la nube no hay SDK de Android de Google: basta un SDK mínimo con `adb`,
  `apksigner` y `zipalign` de apt (`platform-tools/`, `build-tools/35.0.0/`)
  y las plantillas de 4.7 en `~/.local/share/godot/export_templates/4.7.stable/`.

## Cómo probar los cambios

- **En la nube (Linux)**: descarga Godot 4.7 si no está (`https://github.com/godotengine/godot/releases/download/4.7-stable/Godot_v4.7-stable_linux.x86_64.zip`) en el scratchpad, no en el repo.
  - `godot --headless --import` (dos veces si hay recursos nuevos: la primera puede dar errores de fuentes que desaparecen).
  - `godot --headless --quit-after 200` para ver errores de arranque.
  - Para ver la interfaz: `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 -s <script>.gd`, con un `SceneTree` que cargue la escena, simule entrada (`Input.parse_input_event`) y guarde capturas (`root.get_texture().get_image().save_png`). Revisa las capturas antes de dar algo por bueno.
- **Todo de una vez: `tools/comprobar.sh`** (importar, arrancar sin errores, pruebas y,
  si está el editor en local, paridad). Úsalo antes de dar un cambio por bueno.
- **¿Qué se ha subido?** `tools/git/novedades.sh ["desde"] [rama]` (por defecto, las
  últimas 24 horas en `main`): commits con fecha, hora y autor, los guardados de
  los editores web resumidos y las carpetas tocadas.
- **Pruebas**: `GODOT=/ruta/a/godot tests/ejecutar.sh` (o con un filtro:
  `tests/ejecutar.sh bonds`) tiene que acabar en «fallan: 0» y sin `SCRIPT ERROR`.
  Si tocas un sistema o una pantalla, añade o ajusta su prueba en
  `tests/sistemas/` (ver «Pruebas» en `docs/arquitectura.md`). Si tocas el
  selector de `Story`, pasa también la paridad: `tools/editor_dialogos/paridad.sh 1000`
  («diferencias: 0»).
- No dejes archivos de prueba en el repo (texturas de prueba, partidas, capturas sueltas). Las capturas para el README van en `docs/capturas/` en `.webp`.
- Si un cambio afecta a lo jugable o a una herramienta, actualiza también el **README**.

## Git

- Rama principal `main`. Mensajes de commit en español, con un resumen y viñetas.
- El usuario también sube desde su Mac: antes de empezar, `git pull` (o `fetch` + rebase) para no trabajar sobre una versión vieja; si hay conflictos, conserva su trabajo.
- Hooks de git versionados en `.githooks/`. **Actívalos una vez en cada copia nueva**:
  ```bash
  git config core.hooksPath .githooks
  ```

### Regla de contexto antes de subir

**No se sube nada al repositorio sin actualizar el contexto con lo último**:
este CLAUDE.md (reglas y mapa corto) o `docs/arquitectura.md` (el detalle
técnico). Un push se bloquea si los commits que se suben cambian archivos y
ninguno modifica uno de los dos. Lo comprueba `tools/git/check_context.sh`, que se ejecuta:

- en Claude Code, con el hook `.claude/hooks/check_context_before_push.sh` (configurado en `.claude/settings.json`, se activa solo);
- en los push manuales, con `.githooks/pre-push` (si se activó `core.hooksPath`).

Qué actualizar: carpetas, sistemas, herramientas o escenas nuevas; cambios de
convenciones, versiones, autoloads o acciones de entrada; documentos de diseño
nuevos; cualquier cosa que una sesión nueva necesite saber para no equivocarse.

Si el cambio de verdad no afecta al contexto (un arreglo puntual, un texto),
añade **`[contexto-ok]`** al mensaje de un commit. No uses `--no-verify` ni
desactives los hooks para saltarte la regla.

## Estado y pendientes (resumen)

Hecho: editor de diálogos web (también móvil), capítulo 1 (empieza el lunes 7 de septiembre de 2026: semana de la vuelta a clase, días 1-7, con el día 1 con guion; Yuna no sale ni la conoce Ren hasta el día 8, el otro día con guion, donde Kenji les presenta; después días 9-11 y fin de semana 12-14 con planes opcionales; los días guardados en partidas de antes se corren 7 al cargar (`_migrate_v1`); Ren también propone planes a quien quiera (*Quedar* / *Proponer plan*); planes opcionales en `ChapterDB.PLANS`: se proponen en persona o por mensaje, se contestan, se juegan al llegar al sitio en su franja y, si dices que sí y no vas, te lo reprochan; el jueves coinciden planes y hay que elegir, con desayuno y cena con Mamá (Mamá no está dibujada en la habitación: sale solo en sus escenas y por el móvil, decisión del usuario); fases `rutina` → `incursion_1` → `reunion` tras la reunión en las Cloacas, y después `incursion_2` … `jefe_1`, ya declaradas pero sin contenido (ver `capitulo_1_hoja_de_ruta.md`); `flag dia_N` en las reglas; `GameState.scene_cast` = presentes en un plan), mundo libre, conversaciones con reglas,
relaciones y ánimo, móvil, combate en grupo con 61 habilidades (las de inicio `bas_*`, ver «3.b» de `habilidades_1.md`; 12 del escuadrón, `esc_*`) (tiers, escalado
por nivel, estados y compatibilidades; todos en nivel 1), criaturas y
recompensas, guardado automático, mapa 3D con luz por franjas, mazmorra de la
grieta (enemigos a la vista, con patrullas que andan y emboscadas por la espalda; muros con grosor, palancas, puertas con tarjeta, ascensor, paredes
secretas, compañeros con comentarios), dos momentos con cada personaje (uno ligero el jueves y otro
más hondo después, `after_plan`, en `capitulo1_amistad.dialogue`),
editores de mazmorras, relieve, mapa y Estudio de texturas.

Pendiente: el resto del capítulo 1, por fases en `docs/diseno/capitulo_1_hoja_de_ruta.md`; controles en Opciones, asimilación y naturalezas
completas, equipo con efecto en combate, fondos y mapas definitivos. El detalle
está en el README («Pendiente»).
