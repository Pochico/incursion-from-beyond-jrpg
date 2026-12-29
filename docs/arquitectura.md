# Arquitectura de Incursion From Beyond

Mapa del código por capas, quién llama a quién y el detalle técnico de cada
sistema. El `CLAUDE.md` tiene las reglas de trabajo y un mapa corto; aquí va lo
que hay que saber antes de tocar el código. **Mantenlo al día** igual que el
CLAUDE.md (la regla de contexto acepta cambios en cualquiera de los dos).

## Capas

```
 Contenido      src/dialogue/*.dialogue · src/data/ (tablas/, capitulo1/, contenido/) · assets/
     │  lo leen
 Lógica         src/autoload/ (GameState, Story, App, SceneRouter, Music)
                src/systems/  (Social, Romance, Invites, Bonds, NpcLife, Battle, Bestiary, Team, DayCycle, StoryRules…)
     │  la usan (nunca al revés)
 Presentación   src/screens/  (titulo, mundo, mazmorra, combate, conversacion, movil, mapa)
                src/ui/ (estilo y componentes) · src/dungeon/ (motor 3D de mazmorras)
                src/map3d/ (mapa 3D de Leganés) · src/rooms/ (escenas de cada lugar)
 Herramientas   src/tools/ (editores en Godot) · tools/ (scripts externos) · ramas herramientas/*
 Pruebas        tests/ (sin ventana: sistemas, flujos de pantallas, paridad con el editor)
```

Reglas:
- **La lógica no conoce la interfaz.** Los sistemas (`src/systems/`) devuelven
  datos o eventos y las pantallas los animan. Un sistema no abre ventanas, no
  hace fundidos ni muestra avisos.
- **El estado vive en `GameState`** (lo que se guarda) y los sistemas son
  clases estáticas que lo leen y lo cambian.
- **`Story` es la puerta de los diálogos**: lo que un `.dialogue` puede preguntar
  o cambiar (`Story.flag`, `Story.change`…) y el selector de conversaciones. El
  selector en sí (leer las reglas `# cuando:` y puntuarlas) está en
  `StoryRules` (`src/systems/story_rules.gd`); sus constantes siguen en
  `story.gd` porque el editor web las lee de ahí.
- **Las pantallas grandes se parten por temas**: la pantalla es el director
  (escena, modo, fundidos, entrada) y cada tema va en una «parte» (`RefCounted`
  con `world` = la pantalla) en su misma carpeta.

## El paso del tiempo (`DayCycle`)

Todo lo que pasa al cambiar de franja o de día va en `src/systems/day_cycle.gd`,
en orden y sin interfaz; `WorldTime` (`mundo_tiempo.gd`) solo lo anima:

| Función | Qué hace |
|---|---|
| `pass_slot()` | Franja siguiente; plantones (`Invites.check_missed`) y mensajes (`Invites.deliver_due`). Si era de noche, empieza el día sin la mañana. |
| `messages()` | Plantones y mensajes que tocan a esta hora. |
| `wake_up()` | Día nuevo: `GameState.wake_up_next_day` → `Pressure.on_new_day` → `Capture.on_new_day`. Si es un día con guion (`ChapterDB.GUIDED_DAYS`: 1 y 8) pone su paso y devuelve su despertar (`guided`, en vez de `intro`). Devuelve también quién devuelve el capturador, la escena de la mañana (`ChapterDB.MORNINGS`) y si es el día límite de la grieta. |
| `morning_news()` | Ya despierto: `RelationEvents.morning` → `NpcLife.morning` → `Bonds.morning` → `Lies.morning` → `Romance.morning`. Devuelve lo de los demás y si la pareja deja a Ren. |

La mazmorra, al salir, solo avanza la franja (`GameState.advance_slot`): los
mensajes de esa franja los reparte el mundo al volver (`WorldTime.announce_plans`).

En el mundo, `WorldTime.pass_time` enseña la franja nueva con `SlotBanner`
(`src/screens/mundo/slot_banner.gd`: una banda «/// TARDE» que cruza de derecha
a izquierda, ~1,9 s) y `WorldTime.wait` es el botón **Esperar** (tecla P):
fundido corto y franja siguiente (con su plan si empieza ahí); de noche, Ren
vuelve a casa y duerme. Durante un paso de guion no se puede. Los mensajes
nuevos **no** salen como avisos a la derecha: cada mensaje guarda `read`
(los de partidas viejas cuentan como leídos), `GameState.unread(id)` /
`unread_contacts()` / `mark_read(id)` (al abrir el chat) y la señal
`inbox_changed`; el botón *Móvil* de la barra (`HintBar.set_badge`,
`KeyHintButton.badge`) y la app Mensajes llevan el numerito de personas con
mensajes sin leer.

## Pantallas y sus partes

| Pantalla | Archivo | Partes |
|---|---|---|
| Título | `src/screens/titulo/title_screen.gd` | — (botones de las partidas de prueba) |
| Mundo | `src/screens/mundo/world_screen.gd` (`WorldScreen`): escena, HUD, entrada, mapa y viajes, guion y planes, personajes del escenario, comandos de escena | `tiempo` (`WorldTime`), `tiendas` (`WorldShops`: tiendas y capturador), `grieta` (`WorldDungeons`: la grieta de Colinas), `entreno` (`WorldTraining`), `quedadas` (`WorldOutings`: quedar y citas), `incursiones` (`WorldIncursions`: combates y sucesos de guion), `tejos` (`WorldFlirts`: tejos por su cuenta y celos al ver ligar) |
| Mazmorra | `src/screens/mazmorra/dungeon_screen.gd` (`DungeonScreen`): construcción, exploración, combate, registro, dibujo | `cautivo` (`DungeonCaptive`: la criatura capturada y las charlas dentro), `incursion` (`DungeonRun`: salir, guardar, extracción, perder lo ganado) |
| Combate | `src/screens/combate/combat_view.gd` (`CombatView`) | tarjetas, rivales, estados, efectos (mismo directorio). La usan el mundo y la mazmorra. |
| Conversación | `src/screens/conversacion/conversation_view.tscn` (`ConversationView`) | La instancian el mundo y la mazmorra. |
| Móvil | `src/screens/movil/phone_overlay.gd` (`PhoneOverlay`) y `debug_relations.gd`; la app de prueba «Mapa nuevo» emite `test_dungeon_requested` y el mundo abre la mazmorra con `GameState.dungeon_test` (mapa que manda sobre el del sitio; `DungeonRun.exit` lo vacía sin pasar la franja) | — |
| Mapa de viaje | `src/screens/mapa/map_overlay.gd`, `map_view.gd` | — (el mapa 3D está en `src/map3d/`) |

Las partes usan los miembros de su pantalla con `world.` (p. ej.
`world._conversation.play(...)`, `world.mode = WorldScreen.Mode.TALK`). Una
llamada entre partes pasa por la pantalla: `world.tiempo.pass_time()`.

## Pruebas (`tests/`)

- `tests/ejecutar.sh [filtro]` lanza sin ventana `tests/ejecutar.tscn`, que
  ejecuta los métodos `prueba_*` de `tests/sistemas/prueba_*.gd` (extienden
  `Prueba`, `tests/prueba.gd`: `ok`, `igual`, partida nueva antes de cada una).
  Falla si alguna comprobación falla o si Godot escribe un `SCRIPT ERROR`. Guarda
  en una ranura propia (`TEST_SLOT` = 99, `user://partida_99.json`) que borra al
  acabar: las ranuras del jugador no se tocan. Los generadores de partidas de
  prueba también guardan en la 99 y la borran.
- Pruebas de pantallas: `prueba_pantallas` (montar título, mundo, grieta y
  combate) y de flujo (`prueba_mundo_flujo`, `prueba_mazmorra_flujo`): con la
  partida de prueba y un «dedo» (`Prueba.pulsar`) que pulsa aceptar, recorren un
  día, un combate y la primera captura.
- `tests/paridad/` es el lado Godot de la prueba de paridad del editor web
  (`tools/editor_dialogos/paridad.sh`) y `tests/partidas_prueba/` los
  generadores de las partidas de prueba (`src/data/contenido/partidas_prueba/*.json`).
- La publicación las pasa (avisa, no frena).

## Detalle por carpeta

### Lógica sin interfaz: los sistemas

Lógica sin interfaz (`day_cycle.gd` (`DayCycle`): el paso del tiempo y la mañana, ver «El paso del tiempo»; `story_rules.gd` (`StoryRules`): el selector de conversaciones; `battle.gd`, `social.gd`, `event_log.gd`, `romance.gd`: citas, parejas y rupturas, `GameState.partners`; momentos `cita_pide`/`cita`/`deja_a_ren` con `resultado`; ver «Citas y parejas» en `personajes_y_relaciones.md`; `lies.gd`: opciones `[#miente=cita\|ayer\|dia_N]`, testigos que cubren o delatan según afinidad, `GameState.secrets` que se descubren por la mañana; ver «Mentiras y secretos»; `invites.gd`: invitaciones a planes en persona o por mensaje, respuestas sí/no/«ya he quedado» no excluyentes, plantones con reproche por móvil o en persona; flags `por_proponer:`/`plan_si:`/`plan_no:`/`plan_otro:`/`plan_plantado:`/`reproche:` + id del plan; también los planes que propone Ren (`ren_invite`, ids `ren:N` en `GameState.ren_plans`, `ChapterDB.plan` y `all_ids` los incluyen; reproche en persona con `reproach_cue`); ver «Invitaciones a planes»; `acquaintance.gd`: gente que Ren no conoce (`stranger_name` en CharacterDB): desconocido → presentado → amigo en `GameState.acquaintance`; `CharacterDB.display_name` da el nombre genérico; el móvil, los mensajes (`GameState.add_message` los descarta), los planes con `invite` y `Social.person_candidates` filtran a los que no son amigos; cues `<id>_presentacion`/`_charla`/`_amistad`, `Story.introduce`/`befriend`/`is_friend`; `story_beats.gd`: sucesos de guion de `ChapterDB.BEATS` (condiciones fase, `min_day`, `on` talk/plan_end, `alone`, `with`; flag `suceso:<id>`) que reproduce `WorldIncursions.run_beat` (incursión 1 a solas, con `CombatView` `rules.basic_only` y `GameState.level_up`; incursiones 2 y 3 al llegar a un sitio con alguien del grupo, `days_after_phase` con el flag `fase_dia:<fase>` que pone `GameState.set_phase`, `enemies`, escenas `<cue>_aparece`/`_despues`; `Story.incursion_with(n)` = con quién estaba Ren; los planes solo cuentan como presentes a los amigos); `training.gd` (`Training`): entrenar estadísticas con las actividades de `TrainingDB` (fase 5): primera vez = descubrirla sin subir, luego +1 por estadística y semana, solo o «Entrenar juntos» (menú del personaje; el compañero sube lo mismo y gana afecto), flags `entreno_visto:`/`entreno_semana:`, `Story.companion`/`companion_name()` en sus escenas `entreno_<id>[_descubre]`, tecla F en el sitio; `pressure.gd` (`Pressure`): días desde la grieta, flag exclusivo `grieta_etapa_N` cada mañana (para `# cuando:` sin tocar el selector), ánimos por carácter (`TEMPERS`), día límite 7 con `grieta_ultimatum` y flag `grieta_entrar` (también desde «La grieta»); `relation_events.gd`: parejas, rupturas y enfados graves en el `EventLog` con ids fijos `pareja_a_b`/`ruptura_a_b`/`enfado_quien_con` para `sabe`, `flag enfadado_<id>`; `Social.change` lleva `cause` y detecta el enfado; ver «Sucesos de relación»; `fidelity.gd` (`Fidelity`): fiel/normal/infiel y líos, ver «Números, accesibilidad y fidelidad»; `heartbreak.gd` (`Heartbreak`): desamor y despecho, ver «Desamor y despecho»; `jealousy.gd` (`Jealousy`): celos al ver ligar, ver «Ligar delante de su pareja»; `flirting.gd` (`Flirting`): tejos por su cuenta, ver «Tirarse los tejos»; `anecdotes.gd` (`Anecdotes`): lo que le cuentan a Ren de las quedadas sin él, ver «Anécdotas de las quedadas»; `bitacora.gd` (`Bitacora`): registro legible, ver «Depuración en el juego»; `bonds.gd` (`Bonds.morning`, desde `WorldTime.morning_news`): relaciones entre los demás cada noche (rumbo por par en el indicador `rumbo`, chispa, parejas nuevas, celos por Ren `celoso_<id>`, rupturas por_ren/por_otra/celos/desgaste con `Romance.break_up`; solo entre quien se conoce, ver «La vida de los demás sin Ren»), `pareja_nueva:<id>`/`ruptura_nueva:<id>` y cotilleo por el móvil; escenas `<id>_hablar_celoso`/`_pareja_nueva`/`_ruptura_nueva`; ver «Relaciones entre ellos»; `npc_life.gd` (`NpcLife`): planes de los demás sin Ren, gente que Ren no conoce, peleas; ver su sección)

**Reglas:** Devuelven datos/eventos; la vista los anima. No mezclar UI aquí.

### Guardado en ranuras (`GameState`)

- `GameState.SLOTS` (4) ranuras: `save_path(slot)` = `user://partida_<n>.json`;
  `save_slot` es la ranura en uso y a ella va todo `save_game()` (también el
  automático). `load_game(slot)` la cambia. `has_save(slot)`, `any_save()`,
  `latest_slot()` (por fecha de modificación), `slot_summary(slot)` (fecha,
  franja, sitio, fase, nivel de Ren, dinero, cuándo se guardó) y `delete_slot`.
  `_migrate_old_save` pasa la partida de antes (`OLD_SAVE_PATH`,
  `user://partida.json`) a la ranura 1 si está libre.
- **Versión 2** (`SAVE_VERSION`): cada partida guarda su día 1 (`start_date`;
  `day_number()` cuenta desde él), el estado de `NpcLife` (`npc_known`,
  `outings`, `feuds`), los umbrales sorteados (`gates`) y los líos (`affairs`;
  si faltan, vacíos). Las de la versión 1 empezaban el 16 de noviembre, sin la
  semana de la vuelta a clase: `_migrate_v1` les pone `start_date` el 9 de
  noviembre (su día 1 pasa a ser el 8), corre 7 lo que guarda números de día
  (`fase_dia:*`, `plan_dia:*`, `vinculos_dia`, `cita_propuesta:N`, el capturador, las
  capturas, los planes de Ren, los enfados) y 1 las semanas de entreno, hace a
  Yuna amiga y da por conocidos a todos entre ellos. Si un campo nuevo guarda un
  día, añádelo ahí.
- Título (`src/screens/titulo/`): «Nueva partida» y las partidas de prueba eligen
  ranura con `SlotPicker` (`src/ui/components/slot_picker.gd`) y confirman con
  `ConfirmPopup` si ya tiene partida; «Continuar» = `latest_slot()`; «Cargar
  partida» = `SlotPicker` con solo las guardadas. `SlotPicker.describe(slot)` es
  la línea de cada ranura.

### La vida de los demás sin Ren (`NpcLife`)

`src/systems/npc_life.gd`, datos y valores provisionales en
`src/data/tablas/life_db.gd` (`LifeDB`). Diseño en «La vida de los demás sin Ren»
de `personajes_y_relaciones.md`.

- **Quién**: `LifeDB.CAST` (el grupo) + `LifeDB.EXTRAS` (amigos de sus
  amigos: `extra` en `CharacterDB`, `CharacterDB.is_extra`; todos con retrato
  salvo Sora; `Social.person_candidates` los excluye). `GameState.npc_known`
  («a|b» → día) dice quién se conoce (`LifeDB.KNOWN_AT_START`; Yuna solo conoce a
  Kenji y a Hana). `meet(a, b)` los presenta con una primera impresión según
  `affinity` (el `likes_in_people` de uno por los `traits` del otro).
- **Planes**: `today()` los hace la primera vez que se piden en el día
  (`GameState.outings`: `{day, slot, activity, place, who[, fixed]}`; flag
  `salidas_dia`). Entre semana no hay por la mañana; los días con guion, solo de
  noche; nadie está en dos a la vez ni en un plan del guion o de Ren a esa hora
  (`Invites.busy_with`). `LifeDB.FIXED` son los del guion (Yuna con Rika y Shiori
  en la optativa, día 4; `place` vacío = fuera del mapa; no se anulan).
  `Schedule` los usa: quien está en un plan sale en su sitio y no en el suyo. Si Ren queda con alguien a esa hora,
  `Invites.ren_invite` le saca del plan (`leave`).
- **Encuentros** (`encounter(location_id)`, `greeter`, `introducer`,
  `extras_in`, `mark_encountered`; escena en `WorldOutings.meet_outing`, llamada
  desde `WorldScreen._travel` tras los planes y sucesos): al llegar a un sitio con
  un plan de ahora que Ren no ha visto (`o.ren`) y alguien del plan que le conoce
  (`Acquaintance.is_known`, de `PLANNERS`), saluda ese (momento `encuentro`,
  `generico_encuentro` en general) y quien conoce a cada extra se lo presenta
  (`<id>_encuentro` → `Acquaintance.introduce`; luego `<id>_encuentro_otra`).
  `Story.outing` / `outing_name()` y `Story.introducer` / `introducer_name()` para
  los diálogos; `GameState.scene_cast` = los del plan durante la escena. Registro
  `encuentro`. Los extras salen en el sitio (`here_now`) si tienen retrato, sin
  menú ni burbuja (`_spawn_cast`, `_set_cast_interactive`). `Acquaintance.state`:
  un extra empieza desconocido (aunque no tenga `stranger_name`, va con su nombre)
  y nunca pasa de presentado; las anécdotas (`Anecdotes`) sí los nombran.
- **Resolver** (`morning()` → `resolve(o)` de los planes de días anteriores): se
  conocen, hablan (`pick_style` según `traits` y ánimo, `LifeDB.LINE_STYLES` /
  `MOOD_STYLES`; los demás reaccionan con `Social.on_line`), afinidad y diversión
  (`likes` frente a `ACTIVITIES[].likes`), chispa, y tejos
  (`Flirting.offscreen`). Registro `salida` y `se_conocen` en el `EventLog`.
- **Peleas**: `_check_feuds` tras cada plan (resentimiento ≥ `FEUD_RESENTMENT` o
  afecto ≤ `FEUD_AFFECTION`); `GameState.feuds`, flag `pelea_<id>` = el otro,
  registro `pelea` / `paces`. No coinciden en `LocationDB.cast`, no quedan juntos,
  y a un plan de Ren responden `plan_reply() == "pelea"` (`Story.feud_name()`).
  Cada noche se les pasa (`FEUD_COOLDOWN`) y hacen las paces bajo `PEACE_RESENTMENT`.
- **Mensajes**: lo que pasa se cuenta como anécdotas (ver «Anécdotas de las
  quedadas»); `resolve` guarda cada intercambio (`{speaker, style, target,
  reactions}`) para eso.
- **Líneas con estilo**: `ConversationView._line_reactions` lee las etiquetas sin
  «=» de las líneas de los demás (`Kenji: Pues vale. [#cortante, #alude=rika]`) y
  llama a `Social.on_line(quien_habla, estilos, presentes, aludidos)`: cada
  presente con ficha reacciona hacia quien habla según su `reactions.styles`
  (los aludidos del todo; el resto, `OBSERVER_WEIGHT`). `Social._apply` admite
  ahora `to` (antes, siempre Ren).
- **Bonds** usa lo mismo: pares solo entre quien se conoce (también los de
  fuera; los rumbos, solo en el grupo), chispa y parejas, y
  rupturas «por_otra» (`prefers_other`: afecto ≥ `OTHER_AFFECTION` y atracción
  casi como por su pareja).

### Números, accesibilidad y fidelidad (`Acquaintance`, `Fidelity`)

- **Número**: `Acquaintance` sigue con tres estados, pero «amigo» = tiene su
  número. «Relaciones» del móvil lista los conocidos (`Acquaintance.known`);
  Contactos, mensajes y planes, solo los amigos. `ask_number(id)` → `si`/`no`/`ya`:
  `Acquaintance.number_score` (Lies.affinity + ánimo, `LifeDB.NUMBER_MOOD`) contra
  `gate(id, "numero")`; si dice que no, flag `numero_pedido:<id>` = día (no se
  puede volver a pedir hasta mañana) y registro `numero_no`. Cues `<id>_amistad`,
  `<id>_numero_no`, `conocido_numero_ya` (respaldo `conocido_*` en general).
  `WorldScreen._talk_to_acquaintance` hace `befriend` tras la escena si dijo que
  sí. Un presentado sin cue `<id>_charla` (Yuna) habla con sus conversaciones de
  siempre (`short_talk`).
- **Accesibilidad**: `gate(id, kind)` = ficha `access` (`numero`, `pareja`;
  `LifeDB.DEFAULT_ACCESS`) ± `GATE_JITTER`, sorteado la primera vez y guardado en
  `GameState.gates`. `pareja` se suma a `Romance.ACCEPT_SCORE`, a
  `Romance.PARTNER_MIN` y a `Bonds.COUPLE_MIN`.
- **Fidelidad** (`src/systems/fidelity.gd`): `identity.fidelity` = fiel | normal |
  infiel. `Romance.answer` con pareja: fiel → `pareja`; normal → `pareja` o
  `rompe`; infiel → `lio` (acepta sin dejarla: `Fidelity.start(who, "ren")`).
  `GameState.affairs` = [{who, with, partner, day}]. `Fidelity.morning` (desde
  `Bonds.morning`, tras las rupturas): descubre líos (`AFFAIR_DISCOVER_CHANCE`;
  la pareja del grupo deja al infiel, `Romance.break_up` «cuernos», y si el lío
  era con Ren, `flag pillado_lio_<pareja>` = el infiel; si la engañada es Ren,
  `flag cuernos_<id>` = con quién y mensaje de un amigo) y empieza otros (infieles
  con pareja con alguien que les atrae, `_crush`). Los infieles no rompen «por_otra».
- **Sin orientación**: las fichas no tienen `attracted_to` (decisión del usuario:
  cualquiera puede gustarle a cualquiera); chispas, parejas, líos y rebotes solo
  miran afecto y atracción. `identity.gender` queda para concordar palabras
  (`Story.g(id, fem, masc)`, `Story.speaker_g`).
- **Compañeros de clase** (`LifeDB.CLASSMATES`: Kaito y Emi): `stranger_name`,
  fichas completas y `cast` del instituto entre semana por la mañana
  (`cast_when.weekdays`). `LocationDB.cast` no saca a nadie sin retrato
  (`CharacterDB.has_portrait`) y `CharacterDB.portrait` devuelve null si falta el
  archivo. Hacen planes con el grupo (`LifeDB.PLANNERS` = CAST + CLASSMATES).

### Desamor y despecho (`Heartbreak`, `HeartbreakDB`)

Cómo se lo toma cada uno cuando Ren le deja, cuando Ren le pone los cuernos o cuando
se los pone su pareja. Sin interfaz; valores provisionales en `src/data/tablas/heartbreak_db.gd`.

- **Carácter**: `citas.desamor` de la ficha, por ánimo como las reacciones
  (`{"default": "frio", "triste": "dependiente"}`). `Heartbreak.style(id)` = el de ahora;
  `Heartbreak.current(id)` (`Story.heartbreak(id)` en los diálogos) = el guardado si
  está en despecho, si no el de ahora. Caracteres: `dependiente`, `toxico`, `agresivo`,
  `frio`, `orgulloso` (`HeartbreakDB.KINDS`).
- **Ren le deja** (`Romance.break_up` con Ren como quien deja; también al cambiar de
  pareja con `become_partner`): `Heartbreak.dumped` guarda el carácter de *antes* de la
  ruptura en `despecho_<id>` y el día en `despecho_dia_<id>`. Dura `HeartbreakDB.DAYS`.
  Según `HeartbreakDB.STYLES`: `silence` (días en que `Social.begin_interaction`
  devuelve `REFUSED`), `texts`/`text_chance` (días en que escribe por la mañana),
  `back_day` (pide volver: `vuelve_<id>`), `rebound` (probabilidad diaria de liarse con
  alguien que conoce y le atrae, con afecto ≥ `REBOUND_AFFECTION`: pareja nueva,
  `rebote_<id>` = con quién y `pareja_nueva:` para el otro).
- **Cada mañana**: `Heartbreak.morning()` desde `Bonds.morning` (antes del cotilleo).
  Devuelve `ex_text` (la pantalla, `WorldTime._text_from`, pone en el móvil las líneas del
  cue del momento `despecho_movil`), `ex_back`, `couple` (rebote) y `ex_over`.
- **Volver**: `Romance.can_get_back` / `get_back` (`Story.can_get_back`, `Story.get_back`):
  vuelven sin pedir los mínimos de una pareja nueva, si los dos están libres.
- **Cuernos**: `Romance.morning` deja a Ren con `infiel_<id>` ≥ `Heartbreak.cheats_to_dump`
  o confianza < `Heartbreak.trust_floor` (antes, siempre 2 y 0). En `Fidelity._discovered`,
  la pareja engañada perdona hasta `cheats − 1` líos (`Heartbreak.forgives_affair`,
  contador `lios_perdonados_<id>`): siguen juntos, se enfada igual y alguien se lo cuenta
  a Ren (`HeartbreakDB.FORGIVEN_NEWS`).
- **Escenas** (cada personaje con carácter): en `<id>_hablar_pareja` la reacción al
  cortar (con opción de dar otra oportunidad), `<id>_hablar_despecho` (`flag despecho_<id>,
  no flag despecho_visto_<id>`; marca vista `<id>_hablar_ex`, que lleva `no flag
  despecho_<id>`), `<id>_hablar_volver`, `<id>_despecho_movil`, `<id>_movil_ex`,
  `<id>_no_quiere_ex`, y variantes por carácter en `_hablar_pillado`, `_hablar_pillado_lio`
  y `_hablar_cuernos`. `Story.rebound_name(id)` y `Story.ex_days(id)` para el texto.
  Prueba: `tests/sistemas/prueba_desamor.gd` (también recorre cada escena con cada carácter).

### Ligar delante de su pareja (`Jealousy`, `JealousyDB`)

- **Carácter**: `citas.celos` de la ficha, por ánimo (`Jealousy.kind`); sin dato,
  `JealousyDB.DEFAULT`. `JealousyDB.STYLES` multiplica los costes de `COSTS`
  (`aviso` / `descarado`; `ren`, `pareja`, `rival`) y da `breakup` y `mood`.
  El mosqueo (`mood`) se pasa a la mañana siguiente: `celos_animo:<id>` guarda el
  ánimo de antes y `Jealousy.morning` lo devuelve si nada más se lo ha cambiado
  (si no, con los tejos fuera de escena Yuna llegaba «ansiosa» a su presentación).
- **Al ligar** (`WorldScreen`, acción `flirt`): si la pareja de quien recibe la caña
  está delante (`Jealousy.partner_watching`), su escena es `<id>_ligar_delante` (o
  `generico_ligar_delante`; `Story.goes_along(id)`). Después `Jealousy.on_flirt(id)`
  aplica costes a cada pareja que lo ve (`watchers`: la suya y la de Ren) y devuelve
  las presentes; cada una dice `<id>_ve_ligar` (o `generico_ve_ligar`), con
  `Jealousy.current` = quien reacciona. Se registra `ve_ligar` en el `EventLog` (el
  nivel cuenta los de hoy: `BLATANT_FROM`). Lo que vio queda en `Jealousy.seen` para
  `Story.jealousy_kind/level`, `flirt_follows`, `flirt_target_name`, `flirt_broke_up`.
- **Ruptura**: descarado y le siguen el rollo → `Romance.break_up(w, target, "celos")`
  con probabilidad `breakup` y `ruptura_nueva:`. Si la pareja es Ren, descarado suma
  `infiel_<id>` (lo que cuenta `Romance.morning` con `Heartbreak.cheats_to_dump`).
  Sustituye al antiguo `Romance.on_flirt`.
- **Si no estaba**: `ligar_a_espaldas:<id>` = {target, witnesses}; `Jealousy.morning()`
  (desde `Bonds.morning`) busca un testigo con afinidad (`Lies.affinity`) por la pareja
  ≥ por Ren + `TELL_MARGIN` y pone `le_contaron_ligar_<id>` / `le_contaron_quien_<id>`
  → escena `<id>_hablar_le_contaron`.
- **Quien liga puede ser cualquiera** (`on_flirt(target, from, does_follow,
  present)`; por defecto Ren): `watchers(target, from)` = pareja de `target` (si no
  es `from`) y la de `from`. Si la pareja de `w` es quien liga
  (`partner_is_flirter`), descarado = `infiel_<w>` si es Ren o ruptura con
  probabilidad `breakup` si no. Si Ren es una de las parejas, sale en la lista
  pero no tiene reacción automática (escena `ren_ve_tejos`). Solo si liga Ren hay
  pendiente para el día siguiente. `present` explícito para los planes sin Ren
  (`Social.present()` siempre incluye a Ren). `seen[w].from` → `Story.flirt_from`,
  `flirt_from_name`, `flirt_by_partner`.
- Escenas en el mundo: `WorldFlirts` (`mundo_tejos.gd`): `flirt_in_front_cue`,
  `play_jealousy(watchers, from)` (`<id>_ve_ligar` si liga Ren; `<id>_ve_tejos`, que
  tienen los 7, o `generico_ve_tejos` si no), con la vista abierta (`keep_open`) y
  `ConversationView.close()` al final.
- Prueba: `tests/sistemas/prueba_desamor.gd` (celos, chivatazo, Akane descarada y
  todas las escenas con cada carácter y nivel).

### Tirarse los tejos (`Flirting`, `FlirtDB`)

- **Quién**: `Flirting.flirters()` = `LifeDB.PLANNERS` + `EXTRAS`; Ren solo recibe
  (lo suyo es «Ligar» del menú). `can(from, to, present)`: conocerse
  (`NpcLife.knows` / `Acquaintance.is_known` con Ren), sin pelea, sin silencio de
  despecho, atracción (`ATTRACTION` o `PARTNER_ATTRACTION`) y afecto, fidelidad con
  pareja (fiel nunca; normal sin su pareja delante y `NORMAL_AWAY_ATTRACTION`;
  infiel, delante solo con `CHEAT_IN_FRONT_BOLDNESS`), la pareja de `to` delante
  (`TARGET_PARTNER_BOLDNESS`) y los cortados (`boldness` < `SHY_BOLDNESS`: como
  mucho `SHY_AUDIENCE` testigos salvo `SHY_OVERRIDE`). `boldness` = rasgos con
  `BOLDNESS_TRAITS` o `citas.atrevimiento`.
- **Sorteo**: `pick(present)` pondera `weight` (ánimo `MOOD`, atrevimiento,
  atracción de más, despecho `EX_WANTS_BACK` / `EX_SHOWS_OFF`); probabilidad total
  = suma de pesos (máx. 0,9). `tone`: pareja / descarado / sutil.
- **Límites**: `now()` como mucho `PER_SLOT` por franja y sitio (flag
  `tejos_franja` = «día:franja:sitio|n»); `pick` salta a quien ya se ha lanzado
  `PER_FLIRTER_DAY` veces hoy (`flirts_today`, registro `tejos`).
- **Delante de Ren**: `now()` → `start` deja `Flirting.last` = {from, to, tone, couple,
  follows}. `WorldFlirts.ambient()` (al llegar a un sitio y tras cada interacción,
  en modo explorar y sin paso de guion) y `_play_plan` (planes sin `sets_phase`)
  llaman a `play_current()`: `<from>_tejos_ren` (Ren contesta con
  `Story.flirt_back`) o `<from>_tejos`/`generico_tejos` + `<to>_tejos_responde`/
  `generico_tejos_responde`; luego `resolve()` (registro `tejos`, `FOLLOWED` a los
  dos o `CUT` + orgullo a quien se lanzó, y `Jealousy.on_flirt(to, from, follows)`),
  `ren_ve_tejos` si `ren_sees()`, los celos de cada pareja presente y un testigo
  (`witness(present, skip)`: afecto ≥ `WITNESS_AFFECTION` por uno de los dos,
  `WITNESS_CHANCE`; atrevido ≥ `WITNESS_BOLDNESS` → `<id>_comenta_tejos`; si no y
  es amigo de Ren → `tejos_movil:<id>` = copia de `last`, que
  `WorldFlirts.deliver_texts()` manda al móvil desde `WorldTime.pass_time`
  leyendo `<id>_movil_tejos` con `Flirting.last` repuesto). Escenas propias de
  cada personaje (`<id>_tejos`, `_tejos_responde`) con vuelta a las genéricas.
- **Sin Ren**: `offscreen(who)` desde `NpcLife.resolve` (`PER_OUTING`), sin
  escenas; noticia `flirt` con `seen` (quién lo vio), `broke_up` y `by_partner`,
  que `Anecdotes` convierte en tejos, celos o ruptura que contar.
- **Diálogos**: `Story.tejos_about_ren`, `tejos_tone/from/to/from_name/to_name/follows/
  to_partner_here/to_partner_name/ren_partner_here/ren_sees`, `flirt_back`.
- Prueba: `tests/sistemas/prueba_tejos.gd` (cualquiera con cualquiera, cortados,
  fidelidad, tono, respuesta, celos entre ellos, a Ren, una por franja, planes sin
  Ren y todas las escenas).

### Anécdotas de las quedadas (`Anecdotes`, `AnecdoteDB`)

`src/systems/anecdotes.gd`, valores en `src/data/tablas/anecdote_db.gd`, textos en
`src/dialogue/anecdotas.dialogue` (y `<id>_anecdota_entrada` /
`<id>_anecdota_respuesta` en el de cada uno). Diseño en «Anécdotas» de
`personajes_y_relaciones.md`. Sustituye a los mensajes fijos de antes («Ayer fui a
X con Y. Bien»).

- **Qué pasa** (`from_outing`, al final de `NpcLife.resolve`): incidentes
  `{kind: "incident", type, a, b, c, who, activity, sev, ...}` a partir de los
  intercambios (una frase de `CLASH_STYLES` que le sienta mal a quien va dirigida,
  `Social.displeasure` ≥ `CLASH_MIN` → `roce`; ≥ `CLASH_BIG` o dos → `discusion`;
  una broma que gusta → `risas`), de los sucesos (`met` con un extra → `conocer`,
  `spark` → `chispa`, `flirt` → `tejos_corte` / `tejos_sigue` / `celos` /
  `ruptura`, `feud` → `pelea` con el estilo que la empezó), de la diversión
  (`aburrido` / `bien`) y algún `suceso` tonto (`SUCESO_CHANCE`). Las paces
  (`_cool_down`) dan `paces` (`from_peace`). Gravedad 0–3 en `AnecdoteDB.KINDS`.
- **Quién y cuándo** (`plan(news)`, desde `NpcLife.morning`): por quedada, lo más
  gordo (y otro si también es gordo); se cuenta con `TELL_CHANCE[sev]` ×
  lo charlatán (`_chatty`: extroversión y afecto por Ren). Lo cuenta alguien que
  estaba (`PLANNERS`, amigo de Ren, sin despecho), con peso por papel
  (`ROLE_WEIGHT`: quien lo sufre se desahoga, quien la lía menos); si nadie y es
  gordo, un amigo que les conoce, de oídas (`heard`). Como mucho `MAX_PER_DAY`
  historias, una por persona. Con `sev` 3, la otra parte da su versión más tarde
  (`second`). Nunca se nombra a quien Ren no conoce (`_nameable`). Cola en el flag
  `anecdotas_cola` con su franja (`SLOT_BY_SEV`: lo gordo, por la mañana).
- **Contarlo** (`due()` + `WorldTime.deliver_anecdotes`, en `pass_time` y tras la
  mañana): `Anecdotes.current` = la historia y cada línea de sus cues
  (`cues(item)`: `<id>_anecdota_entrada` si es gordo, o `anecdota_otra_version` /
  `anecdota_oido`; `anecdota_<tipo>`; `anecdota_insulto` si le tiene ganas al
  culpable, `_insult_target`; `anecdota_pregunta` con `ask_chance`) llega como un
  mensaje. `told(item)` registra `anecdota` y, si pregunta, deja
  `anecdota_pregunta:<id>`.
- **Contestar** (`replies` / `answer`, en el chat del móvil antes de «Saludar»):
  `bando` (con quién va: los dos lados, `_sides`, o «Yo no me meto»), `pareja`
  (si los ve juntos: anima o desanima, `MATCH_YES/NO`) o `invita`. El veredicto
  respecto a quien pregunta (`teller_side`) aplica `ANSWER`; el otro lado se puede
  enterar (`SIDE_GETS_BACK`). Ren dice `anecdota_ren` y luego contesta
  `<id>_anecdota_respuesta` (o `anecdota_respuesta`). Sin contestar, caduca a la
  mañana siguiente (`SEEN_COST` si era gordo).
- **Diálogos**: `Story.anec("a"|"b"|"c"|"insult"|"second")`, `anec_id`, `anec_g`,
  `anec_role`, `anec_type`, `anec_style`, `anec_good`, `anec_follows`,
  `anec_by_partner`, `anec_place`, `anec_activity`, `anec_others`, `anec_other`,
  `anec_big`, `anec_heard`, `anec_ask`, `anec_verdict`, `anec_answer`, `anec_side`.
- Prueba: `tests/sistemas/prueba_anecdotas.gd` (detección, lo gordo y la otra
  versión, que no siempre, límite y desconocidos, franjas, respuestas, todas las
  piezas y que llegan al móvil).

### Agendas: dónde está cada uno (`Schedule`, `ScheduleDB`)

`src/systems/schedule.gd` y `src/data/tablas/schedule_db.gd`. Tienen agenda los
de `NpcLife.cast()` (el grupo, Kaito, Emi y los extras). `Schedule.locate(who,
day, slot)` da `{place, why}` y gana lo primero: `grieta` (avisado por
`RiftCall`, solo ahora) → `plan` (`Invites.busy_with`: el `target` del plan, toda
la franja del plan, aunque Ren no haya llegado) → `salida` (`GameState.outings`
de NpcLife) → `clase` (`ScheduleDB.STUDENTS` en la mañana de un día lectivo:
fuera del mapa) → `despues_clase` (`School.stays`: instituto) → `rutina`
(`week(who, semana)`: 7 días × 4 franjas sorteados una vez por semana con semilla
fija por persona, semana y `start_date`, desde `ScheduleDB.ROUTINES`, con
`HOME_WEIGHT` de quedarse en casa). Un sitio aún cerrado (`unlock_phase`,
`cast_phase`) cuenta como "". `busy()` = `grieta`, `plan`, `salida` o `clase`
(RiftCall no deja venir a quien lo está: cue `grieta_aviso_ocupado`,
`Story.rift_busy()`). `LocationDB.cast` = `here(id)` (los de plan primero),
con `friends_only`, `from_day`, retrato, peleas y `capacity`: nadie sale en dos
sitios. La caché de semanas se vacía en `new_game` / `load_game`
(`Schedule.reset`). WorldScreen vuelve a montar el escenario al cerrar el móvil
si ha cambiado quién está (los avisados llegan a la grieta). Prueba:
`tests/sistemas/prueba_agenda.gd`.

### Traer a alguien al grupo (`Tagalong`)

`src/systems/tagalong.gd`. Quien tiene `brought_by` en CharacterDB (Yuna:
`kenji`) no es del grupo hasta `flag del_grupo:<id>`. `WorldScreen._play_plan`
llama a `_bring_tagalongs(plan.there_anyway)`: si quien la trae está en el plan
(y ella no está «por su cuenta»), se juega `<quien>_trae_<id>` (respaldo
`generico_trae`) con `Story.tagalong_name/objector/objector_name/times`; quien
la rechaza (`objector_among`: peleado o `Lies.affinity` ≤ `OBJECT_AFFINITY`)
dice que no; si no, elige Ren. «No» → `flag traer_no`: no viene, va a
`GameState.scene_absent` (ConversationView se salta sus líneas) y la cuenta
`traida:<id>` vuelve a 0. «Sí» → está en `scene_cast` y suma; a `JOIN_TIMES`
(3) es del grupo y, sin número, se juega `<id>_pide_numero` y `befriend`. Si
quien la trae no está en el plan, es un plan suyo y está. Las partidas de antes
de la vuelta a clase la dan por del grupo (`_migrate_v1`).
Saltarse sus líneas no basta si Yuna hace una pregunta con opciones o la nombra
la narración: ese trozo va dentro de `if Story.present("yuna")` (así está la
charla del bordillo en `dia9_bowls`).

### Semana de la vuelta a clase y días con guion

El juego empieza el lunes 7 de septiembre de 2026 (`GameState.START_DATE`).
`ChapterDB.GUIDED_DAYS` = días con despertar y pasos propios: el 1
(`dia1_despertar` → `dia1_instituto` → `dia1_casa`) y el 8 (`dia8_*`, en el
que Kenji presenta a Yuna). Los planes de los días 2–7 están en `planes.gd`;
las escenas, en `capitulo1_semana1.dialogue` (días 1–7) y
`capitulo1_semana2.dialogue` (días 8–14). Yuna tiene
`stranger_name` y `from_day: 8` (no sale por el mapa antes) y se hace amiga en
`dia8_clase` (`Story.introduce`; el número se pide aparte). Todo lo que era del día N de antes es ahora del
N + 7 (planes, mensajes, mañanas, `min_day`, `flag dia_N`, `cast_when`).

### Nombres de la historia (escenas, pasos y planes)

Todo lo que tiene día fijo se llama por su día real del capítulo, del 1 al 14:
`diaN_<qué>` (escenas `dia11_cena`, pasos `dia8_instituto`, planes con el mismo id
que su escena principal: `dia11_cena`, `dia9_bowls`; si un plan tiene dos sitios,
`dia12_pizza_cloacas` / `dia12_pizza_lago`). Lo que no tiene día fijo va sin
número: `reunion_cloacas`, `kenji_a_solas`, `investigacion_colinas` y los planes
de cada personaje `<id>_<qué>` (`yuna_bar`, `shiori_fotos_abuelo`). Las escenas de
los personajes que dependen de un plan: `<id>_hablar_invita_<plan>`,
`<id>_hablar_plantado_<plan>`, `<id>_hablar_tras_<plan>` (el plan sin el prefijo del
personaje), y las de un día concreto, `<id>_hablar_diaN`. Archivos: un
`capitulo1_semanaN.dialogue` por semana, con una cabecera «DÍA N · fecha» por día y
un separador por escena o plan en orden de franja; lo que no tiene día, en
`capitulo1_incursiones.dialogue`. Las partidas de antes de estos nombres
(versión 2) se pasan con `GameState._migrate_v2` y la tabla `Chapter1Renames`
(`src/data/capitulo1/renombres.gd`); si renombras algo que se guarda, añádelo ahí
y sube `SAVE_VERSION`.
Los mensajes de `MESSAGES` se recuerdan por posición: los nuevos van al final.

### Clases de entre semana y Misiones (`School`, `Quests`)

- **`School`** (`src/systems/school.gd`): `is_school_day(day)` = lunes a viernes
  y no `GUIDED_DAYS`; `pending()` = día lectivo, por la mañana, sin paso de guion
  y sin `flag clase_dia` = hoy. `WorldScreen._travel`, tras los planes,
  `class_at(location)` → `_play_class`: `Story.pick("profesora", "clase")`
  (`profesora.dialogue`: `profesora_clase_dia2/3/5` con `flag dia_N`, `profesora_clase` con
  variantes), `profesora_clase_fin` sobre negro, `attend()` (flag y registro `clase`) y
  `tiempo.pass_time()`. `scene_cast` = `School.present()` (los de `CAST` que Ren
  conoce). `_play_plan` llama a `attend()` si el plan es en el instituto por la
  mañana (`is_class_plan`). `_show_objective` avisa de «ve a clase» si no hay paso.
  Después de clase: `School.staying(id)` / `stays(id, day, slot)` = los de `CAST`
  al mediodía (`AFTER_SLOT`) de un día lectivo. Schedule los pone en el
  instituto (capacidad 4) y `NpcLife._busy` no les hace quedar con nadie a esa hora.
- **`Quests`** (`src/systems/quests.gd`): `missions()` (objetivo del paso, ir a
  clase, la grieta entre las fases `grieta` y `exploracion_1`) y `plans()`
  (`Invites.agenda_entries`, que también usa `agenda()` para el aviso). La app
  Misiones de `PhoneOverlay` (`_quest_rows`: filas «h|» apartado, «m|i», «p|i»,
  «e|» vacío; `_is_selectable` / `_next_selectable` saltan los apartados).
- **Móvil**: `PhoneOverlay._gui_input` decide al soltar: si el dedo se ha movido
  más de `DRAG_SLOP`, es arrastre (`_drag`, píxel a píxel) y no se elige nada; si
  no, `_tap`. El desplazamiento es suave: listas y chat tienen destino (`_list_to`,
  `_chat_to`) y `_process` acerca la posición (`_list_px`…) con `SCROLL_EASE`; la
  rueda usa `event.factor` y el gesto de dos dedos del trackpad
  (`InputEventPanGesture`, `PAN_PX`) desplaza sin hacer clic. Las filas se dibujan
  en `_list`, un `Control` recortado. `UIStyle.fit_text`
  recorta con «…» (lo usan el móvil y `SlantButton.ellipsis`, que activan las
  opciones de `ConversationView`).
- Variedad: los momentos que se repiten (`<id>_hablar_rutina`, `_otra_vez_hoy`,
  `_hablar_post`, `_movil`, `_movil_otra_vez`, `_harto_hablar`, `_no_quiere`…)
  tienen muchas variantes `%` en el archivo de cada personaje, con su voz (no hay
  criterio de personalidad en el selector). Prueba: todos los contactos contestan
  al móvil con lo suyo y con 5 variantes o más.
- Variantes de una línea en los `.dialogue`: `% Texto` con espacio (sin él, Dialogue
  Manager enseña el «%» o toma «%Rika» por un personaje); lo comprueba
  `prueba_contenido · prueba_variantes_de_una_linea`.

### Criaturas: bestiario, escáner y equipo

- **`Bestiary`** (`src/systems/bestiary.gd`), estado en `GameState.bestiary`
  (id → {defeated, revealed}). Piezas que se descubren: `pv`, `pm`, `nature`,
  `stat:<ATR>` y `skill:<id>` (`pieces`). `on_defeated` (lo llama
  `CombatView._show_result` solo si se gana) marca la criatura y descubre una
  habilidad al azar la primera vez; `scan` descubre una pieza al azar (lo
  escaneado se guarda aunque no esté derrotada, pero la app solo lista las
  derrotadas o capturadas, `is_listed`); capturada (`GameState.captured`) =
  todo a la vista. `describe(fighter, piece)` es el texto del escáner.
- Escáner en combate: `Battle.analyze(target)` (evento `analyze` con `target`;
  la operación `reveal` de una habilidad lo emite sin él = todos los rivales);
  `CombatView` descubre una pieza por rival con `Bestiary.scan`, una vez por
  turno de cada uno (`_scanned`, se limpia en `_advance`); la placa
  (`EnemyPlate.analyzed`) enseña los PV si se saben. Fuera del combate:
  `DungeonScreen._use_resonator` escanea a la criatura de delante
  (`_target.kind == "enemy"`) o lanza el pulso.
- Ficha: `StatusPanel.open_card(battle, who)` (modo `_card`: `_known(pieza)`
  oculta lo no descubierto; capturada, marco `GOLD` y sello). La abre la app
  *Criaturas* de `PhoneOverlay` con un `Battle` de usar y tirar contra la criatura.
- **`Team`** (`src/systems/team.gd`) + **`TeamDB`** (`src/data/tablas/team_db.gd`,
  valores provisionales): hasta `MAX_CREATURES` (2) criaturas capturadas
  (`creature_candidates`, una por especie) en `GameState.expedition_creatures`
  (se elige con `WorldDungeons.pick_creatures` y `TeamPicker` con `texts`, al
  entrar en la grieta; se vacía al salir), `MAX_TEAM` (6) con Ren,
  luchan `MAX_FIGHTERS` (4). `enter_chance`/`fight_chance`: criaturas según el
  nivel de Ren menos el suyo; personas según su confianza con Ren
  (`Social.value(who, "ren", "confianza")`). `roll_enter` al entrar (en la
  grieta, salvo el día límite; las negativas se cuentan con `Team.entry_notes`
  en el registro de la mazmorra), `roll_fight` antes de cada combate.
- En `DungeonScreen`: `_party` (personas y criaturas), `_active` (los que
  luchan; `_party_battle` se monta con ellos), comando «Equipo» (`_show_team`,
  `_pick_member`, `_swap`). `_vitals` guarda los PV/PM de todos (se **mezcla**
  con `merge`, para que los que esperan no los pierdan). `_people()` = solo las
  personas: comentan, hablan en escenas, llevan armas y suben de nivel.

### Motor de las mazmorras (`src/dungeon/`)

Mazmorras: `DungeonMap`, `DungeonBuilder`, `DungeonExplorer`, `DungeonTextures`, `EnemyModel` (modelo 3D `assets/models/enemies/<enemigo>.glb`, si existe, en vez del retrato plano; reproduce en bucle su animación `idle` si la trae, que se genera con `tools/modelos/idle/` (esqueleto medido a ojo en `rigs.gd`, pesos por cercanía al hueso, `generar.gd` sobrescribe el GLB; los modelos de Meshy vienen sin esqueleto); las voladoras flotan con `hover` en su ficha, `CharacterDB.hover`; objetos en 3D con `assets/models/items/<id>.glb` o `image` de `ItemDB`, girando con `ItemSpin`), patrullas (`patrol` en la cosa del enemigo: puntos de la ruta; `DungeonMap.patrol_route` la expande casilla a casilla, `patrol_loops`; solo `CharacterDB.is_mobile`, que excluye las `fixed`, torreta y centinela; `DungeonExplorer._foe_at` = casilla actual → casilla de salida, que sigue siendo la identidad para vencidos, botín y nombre del nodo, `enemy_at` / `foe_origin` / `foe_cell`; `_advance_patrols` tras cada paso del grupo, posición en `state.patrols`; si la siguiente casilla es la del grupo, amago y `encounter` con `ambush` = llega por la espalda, que `DungeonScreen` pasa como regla `ambush` a `CombatView`: los rivales actúan antes, `_foes_act`; `EnemyModel.set_walking` mira hacia donde va y pone la animación `walk`, que genera `tools/modelos/idle/generar.gd` para los rigs sin `fixed`, deducida de los nombres de los huesos; prueba `prueba_patrullas`), punto de guardado (`DungeonMap.SAVE`, `DungeonBuilder._save_point`), criaturas que sueltan algo (`drop` en la cosa del mapa), resonador (`DungeonExplorer.pulse`, capa `pulse.gdshader` como `material_overlay`; paredes secretas `hidden` = solo con el pulso, `DungeonMap.is_hidden`) ; luces del mapa (`DungeonMap.lights` por planta: color, energy, range, decay, height; `DungeonBuilder.light_point`; el explorador enciende solo las `MAX_MAP_LIGHTS` más cercanas por el límite de luces por malla de Compatibility; herramienta «Luces» del editor); puertas de seguridad de dos hojas (`DungeonBuilder._door`: «Hoja»/«Izq»/«Der», vano invisible «Hueco» para el recuadro, consolas «ConsolaA/B» con `set_door_lock` rojo/verde que refresca `DungeonExplorer.update_door_locks`; `front()` de una puerta trae `console`, que `DungeonScreen` recuadra al pasar el cursor; hackear aún sin dispositivo); puertas de un solo lado (`door.opens_from` "a"/"b", `DungeonMap.door_side_cell`; consola roja por el otro lado con `set_door_lock(door, a, b)`); ascensores (`DungeonMap.ELEVATOR`: cabinas en la misma casilla de varias plantas, `elevator_stops`; `DungeonExplorer.elevator_entered` → `DungeonScreen._choose_floor` → `ride`; herramienta «Ascensor» del editor); al aire libre (opcional por mapa: `DungeonMap.sky` con la panorámica de `assets/dungeon/skies/<id>.jpg` (2:1), niebla, ambiente, suelo hasta el horizonte y luna, valores por defecto en `SKY_DEFAULT`; casillas `open` sin techo; `height` por borde para tapias bajas o muros altos, con remate arriba (en un paso libre entre casilla cubierta y abierta, fachada sobre el hueco); `style` por borde: `railing` (barandilla, `DungeonBuilder._railing`, nodo «Barandillas», sin pilares) o `window` (hueco con mochetas y cristal `glass_material`, nodo «Cristales»), los dos bloquean como un muro; al aire libre los muros que dan al vacío se dibujan por las dos caras y las cubiertas llevan tejado; cielo por planta (`sky.levels`; `has_sky()` mira la planta activa y `sky_defined()` el mapa; `DungeonExplorer._refresh_sky` rehace entorno y luna al cambiar de planta), luz de interior en las cubiertas (`sky.indoor_dark`: `DungeonExplorer._air` 0–1 sigue a la casilla con un fundido y `apply_air` mezcla niebla, luz ambiente y luna; `DungeonLook.apply` lo llama), niebla baja (`sky.fog_height` / `fog_height_density`, la de altura de Godot, que va en Compatibility); `sky.ground_y` < 0 deja el mapa en alto (`DungeonBuilder._under`: losa de `SLAB` bajo las abiertas, las cubiertas bajan hasta el suelo lejano); `DungeonExplorer.make_environment` / `make_moon` / `sky_ids`, que usan el juego, «Probar» y la vista 3D del editor; `DungeonLook` escala la niebla del cielo); decorados (`decor` por planta: `{model, x, y, h, rot, scale}` en casillas con decimales, también fuera de la rejilla; `DecorKit` monta los del kit low poly de `DecorDB` (piezas box/cyl/cone/sphere juntadas por color en una sola malla en caché; `rep` parte una tira en ventanas; colores `far` brillan a través de la niebla) o un `.glb`/`.tscn` por ruta; modelos de archivo de `DecorDB` (`file`: `assets/models/scenery/<id>.glb`, sin textura, convertidos de STL con Y arriba y en m, con LOD automático al importar) con el material `src/dungeon/megalito.gdshader` (mole oscura y ventanas encendidas al azar en el espacio del modelo); nodo «Decorados» de `DungeonBuilder`; solo se ven, no bloquean; prueba `prueba_aire_libre`; mapa de ejemplo `grieta_exterior`); estilo visual (`DungeonLook`: normal/PS2/PS1 con `stretch_shrink` del SubViewportContainer, filtrado de texturas por `DungeonBuilder.texture_filter`, niebla y brillo; `DungeonLook.current` lo pone `Ajustes` («Visualización» de Opciones), sin botón ni tecla en la mazmorra; el recuadro del objetivo se escala por `stretch_shrink`)

**Reglas:** Compartido por el juego y el editor. Los GLB se reducen con `tools/modelos/reducir_glb.py` (texturas a 1024); reducir quita el esqueleto: después, `godot --headless --path . -s tools/modelos/idle/generar.gd -- <id>`.

### La grieta y la incursión (`src/screens/mazmorra/`)

`DungeonScreen`: grieta (fase 6) con `GameState.expedition` (los avisados por mensaje desde la ubicación de la grieta: `RiftCall`, `src/systems/rift_call.gd`, chat «Avisar: vente a la grieta», cues `grieta_aviso[_<id>]`, `Story.rift_called`/`rift_team` en `grieta_mirar`; el día límite, `TeamPicker`, `src/ui/components/`; `ChapterDB.EXPEDITION`/`RIFT_MAP`/`RIFT_FALLBACK_MAP`: mapa `grieta.json`, 4 plantas interconectadas que se suben y se bajan, con ascensor, atajos de un solo lado y el escáner en el ala este de la planta 0; es una primera versión generada que el usuario rehará en el editor), retirada sin perder, grupo caído = `DungeonRun.restart_at_entry`, escáner en la segunda entrada, fases `exploracion_1`/`escaner` al salir; frases `mazmorra_<id>_retirada`/`_escaner` (`DungeonBanter` momentos `retreat`/`scanner`). Incursión con PV/PM persistentes (`Battle.party_vitals`/`set_party_vitals`, `CombatView.setup(..., vitals)`), habilidades y objetos fuera del combate (`Battle.field_use_skill`/`field_use_item`, `is_field_skill`) y extracción (`DungeonMap.EXTRACTION`, `is_extraction`; salir fuera de una zona deshace lo ganado desde la entrada o el último punto de guardado con `DungeonRun.lose_run`; `DungeonRun.mark_run_start` marca lo que queda a salvo). Objetos: `ItemDB.restores`/`is_attack`/`roll_loot`; cajas (`ItemDB.is_box`, `loot_always` + `loot`) van al inventario y se abren con `GameState.open_box` (al cogerlas, «Abrir ya / Guardar»; también desde el inventario del móvil). Escáner con cargas por incursión (`ItemDB.charges`, `DungeonScreen._charges`; baterías `bateria`). No guardar la partida a mitad de incursión.

**Reglas:** `ConfirmPopup` (`src/ui/components/`) para confirmaciones con el estilo del juego.

### Planes, mañanas y mensajes (`src/data/tablas/chapter_db.gd`)

`PLANS` (condiciones `phase`, `before_phase`, `min_day`, `days_after_phase`; `investigacion_colinas` = fase 4, pasa a `grieta`) con `invite` {from, text, via mensaje\|persona, at, text_late} y `missed_text`; `MORNINGS` (escena con Mamá tras el despertar de los días 11, 13 y 14), `REN_ACTIVITIES` (lo que Ren puede proponer), `REN_MISSED_TEXT` y `MESSAGES` (mensajes sueltos por día y franja, con `if`/`unless` de flag; o `phase` + `phase_day` = días después de empezar una fase)

**Reglas:** Los textos de invitación y reproche viven aquí (llegan como mensajes); lo que se dice en persona o al contestar va en el `.dialogue` (`<id>_movil_plan`, `<id>_movil_plantado`, `<id>_hablar_invita_<plan>`, `<id>_hablar_plantado_<plan>`; de los planes de Ren: `<id>_quedar`, `<id>_quedada`, `<id>_hablar_plantado` y `quedada_<actividad>` en general).

### Ubicaciones (`src/data/tablas/location_db.gd`)

Ubicaciones. `from_phase` = cambios desde una fase (Colinas con la grieta: `desc`, fondo `backdrop` → `assets/backgrounds/plaza_grieta[_franja]`, `rift` = acción «La grieta», tecla G, cue `grieta_mirar`; la entrada a la mazmorra llega en la fase 6). Quién está en cada sitio: `LocationDB.cast` = los de `Schedule.here(id)` (ver «Agendas») más el `cast` de quien no tiene agenda (el dependiente del Pidl), con `cast_when` (franjas, `from_day`, `weekdays`). Mamá no está en ningún sitio: sale solo en sus escenas. `CharacterDB` `talk_only` = en el menú solo «Hablar». **Sin combates al azar** en el capítulo 1 fuera de la mazmorra (decisión del usuario): un sitio vacío no tiene pelea; solo hay los combates del guion (`ChapterDB.BEATS`) y los de la grieta

### Escenas de cada lugar (`src/rooms/`)

Escenas `layout` de cada lugar (casa, cloacas, lago): sitio de los objetos y de las poses de personajes sobre el fondo (`RoomLayout`)

**Reglas:** Poses en `assets/poses/<lugar>/<personaje>.png` (`LocationDB.pose`); en `world_screen` van en `Scenario` como los demás personajes. Las del lago (`lago`, «Westlake») se recortaron de una ilustración de grupo con la segmentación de personas de macOS (Vision) y cortes a mano, y se llevaron al encuadre del fondo vacío (`assets/backgrounds/lago.png`) con una homografía: si se rehacen, el fondo y las poses deben seguir en el mismo encuadre.

### Idiomas y traducciones (`Idioma`, `tools/traduccion/`)

El texto original (español) es la clave de las traducciones: `src/data/traducciones/<idioma>.po`, registradas en `internationalization/locale/translations` de `project.godot` (las genera y registra `tools/traduccion/traducir.py`; la acción `traducir.yml` lo lanza sola). Tres caminos:

- **Diálogos**: Dialogue Manager llama a `tr(texto, "dialogue")` (sin ids estáticos: no hace falta tocar los `.dialogue`); en el `.po` van con `msgctxt "dialogue"`. El extractor (`extraer_dialogos.gd`) usa su compilador para que la clave sea exactamente la del juego.
- **Label, Button, RichTextLabel**: Godot traduce su `text` solo (auto-traducción, heredada de la raíz).
- **Texto dibujado a mano o compuesto**: `Idioma.t(texto)` y `Idioma.f(formato, valores)` (= `t(formato) % valores`, traduciendo también los textos que se meten dentro: nombres de habilidades, objetos…). Los `draw_string`, `get_string_size` y `UIStyle.fit_text`/`draw_spaced` reciben ya el texto traducido (mide y dibuja lo mismo). Listas de nombres: `Idioma.lista(nombres)` («Kenji, Rika y Yuna», con la «y» del idioma: clave `%s y %s`), nunca `" y "` a mano. Los textos de `Story` que se meten en un diálogo (sitio de la incursión, títulos de planes, `anec_place`, `outing_name`) se devuelven ya traducidos. Los mensajes del móvil compuestos con huecos se guardan ya traducidos (`Idioma.f` al enviarlos: el móvil solo traduce textos enteros).

`Idioma` (`src/systems/idioma.gd`): `aplicar_guardado()` al arrancar (`App`), `cambiar()` (lo llama `Ajustes` con la opción «Idioma»), `disponibles()`, `actual()`. Las pruebas fuerzan el español (`tests/ejecutar.gd`); `prueba_idioma` comprueba los tres caminos con una traducción de prueba.

**Reglas:** Al escribir texto nuevo de interfaz que se dibuje o se componga, pásalo por `Idioma.t`/`Idioma.f` y escribe el formato **entero** (nada de plurales pegados: «carga%s» → `"Queda %d carga." if n == 1 else "Quedan %d cargas."`), porque se traduce la frase completa. Los ids y claves no se traducen nunca (el extractor los descarta: minúsculas con guiones bajos, rutas, colores). No edites los `.po` a mano salvo para corregir una traducción.

**Inglés (`en.po`)**: completo (7755 textos: 6253 de diálogos y el resto de interfaz; revisado el 29 de diciembre de 2026), traducido a mano sin clave de la API con el **modo manual** del script: `traducir.py --dialogos dlg.json --exportar pendientes.tsv` saca lo que falta (una línea `n<TAB>quién<TAB>texto`, con `\n` y `\t` escapados); se traduce en `pendientes.hecho.tsv` (`n<TAB>traducción`) y `--importar pendientes.hecho.tsv` lo valida contra `pendientes.tsv` (mismas marcas `{{…}}`, `%s`, `%d`; las que no cuadran no se guardan. Las de género, `Story.g`/`speaker_g`/`anec_g`, no cuentan: cada idioma pone las suyas o ninguna, pero tienen que estar bien escritas), conserva los espacios de los extremos del original y lo funde en el `.po`. Convenciones: inglés británico (Mum), jerga («loco» → man, «socio» → mate), Cloacas → the Sewers, la grieta → the Rift, 2.º B → 2-B, PV/PM → HP/MP, atributos STR/TEC/INT/WIL/RES/AGI, ids internos sin traducir. Lo nuevo que se añada lo traduce la acción `traducir.yml` (si hay clave) o se repite el modo manual. Los títulos de los planes, en inglés, en gerundio o como nombre («Buying the books with Rika», «Akane's gig»): se meten en frases (`Story.plan_title`, `other_plan_title`, `conflict_title`, `went_instead`, ya traducidos y con `Story.lower_first`, que no toca un nombre propio inicial).

### Tutorial (`Tutorial`, `TutorialDB`, `TutorialTour`)

- **Fichas**: textos en `src/data/tablas/tutorial_db.gd` (`CARDS`: zona, título y líneas; `ORDER` = orden de la Guía y prioridad). `Tutorial` (`src/systems/tutorial.gd`) decide qué toca: `world_next(ctx)`, `combat_next(ctx)` y `dungeon_next(ctx)` devuelven la primera pendiente cuya condición se cumple (una sola). Vista = flag `tuto:<id>` en la partida. `Tutorial.show(parent, id)` la enseña con `TutorialCard` (`src/ui/components/tutorial_card.gd`, `CanvasLayer` en la raíz con capa 90: se queda con las teclas y se cierra con aceptar o Esc; si la pantalla que la abrió sale del árbol, se cierra sola). Opción `ayudas` de `Ajustes`; las pruebas las apagan (`Tutorial.on = false` en `tests/ejecutar.gd`).
- **Dónde salen**: `WorldScreen` (al volver a `Mode.EXPLORE`, el setter de `mode` llama a `_queue_tutorial`: espera 0,9 s, sin conversación ni fundido, y tras una ficha la siguiente espera a la próxima vuelta; `_open_map` y `_open_phone` enseñan la del mapa y la del móvil antes de abrir); `CombatView._tutorial_turn` (al empezar cada turno del grupo, en `_prompt`); `DungeonScreen._tutorial_check` (al entrar y en `_on_moved`; las de lo que hay delante salen en el momento, las demás con `TUTORIAL_GAP` pasos de margen).
- **Guiado** (`CoachLine`, `src/ui/components/coach_line.gd`: línea fija que late): primer combate tras la ficha `combate` (`CombatView._coach_step`: 1 = Atacar, 2 = Defender; el botón late con un tween de `modulate`) y primera vez en la mazmorra tras `mazmorra` (`DungeonScreen._coach_step`: 1 andar/girar, 2 de lado/usar, cada uno 3 pasos de verdad (señal `moved`), 3 = abrir el mapa).
- **Guía** del móvil: app `guide` de `PhoneOverlay` (filas `Tutorial.seen_list()`; al elegir una, `TutorialCard.open(..., true)` sin la etiqueta «Nuevo»).
- **Recorrido** (`TutorialTour`, `src/systems/tutorial_tour.gd`): flag `recorrido_tutoriales` = lección (1..5). `setup(i)` monta el estado con `new_game`, fases en su día, `grant_xp`… (conserva los `tuto:`); `go_next()` guarda y cambia de pantalla (la 5, a la mazmorra). En el mundo, botón «Siguiente lección» [N] (`_next_lesson`, con confirmación). El menú de inicio tiene «Tutorial» (`TitleScreen._on_tutorial`: ranura, `new_game`, `Tutorial.reset`, `setup(0)`). Flag `recorrido_inicio` = `beat:<suceso>:<compañero>`: `WorldScreen._start_tour_stage` lo lanza al cargar (`WorldIncursions.run_beat`). Partida: `src/data/contenido/partidas_prueba/recorrido_tutoriales.json`, generada con `tests/partidas_prueba/recorrido_tutoriales.tscn`: si cambian `GameState` o `TutorialTour`, regénerala. Prueba: `tests/sistemas/prueba_tutorial.gd`.
- Para añadir una ficha: texto en `TutorialDB.CARDS` y `ORDER`, condición en la función `*_next` de su pantalla (y el dato de contexto que haga falta).

### Editar textos sobre la marcha (`DialogueEdit`, `TextEditPopup`)

- Solo con `DialogueEdit.enabled()`: `OS.has_feature("editor")` o la característica `pruebas` (`custom_features` de los presets Android y Web de la rama `pruebas-movil`). Una exportación sin ella no enseña nada.
- **Qué línea**: el id de una `DialogueLine`/`DialogueResponse` es su número de línea (0) en el `.dialogue`; a veces viene como `uid@línea` (variantes, saltos a otro archivo) y entonces manda ese archivo (`DialogueEdit.locate`). `split_line` parte la línea en `pre` (sangría, `- `, `% `, `Nombre: `), `text` (lo único editable) y `post` (`[#…]`, `[if …]`, `[ID:…]`, `=> …`); la narración se enseña sin `\:` y se vuelve a escapar al guardar. La prueba comprueba que todas las líneas de todos los diálogos se montan igual.
- **Guardar** (`DialogueEdit.save`): se recompila el archivo con `DMCompiler` (si da error, no se guarda) y se escribe: con `local()` (editor de Godot), en el archivo del proyecto; si no, por la API de GitHub (`contents`, commit en `main` con `[contexto-ok]`; se busca la línea vieja en lo que haya allí; token en `user://edicion.cfg`). Después `take_over_path` + `Story.replace_resource` para que se vea en el momento. Las fichas de ayuda se cambian en `tutorial_db.gd` (literal exacto) y en `TutorialDB.edits` (lo que lee `TutorialDB.card`).
- **Interfaz**: `TextEditPopup.open(parent, ítems)` (capa 100, pausa el árbol mientras está abierta y procesa siempre) y `TextEditPopup.edit_button(...)` (null si no hay edición). Botones en `ConversationView` (en la franja de la caja; la línea en pantalla y sus opciones), `PhoneOverlay` (a la derecha del móvil, en un chat; las líneas de `.dialogue` de ese chat en la sesión, `_chat_lines`, y cambia también el historial) y `TutorialCard` (al lado de Entendido; se redibuja). Prueba: `tests/sistemas/prueba_edicion.gd` (guarda en un `.dialogue` de `user://`).

### Opciones (`Ajustes`, `OptionsPanel`) y móvil

- **`Ajustes`** (`src/systems/ajustes.gd`): las opciones del juego en `OPCIONES` (id, tipo `"nivel"` 0–10 o `"lista"` con `valores`/`nombres`, texto y explicación; `solo_tactil`/`solo_escritorio`), valores por defecto en `POR_DEFECTO`, guardadas en `user://ajustes.cfg` (sección `opciones`; el idioma sigue en `juego`, de `Idioma`). `App._ready` llama a `aplicar_guardado()` (crea los buses `Musica` y `Efectos` si no están y aplica todo). `cambiar(id, ±1)` / `establecer(id, valor)` guardan y aplican (`_aplicar`). Quién lo lee: `Music` (sus reproductores van al bus `Musica`), `ConversationView` (`letras_por_segundo()`; 0 = de golpe), `WorldScreen._shake_screen` y `CombatView._shake` (`activo("temblor")`), `CombatView` al recibir un golpe (`vibrar()`), `DungeonLook.current` (visualización) y la ventana (pantalla completa; F11 en `App` también lo guarda). **Para añadir una opción**: entrada en `OPCIONES` y `POR_DEFECTO`, y lo que haga en `_aplicar` o donde se lea; las dos pantallas la enseñan solas. Los efectos de sonido van al bus `Ajustes.BUS_EFECTOS` (ver `Sfx`).

### Efectos de sonido (`Sfx`, `SfxDB`)

- **`Sfx`** (autoload, `src/autoload/sfx.gd`): `Sfx.play(id, variación_de_tono := 0.05, volumen_db := 0)`. Diez reproductores en el bus `Efectos` (`PROCESS_MODE_ALWAYS`); el mismo id no se repite antes de `MIN_GAP` (35 ms), así que diez mensajes a la vez suenan una vez. `stream_of(id)`: primero el archivo (`file_of`: `res://assets/sfx/<id>.ogg|wav|mp3` y variantes `<id>_2`, `<id>_3`… juntas en un `AudioStreamRandomizer` sin repetir la anterior); si no hay, sintetiza la receta (`synth(capas, nivel)`: `AudioStreamWAV` de 16 bits a 22 050 Hz, normalizado al pico `SfxDB.level_of(id)`). Todo se queda en memoria. Al arrancar, `_ready` carga los archivos en el hilo principal (cargarlos en otro hilo deja objetos sueltos al salir) y un hilo (`WorkerThreadPool`, `Mutex` en la caché) sintetiza los que no tienen. Los archivos los genera `tools/sonido/disenar_sfx.py` (una función por id en `SONIDOS`, con su número de variantes; numpy + scipy: ondas, ruido filtrado, envolventes `Env` que rellenan al multiplicar, saturación, sala de Schroeder, eco y campanas de cristal por FM; las capas de Kenney salen de `--kenney <carpeta>` con los packs descomprimidos en `x_<pack>/`). Normaliza al pico de `NIVELES` y exporta OGG mono 44,1 kHz. Sin archivo siguen victoria, derrota, subir_nivel, combate_inicio, pulso y huida.
- **`SfxDB`** (`src/data/tablas/sfx_db.gd`): `SOUNDS` id → capas {`w` onda sq/saw/sin/tri/noi, `f` [Hz inicial, final], `d`, `at`, `a`, `v`, `duty`, `vib`, `arp`, `lp`, `dec`} (explicado en la cabecera) y `LEVEL` (volumen final de cada uno; la interfaz, más baja).
- **Dónde suenan**: `CombatView` (`combate_inicio` en `setup`; `_hit_sound(ev)` → `SfxDB.hit_for(skill, move, naturaleza de quien ataca)`: `explosion` si la habilidad tiene una op de daño `kind: "explosivo"`, si no `SKILL_HITS` (por id), `HIT_WORDS` (palabras del nombre de la habilidad o del ataque básico, en orden) y `NATURE_HITS`; ids en `SfxDB.HITS`; fallo, curación, estados, guardia, escáner, captura, huida, victoria o derrota en `_show_result`; mover y atrás al elegir rival), `LevelUpPanel._ready` (`subir_nivel`), `GameState.add_message` (`movil_mensaje` si no lo escribe Ren), `PhoneOverlay` (`movil_abrir`, `movil_mover`, `movil_aceptar`, `movil_atras`, `movil_enviar` en los mensajes de Ren; sonidos de cristal propios del móvil), `OptionsPanel`, `SlantButton` (foco del jugador = mover, pulsar = aceptar; el foco de los primeros fotogramas no suena) y `DungeonExplorer` (paso, puertas en `_set_door` salvo paredes secretas, cerrada en `_use_door`, palanca, ascensor, objeto, guardar, pulso, pared secreta). Prueba: `tests/sistemas/prueba_sfx.gd`.
- **Para añadir uno**: receta en `SOUNDS` (y `LEVEL` si no va al volumen normal) y `Sfx.play("id")` donde toque.
- **`OptionsPanel`** (`src/ui/components/options_panel.gd`): «Opciones» del título (`await OptionsPanel.open(self)`); `draw_value` y `tap_value` (estáticas: «‹ valor ›» o barra de volumen, y qué hace un toque encima) las usa también el móvil.
- **Móvil** (`PhoneOverlay`): se dibuja en coordenadas de `BODY` (468×900) y se escala con `_phone.scale = _k` (lo que quepa a lo alto, hasta `MAX_SCALE` 1,2, centrado en `_origin`); `_gui_input` pasa la posición a coordenadas de `BODY` (`/ _k`), así que las zonas (`_zone_at`, `_row_rect`…) no saben de la escala. Apps: las de antes más *Agenda* (`Quests.agenda()`: 7 días con `day_header` y entradas; filas «h|», «a|título|detalle», «e|»), *Mapa* (señal `map_requested`; `WorldScreen` cierra el móvil y abre el mapa) y *Música* (`Music.songs()`, `Music.pin(path)`: modo `pinned` que gana a día/noche pero no al combate; `""` lo quita). *Ajustes* lista `Ajustes.visibles()` y después `SETTINGS` (acciones: guardar, salir).
- **Subida de nivel**: `GameState.add_xp` devuelve además `before`/`after` (`combat_stats(id)`: atributos con los puntos al azar y entrenados, y PV/PM máximos) cuando sube. `LevelUpPanel.show_in(padre, resultados)` (`src/ui/components/level_up_panel.gd`) enseña a quien haya subido y espera a que se cierre; lo llaman `CombatView._show_result` (antes de poder continuar), `DungeonRun.explore_xp` y la primera incursión (`mundo_incursiones.gd`). Si nadie sube, vuelve al momento.

### Scripts externos (`tools/`)

Scripts **externos** (Python, Node, git…). `tools/modelos/carpeta.py` + `.github/workflows/modelos.yml`: carpeta de modelos en GitHub Releases (`modelos-enemigos/-objetos/-personajes/-escenarios/-otros`, fuera del historial): copia `assets/models` con nombre `enemigo-<naturaleza>-<id>.glb`/`objeto-<id>.glb`, renombra lo que suba el usuario (corrige prefijos mal escritos), borra lo subido que repite el nombre de un modelo del juego (queda solo el animado) y lista cada carpeta; cada hora y al cambiar los modelos. Desde Claude Code no se pueden crear ni editar releases (403): solo con la acción. `tools/traduccion/`: traducción automática (ver «Idiomas y traducciones»). `tools/assets/organizar.sh`: copia ordenada de las imágenes en `~/Documents/assets-game` del usuario (Personajes, Enemigos/<tipo>, Ubicaciones/<lugar>/<momento>)

**Reglas:** Tiene `.gdignore`: Godot no lo ve. No poner escenas aquí. Si cambias nombres o rutas de imágenes, el organizador las clasifica por las convenciones del README.

### Herramientas en Godot (`src/tools/`)

**Herramientas que corren en Godot**: `texture_studio`, `editor_mazmorras` (vive en su rama, ver «Herramientas en ramas»), `editor_relieve`, `editor_mapa`

**Reglas:** Se abren con F6 o desde el menú de inicio (solo desde el editor). Guardan dentro del proyecto. `editor_mapa` también pone los fondos de cada ubicación (copia a `assets/backgrounds/<id>[_<franja>]`; `LocationBackdrop` los lee sin importar si se ejecuta desde el editor).

### Comandos de escena (puesta en escena desde el diálogo)

`Story.fondo(id)` (otro fondo mientras dura la conversación; `""` vuelve al
del sitio), `Story.entra(id)` / `Story.sale(id)` (retrato de la derecha),
`Story.efecto(nombre)` (`Story.SCENE_EFFECTS`: temblor, destello, negro, vuelve)
y `Story.esperar(seg)`. Se escriben como `$> Story.efecto("temblor")` en los
`.dialogue` y Dialogue Manager espera a que terminen. Los ejecuta `Story.stage`
(WorldScreen se registra en `_ready`: `scene_background`, `scene_enter`,
`scene_leave`, `scene_effect`; `ConversationView.stage_enter/stage_leave`; el
fondo vuelve al cerrarse la vista, señal `closed`). Sin `stage` (mazmorra) no
hacen nada. Las incursiones ya tiemblan así (`temblor`, `incursion_2_aparece`).
`negro` y `vuelve` funden solo la ubicación (`_fade_room`), no la cortina de
`SceneRouter`: esa está por encima de todo, taparía el cuadro de diálogo y
bloquearía los clics (la grieta se quedaba en negro).
Pon la puesta en escena en el diálogo, no en código: el editor de escenas la
muestra como bloques. Si añades un efecto, añádelo a `SCENE_EFFECTS` y a
`WorldScreen.scene_effect` (el editor lee la lista de `story.gd`).

### Editor de escenas (web) y paridad con el juego

El antiguo editor de diálogos (misma carpeta y rama) ahora es el **editor de
escenas**: lista con títulos legibles (`# titulo: …` en el cue, que solo usa
el editor: `motor.parseFile` lo lee en `cue.title`; si no hay, `humanize` del
nombre interno, con el día real delante: `dia8_clase` → «Día 8 · clase»; los archivos
`capitulo1_<parte>` se rotulan con `FILE_PART`), ordenada por `orden.js` (`Orden.buildSections`) en grupos plegables (acordeón: `S.folded`, guardado en `localStorage` «plegadas»). `orden.js`
lee el guion de `src/data/capitulo1/` (`STEPS`, `PLANS`, `MORNINGS`) y `ChapterDB.GUIDED_DAYS`
(convierte los `const` de GDScript a JSON): los **días** en orden con su fecha; dentro, «★ Obligatorio»
en orden cronológico (despertar con guion, escenas de los pasos siguiendo `next`, desayunos y lo que
saltan con `=>`) y luego cada personaje con lo de ese día (su plan primero, por franjas; luego sus
escenas con `flag dia_N` o un flag de un plan de ese día); después la historia sin día fijo (planes
sin día por fase, incursiones y grieta, entrenamiento, generales, mazmorra, anécdotas) y cada
personaje con sus tipos en orden fijo (`Orden.TYPES`: Clases, Conocerse, Charlas, Confianza,
Planes, Móvil, Incursiones y grieta, Ligar y citas, Pareja…, Peleas, Encuentros); dentro de un tipo,
lo general primero y luego por fase, día, franja y etapa, y si empatan, el orden del archivo. Si
cambian las rutas o el formato de esos datos, actualiza `orden.js` (y `srcPaths` de `app.js`). Pantalla de escena con
«Cuándo sale» en una frase, bloques (diagrama + barra para añadir líneas,
respuestas y comandos de escena) y «Avanzado» con lo técnico; y **▶ Ver
escena** (`openPlayer`, recorre el cue con `walkScene` y pinta fondos de
`assets/backgrounds`, retratos y efectos desde raw.githubusercontent).

`docs/editor-dialogos/` es una app web de una página (móvil y escritorio) que
lee los `.dialogue` de GitHub, edita las reglas `# cuando:` y el texto, simula
qué cue elige el juego y guarda en `main` con un commit (token de GitHub del
usuario, guardado solo en su navegador; el mensaje lleva `[contexto-ok]`).

- `motor.js` es una **réplica exacta** del selector (`src/systems/story_rules.gd`:
  `candidates`, `_check`, `_score`, `parse_criterion`; constantes en `src/autoload/story.gd`) y lee fases, ánimos,
  tramos, dimensiones, pesos y personajes del propio código (`game_state.gd`,
  `social.gd`, `story.gd`, `character_db.gd`): si cambias esas constantes, el
  editor las recoge solo.
- **Si cambias cómo elige Story** (condiciones, pesos, desempates, sintaxis de
  `# cuando:`), cambia `motor.js` igual y pasa la prueba de paridad, que
  compara ambos en cientos de situaciones al azar:
  ```bash
  GODOT=/ruta/a/godot tools/editor_dialogos/paridad.sh 1000
  ```
  Debe terminar en «diferencias: 0». Funciona también en macOS (usa `timeout`
  solo si existe). El lado Godot es la escena
  `tests/paridad/paridad.tscn` (escena y no `-s`, para que existan
  los autoloads).
- `motor.parseFile`/`serializeFile` reescriben solo los cues editados: un
  archivo sin cambios sale idéntico byte a byte.
- **Menciones**: `#alude=<id>` (o `id|id`) en una opción de Ren hace que el
  mencionado, si está presente, reaccione con peso completo
  (`Social.on_choice`, `Social.MENTION_TAG`; se lee en
  `ConversationView._choices_from`). Las réplicas del aludido van en bloques
  `if Story.present("<id>")`. Ver `personajes_y_relaciones.md`.
- **Opciones con condición** (Dialogue Manager): `- Texto [#tags] [if Story.has_conflict("plan") /]`
  solo sale si se cumple. `flujo.js` la separa en `cond` y el formulario de
  opción del editor la muestra como «Solo sale si…».
- **Opciones por persona**: `[#persona, #afecto>=15, ...]` + `{persona}` en el
  texto repite la opción por cada personaje con ficha que cumple los filtros
  (`Social.person_candidates`; excluye a Ren, a quien pregunta y al
  interlocutor). `Story.persona` guarda la elegida. El editor web replica los
  filtros en `personCandidates` (app.js): si cambias unos, cambia los otros.
  Las fichas tienen `identity.gender`, `identity.generation` y, las madres,
  `identity.age` (Mamá 41, madre de Kenji 44).
- `flujo.js` convierte el texto de un cue en un árbol por sangría (líneas,
  opciones `- `, variantes `%`, `if`, `$>`, `=>`) para el diagrama editable de
  la conversación, y lo reescribe cambiando solo las líneas editadas. Los 423
  cues actuales se reconstruyen idénticos; si añades sintaxis nueva de
  Dialogue Manager a los diálogos, comprueba que `Flujo.kind` la reconoce.

### Depuración en el juego

`DebugRelations` (`src/screens/movil/debug_relations.gd`): en la app Relaciones
del móvil, tocar a un personaje abre barras para editar sus relaciones (hacia Ren
u otro) y su ánimo en directo. Solo con `OS.is_debug_build()` (editor o
exportación con depuración); al cerrar guarda la partida.

`Bitacora` (`src/systems/bitacora.gd`): registro de lo que pasa entre los
personajes en frases sencillas, en la pestaña **Salida** de Godot al jugar desde el
editor (`OS.is_debug_build()`; las pruebas lo apagan con `Bitacora.on = false`).
Formato `[Día 9 · tarde] Área: frase.` Áreas: Relación (lo que siente cada uno por
Ren tras cada interacción), Tejos, Celos, Pareja, Cita, Cuernos, Despecho, Entre ellos (lo
de cada noche en Bonds), Secretos. Para añadir una línea: `Bitacora.nota("Área",
"Frase")`, con `Bitacora.who(id)` (nombre de verdad), `Bitacora.dims(cambios)`,
`Bitacora.why(motivo)` y `Bitacora.kind(carácter)`.

### Gestos de los retratos

`CharacterDB` `faces` = retratos alternativos (`<id>_<gesto>.png`); `ConversationView`
elige cara por etiqueta de línea `[#cara=…]`, reacción a la opción
(`Social.on_choice` devuelve los cambios por persona; `Social.displeasure`) o
ánimo (`MOOD_FACES`), y `CharacterSprite.change_texture` hace la transición.
La cara de la línea manda mientras se dice: las reacciones de los presentes
(`_react`) refrescan con `_line_face` y no la pisan.
Ren no tiene gestos (decisión del usuario, por ahora). Los personajes con gestos
hoy son Kenji, Shiori, Akane, Rika (enfado, sorpresa) y Yuna (enfado, incomodo).
`CharacterDB.preload_faces` los carga en segundo plano al aparecer en la charla.

En el editor web: `motor.js` lee `portrait`/`faces` de `character_db.gd` y
`FACES`/`FACE_TAG` de `conversation_view.gd`; el formulario de línea tiene un
selector de gesto con miniaturas de `docs/editor-dialogos/caras/`. Las genera
la publicación con `tools/editor_dialogos/miniaturas.sh` (en local, solo para
ver caras nuevas en el editor sin publicar). Las funciones de `Story` que valida el editor
también se leen de `story.gd` (`cfg.storyApi`): no hay lista a mano.

### Combate

- `SkillDB` (datos y fórmulas) + `Battle` (lógica, devuelve eventos) + `CombatView` (anima). Las habilidades son declarativas: `ops` (`damage`, `heal`, `status`, `self_damage`, `recover_pm`, `cleanse`, `reveal`) y los estados (`SkillDB.STATUSES`) llevan banderas y valores por aplicación. Si añades una habilidad, usa esas piezas antes de tocar `Battle`.
- Todo se calcula por fórmula para el nivel exacto (1..60): PV, PM, daño, curación, coste y valores escalables `[base, cada, paso]`. **Todos empiezan en el nivel 1** (decisión del usuario) y suben con EXP (`ProgressionDB`, `GameState.level_of`/`grant_xp`; ver `experiencia_y_niveles.md`). Los atributos de las fichas son los de nivel 1 y crecen con `ProgressionDB.stats_at` (referencia `10 + floor((L−1)/2)`, multiplicada por atributo con `combat.growth` de cada ficha: Yuna, taekwondo, FUE y AGI ×1,6; Shiori INT ×1,8…). **Ren** (`growth: "random"`) es equilibrado (11 en todo) y gana 2 puntos al azar por nivel (`levels[id].gains`, `GameState._roll_gains`) más lo entrenado (`GameState.stat_bonus`, fase de preparación); `Battle._make_fighter` suma `GameState.stat_extras`; las criaturas toman el nivel de la zona (`Battle.new(..., enemy_level)`, `DungeonMap.creature_level`).
- Vista: cada golpe se anima según su tipo con `AttackFx` (naturaleza de la habilidad, o la de la criatura en su ataque básico; «fisico» para el básico del grupo). Si añades una naturaleza, añade su dibujo ahí. Los estados se marcan con `StatusBadges` (color por `origin` del estado) en `EnemyPlate.statuses` y `CombatantCard.statuses`, que rellena `CombatView._update_status_tags`; además, los estados negativos de un rival se dibujan animados sobre su retrato (`CharacterSprite.set_statuses`, `STATUS_FX` → uniformes `fx_*` de `src/ui/shaders/status_fx.gdshaderinc`, incluido en `character_glow.gdshader`): si añades un estado negativo, dale su efecto ahí.
- **Pantallas anchas y táctil**: `DungeonScreen` y `CombatView` se maquetan sobre 1920×1080 y reparten el ancho de más (`_extra`, `_layout` al cambiar de tamaño): el visor crece, la columna derecha y la cabecera se pegan al borde. `App.is_touch()` (y `App.force_touch` para probar) muestra la cruceta de la mazmorra y quita la línea de teclas; en combate, elegir rival es `State.TARGET` con el marco lima (`_start_targeting`, `_set_target`, `_confirm_target`, `_draw_target`; rectángulo opaco con `CharacterSprite.content_rect`): un toque en un rival lo marca y otro en el marcado confirma; ningún toque actúa solo (los comandos siempre abren su fila de opciones).
- **Tiendas y armas**: `ShopDB` (`pidl`, `wez_delta` con `stock` que no se repone, `GameState.shop_stock`) + `ShopPanel` (`src/ui/components/`; `GameState.buy`). Máximo `ItemDB.MAX_STACK` (7) de cada objeto: `GameState.add_item` devuelve cuántos caben, `has_room`. Armas = ItemDB `weapon` {skill, range}; `GameState.weapons` (quién lleva cuál, fuera del inventario), `equip`, `weapon_of`; `Battle._make_fighter` añade su habilidad `arma_*`; `CharacterDB.gear` muestra el arma de la partida. El Pidl: `LocationDB` `shop` (acción Comprar, tecla C) y `unlock_phase` (no sale en el mapa hasta esa fase). Wez y Delta: `src/systems/merchants.gd` (`Merchants`): en el túnel de Leganés Norte (`punto_2`, «Túnel tren», creado en el editor del mapa; `ShopDB` `location`) tras `exploracion_1`, al azar por franja y día (`here_now`, semilla fija por franja); `WorldShops.shop_here`/`open_shop` (escenas `wez_delta_*` en `capitulo1_*.dialogue`, armas para `Merchants.carriers`). En la mazmorra, las armas se dan desde Objetos (`DungeonScreen._choose_weapon_carrier`).
- **Capturador** (fase 8): `Capture` (`src/systems/capture.gd`; precios y probabilidad provisionales ahí), objeto `capturador` (en `grieta.json`, **provisionalmente** en la planta 0 delante de la entrada, 3,4, para probarlo; su sitio previsto es la planta 2, 13,-26), `GameState.capturer` {charged, ready_day, by} y `captured` [{id, day}]. Comando `capture` de `CombatView` (bloqueado sin carga o contra personas), `Battle.capture` (evento `capture`). Reparar: `WorldShops.repair_capturer` (casa, tecla R) y acción `reparar` del menú del personaje (`Capture.can_repair`, `WorldShops.ask_repair`); `Capture.on_new_day` en `WorldTime.go_to_next_morning`. Primera captura: flag `primera_captura_pendiente` (id de la criatura). En la grieta, `DungeonCaptive.first_capture_here` reproduce `primera_captura` al acabar el combate (la criatura habla y pide que no la maten), la deja en la sala del punto de guardado (`DungeonCaptive.safe_room_spot`, `Capture.leave_captive` → flag `criatura_cautiva` {id, map, level, cell, day}) y lleva allí al grupo (`DungeonExplorer.relocate`). La criatura es una cosa `DungeonMap.CAPTIVE` que no está en el JSON: la pone `DungeonCaptive.place_captive` al entrar; *Hablar* (`captive_spoken`) da `cautivo_espera` o, otro día, `cautivo_interrogar`. Fuera de la grieta sale al volver a la calle (`WorldShops.first_capture_scene`). La mazmorra tiene su propia `ConversationView` (`src/screens/conversacion/conversation_view.tscn`, la misma escena que instancia `world_screen.tscn`) con velo oscuro (`DungeonCaptive.play_talk`). Fase `captura` al salir de la grieta con él (`DungeonRun.exit`).
- **Habilidades de inicio**: cada ficha lleva `combat.skills` (básicas BIO `bas_*` + `BIO-03`) y su `attack` realista, sin armas (nadie empieza con armas: se comprarán a Wez y Delta; `gear.arma` vacío); ya no se reparten al azar. Opciones del combate: descripción completa en `OptionTooltip` (`src/ui/components/`, `CombatView._hook_tip`). Op `reduce_cd` (Pausa, evento `cooldown`) y estado `animado`.
- **Grupo de hasta 4** (Ren + `Battle.ALLIES` = `ally`/`ally2`/`ally3`; `Battle.new(..., ally_ids)` y `CombatView.setup(ids, ally_ids, ...)` aceptan un id o una lista). Reglas de `CombatView.setup`: `basic_only`, `retreat` (retirada forzada, `Battle.should_retreat`: <35 % PV del grupo o <15 % de uno; `retreated()`, resultado «RETIRADA») y `no_restore` (sin objetos que curen). EXP: `GameState.grant_xp(ids, xp, fallen)`: caídos `FALLEN_SHARE`, los que no van `ProgressionDB.bench_share` (afecto por Ren, hasta 50 %). *Analizar* necesita el escáner (`ItemDB.SCANNER`, antes resonador; ya no se lleva desde el principio).
- **Hasta 3 rivales** (`Battle.FOES` = `enemy`/`enemy2`/`enemy3`, `Battle.is_enemy`, `alive_foes`, `enemy_turn(who)` + `end_round`; `Battle.new(..., ids, ..., enemy_level, boss)`; `CombatView.setup(ids, ...)` los pone en fila con `_layout_foes` y pide objetivo con `_show_foe_targets`). En la mazmorra, la cosa del mapa lleva `group` (escolta) y `boss`.
- **Tiers de criaturas**: `combat.tier` en la ficha y `CharacterDB.ENEMY_TIERS` (PV, atributos, daño), `BOSS_PV_MULT`, `GROUP_SCALE` (menos PV y daño por criatura en grupo). Las habilidades de una criatura son de su tier o menos (las básicas sin tier = tier 1). Tier 2: Oni, Tiranosaurio, Fauces, el escuadrón mecánico (`squad_boss`/`_goliath`/`_snipe`/`_speed`/`_supp`, con ataques propios `esc_*` en `SkillDB`, solo criaturas; estados `orden` y `blindado`; aún sin colocar en mapas) y Centinela (jefe de la grieta: el mecha con orugas; la Torreta cuelga del techo con `hover`; las criaturas de la grieta son casi todas mecánicas: el capítulo 1 es «full mech»). Ajustados con combates simulados a petición del usuario; si los tocas, vuelve a simular.
- Compatibilidad por etiquetas (`SkillDB.NATURE_TAGS`, o `combat.tags`): se comprueba antes que la probabilidad.
- Turnos: la vista llama a `Battle.start_turn(who)` antes de cada actuación (pierde el turno o acción forzada). Los estados puestos sobre quien actúa no cuentan su turno de uso (`fresh`).
- Comprobación (no balance): muestras N1/N20/N40/N60 y costes del documento contra `SkillDB`, reglas de la sección 4.C y combates al azar para ver que nada se rompe. No ajustes números por simulación sin que el usuario lo pida.
