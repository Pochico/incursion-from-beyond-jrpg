# Incursion From Beyond

JRPG híbrido con novela visual, ambientado en un mundo cotidiano y ligeramente futurista atravesado por entidades **biológicas, mecánicas, digitales, psíquicas y místicas**. Referencias: *Persona*, *Shin Megami Tensei*, *Digimon* y el cyberpunk.

![Menú de inicio](docs/capturas/menu_inicio.webp)

## Versión de pruebas para móvil

- **Jugar en el navegador** (también en el móvil): https://pochico.github.io/incursion-from-beyond-jrpg/pruebas/
- **APK para Android**: no se sube al repositorio; se genera desde la rama `pruebas-movil` y se entrega aparte.
- Se genera desde la rama `pruebas-movil` (controles táctiles en la mazmorra, «atrás» de Android, orientación horizontal). Ver `CLAUDE.md`.

## Requisitos

- [Godot 4.7](https://godotengine.org/download) (versión estándar, sin .NET).
- Al clonar, activa los hooks de git del proyecto (una vez por copia):
  ```bash
  git config core.hooksPath .githooks
  ```
  Impiden subir cambios sin actualizar el contexto de `CLAUDE.md` (ver ese archivo).

## Cómo ejecutarlo

1. Abre Godot → **Importar** → selecciona `project.godot`.
2. Pulsa **F5** (ejecutar proyecto). Arranca en el menú de inicio.

Desde terminal:

```bash
godot --path .
```

### Controles

| Acción | Teclado | Mando |
|---|---|---|
| Navegar / elegir personaje | Flechas | Cruceta / stick |
| Confirmar / avanzar diálogo | Enter / Espacio | A |
| Abrir / cerrar mapa | **M** | Y |
| Cerrar menú o mapa / volver al título | Esc | B |
| Pantalla completa | F11 / Alt+Enter | — |

El ratón también funciona: pasar por encima selecciona y el clic confirma (también para avanzar el diálogo).

## Qué se puede jugar (v0.3.0)

1. **Menú de inicio** → «Nueva partida», «Continuar», «Cargar partida», «Opciones», «Salir». Hay **4 ranuras de guardado** (`user://partida_1.json` … `_4.json`; `SlotPicker`): «Nueva partida» pregunta en cuál (y si ya tiene una, si la sobrescribes), «Continuar» carga la que se guardó más recientemente y «Cargar partida» deja elegir; cada ranura dice la fecha del juego, la franja, el sitio, el nivel de Ren y cuándo se guardó. El guardado automático va siempre a la ranura en uso. Las partidas de prueba también preguntan ranura. La partida de antes de las ranuras (`partida.json`) pasa sola a la ranura 1.
2. **Capítulo 1, semana de la vuelta a clase (días 1 a 7, del lunes 7 al domingo 13 de septiembre de 2026)**. Primer día de 2.º de Bachillerato (`capitulo1_vuelta.dialogue`, cues `vuelta_*`). Los días con guion (`ChapterDB.GUIDED_DAYS`: el 1 y el 8) tienen su propio despertar y pasos: un aviso dice el objetivo, en el mapa solo se puede ir a ese destino (los demás responden «Ahora no») y no hay combates ni gente suelta por el mapa.
   - **Día 1**: Mamá te despierta para el primer día; Kenji escribe que en su clase hay novedades. *Instituto*: Rika te ha guardado sitio y te cuenta el verano; Shiori le corta y Rika le contesta (la primera pullita entre ellas); la tutora avisa de que Matemáticas II con 2.º A (la de Kenji) empieza el lunes siguiente. A la salida, Kenji te cuenta que sale con **Yuna** desde las fiestas de Butarque y que es nueva en el instituto, en su clase. En casa, Mamá y la lista de libros.
   - **Días 2 a 7**: planes opcionales, como los de la semana siguiente: *Comprar los libros con Rika* (Parquesur; te habla de su amiga Nanami), *Sacarse el carnet de la biblioteca con Shiori* (Egaleo; el club de lectura de Sora), *Escuchar lo que ha grabado Kenji en verano* (Ribera; Takumi rapeará encima), *Historia a primera hora* (Rika y Shiori, a la gresca), *Pipas en Colinas* (Kenji, Rika y Shiori: ya conocen a Yuna de la optativa), *Comer con mamá, que libra* y *Recreativas con Kenji y Rika* (la chica de la chupa del mostrador, que aún no conoces). Mensajes sueltos de Mamá y Kenji.
   - **Clases** (`School`, `profesora.dialogue`): de lunes a viernes, sin contar los días con guion, al despertar sale *Objetivo: ve a clase*. Al llegar al instituto por la mañana hay clase con la tutora (Matemáticas), que se acuerda de todo de primero: el móvil de Rika (tres veces, o dos y una calculadora), el libro de leyendas de Shiori bajo la mesa, Kaito de delegado otra vez, Emi medio dormida por los directos, Ren durmiendo a última hora, Kenji en la ESO, y antiguos alumnos como Sayuri o Daisuke. Los días 2, 3 y 5 tienen su propia clase; los demás, una al azar. Después pasa la mañana sobre negro y el día avanza a mediodía. Un plan en el instituto por la mañana (*Historia a primera hora*, *Matemáticas II*) cuenta como la clase del día. Faltar, de momento, no tiene consecuencias.
   - **Yuna** no sale por el mapa hasta el día 8 (`from_day` en CharacterDB) y hasta entonces Ren no la conoce (`stranger_name` «Novia de Kenji»). Rika y Shiori la conocen el jueves en la optativa (plan fijo sin Ren, `LifeDB.FIXED`).
   - **Día 8 (lunes 14 de septiembre)**, día con guion (los cues siguen llamándose `dia1_*`). Despiertas con la alarma; Kenji te escribe al móvil. *Objetivo: ve al instituto*.
   - *Instituto*: Kenji pregunta qué tal el finde (si presumes de una cita, eliges con quién entre quienes te tienen afecto ≥ 15: Kenji se parte si es su madre y no se lo cree con las demás; cuando llega la aludida al aula reacciona a su manera, y en Parquesur Kenji vuelve sobre ello); llega Yuna, su novia, le abraza por la espalda y **Kenji os presenta** («Ren, Yuna. Yuna, Ren»; desde ahí sale su nombre y está en Relaciones, `Story.introduce`; su número hay que pedírselo); luego llegan Rika y Shiori y entra la profesora («Sentaos... toca aprender a derivar»). Kenji: «Qué coñazo». Shiori: «Espabila, que al final no llegas a selectividad». Fundido a negro, suena el timbre y quedan para ir a las camas elásticas. Mates II es la única asignatura en la que juntan las dos clases, por eso Kenji está en el aula.
   - *Objetivo: ve a Westfield Parquesur con el grupo*. Camas elásticas, fundido y despedida.
   - *Objetivo: vuelve a casa*. «Buah... Estoy hecho polvo.» Ren se duerme.
   - Las escenas están en `src/dialogue/capitulo1_*.dialogue` y los pasos en `src/data/capitulo1/pasos.gd` (por `ChapterDB`).
3. **Días 9 y 10 (martes y miércoles)**: juego libre con **planes que alguien propone** y que no son obligatorios. Cada mañana tiene su propio despertar en negro (la nota de Mamá en la nevera el martes, la lluvia el miércoles; después de la incursión, el móvil lleno de mensajes; después de la reunión, el grupo renombrado «Cloacas FC»). Después llegan al móvil los mensajes de quien propone cada plan y unos avisos violetas con los **planes de hoy** («Has quedado» / «Sin contestar»). Si vas al sitio en esa franja, se juega la escena (y pasa la franja). Las invitaciones se **contestan** (ver «Invitaciones y plantones» más abajo): si dices que sí y no vas, te lo reprochan.
   - **Martes**: *Matemáticas II* (Instituto, mañana; Rika te pide los ejercicios, la profesora te saca a la pizarra), *Charla de leyendas urbanas* con Shiori (Egaleo, día) y *Patinar en Bowls* con Kenji, Yuna y Akane (Bowls, tarde; Yuna te cuenta cuánto se preocupa Kenji por ti).
   - **Miércoles**: *examen sorpresa* (Instituto, mañana), *Vóley en Colinas* con Rika, Yuna y Kenji (día; Rika te pregunta cómo llevas lo de tu padre) y *Recreativas con Akane* (Westfield Parquesur, tarde; la máquina de baile rota).
   - **Jueves (día 11)**: hay que elegir. Por la mañana, **desayuno con Mamá** (libra; te propone cenar juntos con la tortilla de papá) y *Clase de Historia* (Rika por mensaje), donde Shiori y Kenji te proponen sus planes **en persona**. A mediodía coinciden *Hemeroteca con Shiori* (campus: la leyenda del cocodrilo de Butarque, que era una iguana llamada Paco) y *Comer en Westlake con Yuna* (tortilla, patos y lo mal que duerme Kenji). Por la tarde, *Parque sin móvil con Kenji* (Ribera: el tobogán, polos de limón) y *Tarde de tiendas con Rika* (Parquesur: vestidos, sombreros y uñas). Por la noche, *Concierto de Akane* (Las Ratas de Zarza, en el garito de la estación; Daichi, el batería) y *Cena con Mamá* (cómo conoció a papá en Butarque, la gorra del Lega). Mamá también escribe a mediodía y por la tarde. Después de cada plan, quien te invitó tiene una charla nueva. Estos son **primeros momentos**, ligeros: se conocen un poco más sin contar todavía lo importante.
   - **Segundos momentos** (`capitulo1_amistad.dialogue`, planes con `after_plan`): desde el viernes (día 12) y al menos un día después del primero, cada uno escribe para quedar otra vez, y ahí ya cuenta lo suyo. *La foto del abuelo de Shiori* (hemeroteca, mediodía: la estación de Zarzaquemada en 1976, firmada por T. Kurosawa, su abuelo, que tiene alzhéimer), *Comer en el bar de los padres de Yuna* (Zarzaquemada, mediodía: cuida de Haruto, quiere ser enfermera), *Pipas en Colinas con Kenji* (tarde: su padre se fue a Alemania; el vinilo era suyo), *Bubble tea con Rika* (Parquesur, de día o por la tarde: su hermana «la lista», el salón de uñas) y *Hacer compañía a Akane en las recres* (Parquesur, noche: trabaja de noche, vive con su abuela, su madre se fue). No tienen día fijo: si dices que sí, siguen en pie hasta que vayas. Los del fin de semana van después: *Cuidar de Haruto* pide el bar de Yuna; *Visitar al abuelo*, la foto; y *Cocido*, el turno de Akane.
   - **Fin de semana (días 12, 13 y 14)**: nada es obligatorio. **Viernes**: *Clase del viernes* (Kenji te propone el partido del Lega y Rika la fiesta del sábado, en persona) y *pizza* por la tarde (en las Cloacas después de la reunión; antes, en Westlake). **Sábado**: desayuno con Mamá bailando un pasodoble; a mediodía coinciden *Hacer la tortilla con mamá* y *Cuidar de Haruto con Yuna* (Colinas); por la tarde, *Partido del Lega* en el bar de los padres de Yuna (Zarzaquemada; si dijiste que irías con la gorra de tu padre, la llevas); por la noche, *Fiesta en Westlake* con Rika y Akane. **Domingo**: churros con Mamá; *Visitar al abuelo de Shiori* en la residencia de la Ribera (por la mañana; Rika está allí haciendo las uñas a las señoras), *Cocido en casa de la abuela de Akane* (mediodía, encima de la estación) y *Serie y manta con mamá* (noche). Hay mensajes sueltos cada día (Mamá, Akane, Kenji, Rika).
   - **Ren propone planes** a quien quiera: en el menú del personaje, *Quedar* (actividad y cuándo), o en el chat del móvil, *Proponer plan*. Actividades (`ChapterDB.REN_ACTIVITIES`): cine, recreativas, Westlake, Bowls, vóley en Colinas y biblioteca, para lo que queda de hoy o mañana. Cada uno contesta según lo que siente por Ren, el sitio y su ánimo (Mamá, siempre que esté libre), o dice que ya ha quedado si tiene otro plan a esa hora. Se puede invitar a varios al mismo plan. Al ir al sitio a su hora se juega la quedada (`quedada_<actividad>` + lo de cada invitado); si no vas, cada invitado te escribe y baja la relación, como en los demás plantones.
   - **Invitaciones y plantones** (`Invites`, `src/systems/invites.gd`): unos planes llegan **por mensaje** (al empezar el día o una franja concreta) y otros te los proponen **en persona** (al hablar con quien invita, o dentro de otra escena); si no os veis a tiempo, te escriben. Puedes contestar *me apunto*, *esta vez paso* o *ya he quedado para…* (si has aceptado otro plan a la misma hora). No es excluyente: puedes decir que sí a dos planes a la vez, pero solo irás a uno. Si dices que sí y no vas, en cuanto pasa su franja baja la relación (cada vez más si plantas a la misma persona: ×1, ×1,5, ×2… hasta ×3) y te llega un reproche al móvil; si lo contestas (*perdona*, *estaba en…*, *se me olvidó*) se cierra ahí; si no, te lo dicen en persona la próxima vez que habléis.
   - **La primera incursión** llega a partir del día 15, a solas con alguien del grupo (ver punto 10). Después, Kenji convoca una **reunión en las Cloacas** (aviso «Reunión en las Cloacas»; cualquier día, menos de noche). Allí están Kenji, Yuna, Rika y Shiori (y Akane, si Ren ya tiene su número; las Cloacas son `friends_only`). Ren cuenta lo que pasó; quien estuvo con él lo confirma (`Story.incursion_with`) y los demás no se lo creen. Al final se calman: seguir con lo de siempre, apuntar en el grupo lo raro y no ir solos de noche. La historia pasa a la fase `reunion`.
   - **Incursiones 2 y 3** (sucesos `incursion_2` e `incursion_3` de `ChapterDB.BEATS`): al menos un día después de la reunión y de la anterior, al **llegar** a un sitio que no es seguro donde hay alguien del grupo (Kenji, Rika, Shiori o Yuna). De golpe aparecen criaturas (provisional: un Engendro; luego dos Imps) y Ren lucha con ese compañero, que lleva 2 habilidades al azar. Cada una deja una pista hacia **Colinas**: un rastro de barro con semillas de parque (`pista_barro`) y las marcas que dejan las criaturas, todas hacia Colinas (`pista_colinas`); Shiori escribe después de cada una. Fases `incursion_2` e `incursion_3`.
   - **La grieta**: al día siguiente de la incursión 3, Shiori propone por mensaje *Buscar en Colinas* (no caduca; cualquier franja menos la noche). Allí siguen el barro hasta los pinos y encuentran **la grieta**: Ren y Kenji se asoman, ven un pasillo de metal con maquinaria y una docena de ojos rojos de máquinas que les apuntan, y salen corriendo. La historia pasa a la fase `grieta`. Desde entonces Colinas tiene otra descripción, un fondo propio si existe `assets/backgrounds/plaza_grieta.png` (o por franja) y la acción **La grieta** (tecla G) para mirarla; entrar llega más adelante.
   - **Preparación** (fase `grieta`): **entrenar** con actividades de cada sitio (tecla F o, con alguien del grupo, *Entrenar juntos* en su menú): vóley en Colinas (Fuerza), camas elásticas en el Parquesur (Agilidad), «La mazmorra de lo grotesco» en casa por la tarde o la noche (Resistencia), leer en Egaleo (Inteligencia), guerra de nerf en Bowls (Técnica) y zombis en tinieblas en las Cloacas por la tarde o la noche (Voluntad). La primera vez Ren solo cae en que le puede venir bien; después cada estadística sube +1 una vez por semana (y al compañero también, que gana afecto). Mientras, el grupo se pone nervioso: Akane y Kenji se impacientan, Rika y Yuna se asustan y Shiori lo prepara todo (ánimos, mensajes y tres charlas de cada uno según los días). Desde **La grieta** Ren puede decidir entrar; si no, el séptimo día el grupo se planta en casa. Para entrar hay que **avisar por mensaje** a quien quieras que venga: estando en Colinas junto a la grieta, en el chat del móvil de Rika, Yuna, Kenji o Shiori sale *Avisar: vente a la grieta* (hasta 3; el aviso vale para esa franja). Luego, en **La grieta**, sale quién ha llegado y se puede entrar con ellos; sin avisar a nadie, no se entra. Ren siempre va. El día límite el grupo se planta en casa y el equipo se elige allí mismo.
   - **El Pidl** (fase 7; sale en el mapa desde la fase `escaner`, sitio seguro): supermercado con **Comprar** (tecla C): Pochicola ¥900, Chocopolvos ¥1.000, Tiritas ¥400 y Pilas ¥700 (provisionales: para poder comprar pero no ir cargado). Pantalla `ShopPanel` con lo que llevas (máximo 7) y el dinero. En la tienda está el **dependiente** (`dependiente_pidl`, solo *Hablar*; frases en `dependiente_pidl.dialogue`).
   - **Wez y Delta** (fase 7): después de la primera exploración de la grieta, a veces están en el **túnel de Leganés Norte** («Túnel tren», la ubicación `punto_2` del editor del mapa): en cada franja de cada día, al azar (35 %, `Merchants`), nunca en un día ni a una hora fijos. Se ve «Al fondo hay dos tíos…» y la acción **Wez y Delta** (tecla C); la primera vez se presentan (escenas `wez_delta_*` en `capitulo1_*.dialogue`). Tienen retrato (`assets/characters/wez.png` y `delta.png`; Delta, con máscara de gas). Venden armas caras y pocas, que no se reponen: Tabla de madera (2, ¥4.000), Bate viejo (¥7.000), Tubería oxidada (¥9.000) y Pistola de airsoft (¥18.000). Al comprar un arma se elige quién la lleva (Ren, Rika, Yuna, Kenji o Shiori) o se guarda; en la mazmorra, desde **Objetos**, se le puede dar a otro (la que llevaba vuelve al inventario). Nadie empieza con armas. Si ya no les queda nada, no vuelven.
   - **Capturador** (fase 8): está en la grieta, **por ahora justo delante de la entrada** (planta 0, casilla 3,4) para probarlo; su sitio previsto es la planta 2, al fondo del ala que se alcanza bajando a la planta 1 y volviendo a subir. Salir con él pasa a la fase `captura`. En combate, **Capturar** muestra cada criatura con su probabilidad (más fácil cuanto más débil; los jefes no caben) y gasta la única carga salga bien o mal. Para recargarlo: en casa, **Reparar capturador** (tecla R, ¥3.000 y una franja), o pedírselo a alguien del grupo desde su menú (**Arreglar capturador**, ¥6.000, te lo devuelve a la mañana siguiente). La primera vez que capturas algo, nada más acabar el combate la criatura **habla** desde el capturador y pide que no la maten: no sabe mucho, pero lo que sabe lo puede contar (escena `primera_captura`); el grupo decide dejarla en la **sala de la terminal** (la del punto de guardado de la grieta) y aparecéis allí con ella. Se queda en su sitio (más pequeña, quieta) en las siguientes incursiones: *Hablar* con ella ese mismo día solo dice que esperará; en otra incursión toca el interrogatorio (`cautivo_interrogar`, por escribir). Valores provisionales.
   - **Partidas de prueba**: en el título, un botón por cada partida de `src/data/contenido/partidas_prueba/` (con su `titulo`). *Antes del capturador*: día 23 (29 de septiembre), fase `escaner`, en Colinas a mediodía junto a la grieta, con el escáner y sin capturador, el grupo a nivel 4. Para entrar, avisa por el móvil a quien quieras y pulsa *La grieta* (G). Se genera con `src/tools/partidas_prueba/antes_del_capturador.tscn`.
   - **La grieta** (fase 6): mazmorra con el grupo elegido. El mapa es `src/data/contenido/mazmorras/grieta.json` (el fondo de los combates, `assets/backgrounds/grieta_combate.png`). Hasta tener el escáner se entra **con lo puesto**: los objetos que curan no salen. **Retirada**: si el grupo baja del 35 % de sus PV entre todos o alguno baja del 15 % de los suyos, alguien dice de irse y salís sin perder nada (en combate o al cruzaros con una criatura). Si cae todo el grupo, se vuelve a la **entrada** y se pierde todo lo de esa incursión. El **escáner** está en el mapa; si no lo traéis de la primera, en la segunda alguien lo encuentra en la entrada. Al salir, la historia pasa a `exploracion_1` (o `escaner`, si ya lo tenéis). **EXP**: los que caen en un combate se llevan el 60 % y vuelven con 1 PV; los que no van, hasta el 50 % según su afecto por Ren.
   - **Conversaciones**: todos tienen charlas generales que no dependen del primer día, una propia del martes y otra del miércoles, una reacción si les dices que sí y los dejas plantados o si fuiste a su plan, y conversaciones nuevas tras la reunión (también por el móvil). Yuna ya tiene conversación completa (antes solo móvil) y está en Colinas con Kenji y Rika.
   - Planes en `ChapterDB.PLANS` (`src/data/tablas/chapter_db.gd`); escenas en `capitulo1_*.dialogue`; despertares en el cue `intro` de `general.dialogue`.
4. **Casa** (la habitación de Ren). La pantalla, la estantería y la cama tienen contorno: al pasar el ratón se resaltan y abren un menú con *Examinar*, que muestra lo que piensa Ren de cada cosa. Abajo a la derecha, el botón **(M) Mapa**. Desde el jueves, **Mamá** está en casa por la mañana y por la noche (`cast_when` en `LocationDB`); con ella solo se puede *Hablar*.
5. **Mapa**: elige cualquier ubicación (con clic en el rombo o en su nombre) y viajas a ella. Cada una tiene su propio fondo.
6. **Escenario**: cada ubicación tiene su gente, con una silueta brillante de su color. Al pasar el ratón o seleccionarlos con flechas se resaltan y muestran su nombre.
   - **Gente que Ren no conoce** (`Acquaintance`; quien tiene `stranger_name` en `CharacterDB`, hoy Akane): sale con un nombre genérico («Tía punki») y su menú solo tiene *Saludar* (cue `<id>_presentacion`). Después ya sale su nombre y el menú tiene *Hablar* (charlas cortas, `<id>_charla`) y *Pedir el número* (`<id>_amistad`): desde ahí está en Contactos, Mensajes y Relaciones, escribe y propone planes. Hasta entonces no aparece en el móvil, no escribe y sus planes no salen. También se la presentan en escenas (Kenji en Bowls, Rika en la fiesta: `Story.introduce`). Sin cues propios se usan `conocido_*` de `general.dialogue`.
   - *Plaza Mayor* (en el mapa, «Colinas»): Kenji, Rika y Yuna. *Campus* («Egaleo»): Shiori. *Westfield Parquesur*: Akane.
   - *Estación de Zarzaquemada* y *Parque de la Ribera* están vacías: no pasa nada al llegar (en el capítulo 1 solo hay los combates del guion y los de la grieta).
   - *Cloacas*: un canal subterráneo con una cascada en escalones. Es un lugar seguro (ahí no saltan las incursiones). Desde la primera incursión es donde se junta el grupo: Kenji, Shiori, Rika, Akane y Yuna (hasta 5 a la vez), cada uno **integrado en el fondo** con su pose y en su sitio (`cast_phase` en `LocationDB`). Resaltan solo al pasar el ratón; con clic se abre el menú (Hablar, Luchar, Ligar) y la conversación empieza solo al elegir.
   - *Westlake*: la terraza de tarima junto al lago del Parquesur (al lado de Westfield Parquesur en el mapa). Lugar seguro. Pueden estar Kenji, Shiori, Rika, Akane y Yuna (3 a la vez, se cambia en el editor del mapa), cada uno **integrado en el fondo** con su pose: Akane y Kenji sentados en la grada, Shiori de pie con sus libros, Rika apoyada en la barandilla y Yuna mirando el agua. Las poses salen de una ilustración de grupo: donde Akane tapa a Kenji, a Kenji le falta ese trozo (con los dos presentes no se nota).
   - *Instituto*: el aula de Ren, Rika y Shiori. Fuera de horario está vacía. Es un lugar seguro: ahí no saltan las incursiones.
7. **Menú de interacción**: *Hablar*, *Luchar*, *Ligar* o *Cita*.
   - *Hablar*: conversación larga con opciones de diálogo. Cada opción tiene un estilo (franco, bromista, reservado...) y los presentes reaccionan por detrás según su personalidad.
   - **Gestos**: el retrato del interlocutor cambia de cara (enfado, sorpresa, incomodidad) con un fundido breve, un saltito si se sorprende y una sacudida si se enfada. Manda, por orden: una etiqueta en la línea del diálogo (`Rika: ¿Desde cuándo? [#cara=sorpresa]`; `[#cara=normal]` la quita); su reacción a la última opción de Ren (si le sienta mal o le asusta, se le nota durante sus dos líneas siguientes); y su ánimo, si es intenso (irritado → enfado; ansioso o triste → incomodidad). Si un personaje no tiene ese gesto, sale con la cara normal.
   - *Luchar*: el personaje acepta el reto → fundido → **combate** → comentario de la pelea (distinto si ganas o pierdes).
   - *Ligar*: respuestas cortas y distintas para cada personaje.
   - *Cita*: eliges sitio (Westfield Parquesur, Bowls, Colinas, Egaleo o Cloacas). Acepta o no según lo que siente por Ren, su ánimo y lo que le gusta el sitio. Si dice que no, dice por qué: no le apetece hoy, mejor otro sitio, tiene pareja o no siente lo mismo. Si acepta, fundido al sitio, cita con opciones y pasa la franja. Al final de una cita que va bien te pregunta «¿qué somos?» y podéis empezar a salir.
   - **Mentiras**: algunas respuestas de Ren son mentiras («me puse malo», «estuve en casa»). Quien está delante y sabe la verdad te cubre si te aprecia más a ti que a quien engañas, o te delata si no. Lo que cuela queda como secreto: por la mañana, quien lo sabe y prefiere al engañado se lo cuenta, y luego te lo echa en cara. Si quedas con alguien a espaldas de tu pareja, te pregunta dónde estuviste (confiesas, mientes o te escabulles). Lógica en `src/systems/lies.gd`.
   - **Sucesos de relación**: parejas nuevas, rupturas y enfados graves (un golpe fuerte a la relación de una vez) quedan en el registro de acontecimientos con quién lo sabe; cada mañana se lo cuentan los amigos. Los enfados con Ren duran hasta hacer las paces o una semana. Lógica en `src/systems/relation_events.gd`.
   - **Su vida sin Ren** (`NpcLife`, `src/systems/npc_life.gd`; datos en `src/data/tablas/life_db.gd`): cada día los del grupo **quedan entre ellos** (de 1 a 2 planes entre semana, de 2 a 3 el finde: recreativas, tiendas, Westlake, Bowls, vóley, biblioteca, conciertos). Si vas a ese sitio a esa hora, los ves allí (y no en su sitio de siempre); si quedas tú con alguno a esa hora, se viene contigo. A veces el que organiza se trae a **un amigo suyo que Ren no conoce**, un *extra* (Daichi, el batería de Akane; Nanami, amiga de Rika; Sora, del club de lectura de Shiori; Takumi, que rapea con Kenji; Hana, del taekwondo de Yuna): se hacen amigos, se pelean o salen con alguien del grupo. **Si llegas al sitio de un plan a su hora, te los encuentras**: te saluda alguien que te conoce (momento `encuentro`, con `generico_encuentro` de respaldo) y te presenta a los extras (`<id>_encuentro`; las veces siguientes, `<id>_encuentro_otra`), una vez por plan. A los extras **no se les habla directamente**: solo salen en esas escenas y en el sitio del plan, sin menú (Sora, cuando tenga retrato), y Ren los conoce, pero nunca tiene su número. En cada plan hablan **cada uno a su manera** (un estilo al azar según su carácter y su ánimo: bromista, cortante, sarcástico, cariñoso…) y los demás reaccionan según su ficha, igual que con Ren; cuenta también si les **gusta cómo es el otro** (`likes_in_people`), si se lo pasan bien con el plan (`likes`) y alguna chispa según **a quién le atrae cada uno** (`attracted_to`). Si dos llegan al límite, **se pelean**: no coinciden en el mismo sitio ni van juntos a un plan (tampoco a los de Ren: «¿Va Shiori? Paso»), hasta que se les pasa. Al día siguiente alguien del plan te lo cuenta a veces por el móvil, y las peleas y paces te las cuenta un tercero. En los diálogos, las **líneas de los demás también tienen estilo** (`Kenji: Pues vale. [#cortante]`): los presentes reaccionan hacia quien habla.
   - **Números de teléfono** (`Acquaintance`): que te presenten a alguien no es tener su número. Los que conoces salen en **Relaciones** del móvil; en **Contactos** (y en mensajes y planes por el móvil) solo los que te han dado el número. A quien no te lo ha dado se lo puedes pedir desde su menú (*Pedir el número*): te lo da si le caes lo bastante bien para lo **accesible** que es (`access.numero` de su ficha, movido un poco al azar en cada partida; Emi se lo da a cualquiera, a Kaito le cuesta). Si dice que no, hasta el día siguiente no se le puede volver a pedir. A Yuna te la presenta Kenji el día 8, pero su número lo tienes que pedir tú.
   - **Fidelidad** (`Fidelity`, `src/systems/fidelity.gd`): cada uno es **fiel**, **normal** o **infiel** (`identity.fidelity` de su ficha). Con pareja, el fiel no acepta una cita de nadie (tiene que romper antes), el normal solo si ya iba a dejar a su pareja (la deja antes) y el infiel acepta **a escondidas** (un lío). Los infieles con pareja también se lían con otros, y si salen con Ren, a espaldas de Ren. Cada noche la pareja engañada se puede enterar: si es del grupo, lo deja y se enfada (también con Ren, si el lío era con él); si es Ren, alguien se lo cuenta por el móvil y lo habláis (`<id>_hablar_cuernos`: lo dejas o no). También cuenta lo **accesible** que es cada uno para salir con alguien (`access.pareja`). Fieles: Kenji, Shiori, Kaito, Sora y Hana; infieles: Rika, Emi, Nanami y Takumi; el resto, normales.
   - **Compañeros de clase nuevos**: **Kaito** (delegado, nadador, serio; le cuesta dar el número) y **Emi** (streamer, sarcástica y lanzada; infiel). Ren no los conoce al principio («Compañero/Compañera de clase»). Salen en el instituto entre semana por la mañana y hacen planes con el grupo sin Ren. Diálogos en `kaito.dialogue` y `emi.dialogue`.
   - **Entre ellos**: cada noche las relaciones entre los que se conocen (el grupo y sus amigos) se mueven un poco (cada par tiene un rumbo sorteado al empezar: unos se acercan, otros se distancian). Pueden empezar a salir entre ellos (según a quién le atrae cada uno: Rika y Akane son bisexuales en sus fichas; Yuna, Kenji, Shiori y los demás, no), dejarlo por desgaste o **dejar a su pareja por otra persona** que les gusta más (Yuna puede acabar con otro chico, o Rika con Akane). Si alguien con pareja se está pillando por Ren, su pareja lo nota: se pone triste o se enfada, te lo cuenta, y la pareja se puede romper (o deja a su pareja por ti). Lo nuevo te lo cuenta alguien por el móvil y los implicados tienen su escena. Lógica en `src/systems/bonds.gd`; diseño en «Relaciones entre ellos» de `personajes_y_relaciones.md`.
   - **Escenas de confianza**: tres por personaje (Kenji, Yuna, Rika, Shiori, Akane) que salen al hablar por segunda vez en un día cuando le caes lo bastante bien; cada una cuenta algo más personal.
   - **Respuestas del móvil**: al contestar «Me apunto», «Ya he quedado» o «Esta vez paso», cada personaje responde con una frase al azar de las suyas.
   - **Parejas**: Kenji y Yuna empiezan juntos. Si Yuna (o Kenji) siente bastante por Ren, acepta la cita y deja a su pareja, con consecuencias para el grupo. Con pareja, cada mañana te escribe; si pasas días sin verla, no vas a sus planes o quedas con otra persona, te puede dejar (te lo dice al despertar). También puedes cortar tú desde la conversación. Lógica en `src/systems/romance.gd`; diseño en `personajes_y_relaciones.md` («Citas y parejas»).
8. **Conversación**: el protagonista (Ren) siempre a la izquierda, el interlocutor a la derecha, sobre el mismo fondo de la ubicación. Botones *Saltar* y *Auto*.
9. **Combate** (por turnos, prototipo; valores pendientes de prueba de combate):
   - **Nivel 1 para todos**: Ren, compañeros y criaturas empiezan en el nivel 1, con atributos de referencia (~10). PV = 100 + 10·nivel + 5·RES (Ren y compañeros: 165) y PM = 35 + 3·nivel + 2·máx(INT, VOL) (58). Las criaturas tienen un **tier de poder** (`CharacterDB.ENEMY_TIERS`, valores provisionales): tier 1, PV normales y −10 % de daño; tier 2 (Oni, Tiranosaurio, Fauces, el Centinela y el escuadrón mecánico: Squad Boss, Goliath, Snipe, Speed y Supp), ×1,7 PV y +1 a todos los atributos. Sus habilidades son de su tier o menos (las básicas de cada naturaleza cuentan como tier 1). Un **jefe** (`boss` en el mapa) lleva además ×1,25 PV.
   - **Combates de hasta 3 rivales** (`Battle.FOES`: `enemy`, `enemy2`, `enemy3`): salen en fila, más pequeños, cada uno con su placa (la del jefe dice «JEFE»). Al atacar, usar una habilidad de un objetivo o una granada, se elige contra quién con el **marco lima** (esquinas y etiqueta «Acción · Rival», como lo de delante en la mazmorra): empieza en el de más a la izquierda; ←/→ o un clic/toque en otro lo cambia, y Enter, volver a pulsar la opción o tocar al marcado confirma (Esc vuelve). El comando y la opción elegidos se quedan marcados. Cada rival actúa en su turno; la guardia dura hasta que acaban todos. Al caer uno, se apaga y los demás siguen; se gana cuando caen todos, y la EXP y el dinero se suman. En grupo, cada criatura (menos el jefe) tiene menos PV y pega menos (`CharacterDB.GROUP_SCALE`: ×0,85 con dos, ×0,7 con tres). *Analizar* se usa sobre un rival.
   - **Atacar** → ataque básico gratis: 0,75 × daño base con FUE contra RES (~31–35 a nivel 1).
   - **Habilidad** → las del personaje, con su coste en PM y su recarga, que crecen con el nivel según fórmula (sin tablas ni interpolación). **Básicas de inicio** (BIO, flojitas, una mezcla por personaje; ataque básico realista de cada uno): Nadie lleva armas al empezar (se comprarán a Wez y Delta). Ren *Puñetazo* + *Puñete*, *Respiro* y *Apoyo moral*; Yuna *Patada de hacha* + *Puñete*, *Doble patada* y *Pausa*; Kenji *Codazo* + *Puñete*, *Apoyo moral* y *Recobrar el aliento*; Rika *Tortazo* + *Apoyo moral*, *Respiro* y *Recobrar el aliento*; Shiori *Rodillazo* + *Recobrar el aliento*, *Pausa* y *Apoyo moral*; Akane *Patada de pogo* + *Puñete*, *Respiro* y *Pausa*. *Respiro* recupera PV, *Recobrar el aliento* PM, *Pausa* resta un turno de espera a las demás, *Apoyo moral* sube un 10 % la FUE de alguien del grupo. Las **armas** dan una habilidad más, sin espera, a quien las lleve: *Tablazo* (tabla de madera), *Batazo* (bate viejo), *Tuberiazo* (tubería oxidada, puede aturdir) y *Disparo* (pistola de airsoft, a distancia, con TEC). Al elegir una opción (teclado o ratón), su descripción completa sale en un cuadro encima (`OptionTooltip`). Catálogo: las 32 por tipo (PSY, ARQ, BIO, CYBER, MECH, con tier 1–5) de `docs/diseno/habilidades_tiers.md`, las 10 intrínsecas de `habilidades_1.md`, las básicas de inicio, las de arma y los 12 ataques del **escuadrón mecánico** (`esc_*`, solo criaturas, tier 2, valores provisionales): *Pisotón sísmico* y *Bombardeo* (en área), *Rayo del ojo*, *Obús perforante*, *Tiro certero*, *Ráfaga de garras* y *Embestida* (golpes fuertes de un objetivo), *Pulso EMP* (área, puede interrumpir), *Fijar objetivo* (el siguiente ataque contra él hace +25 %), *Orden de ataque* (+20 % de daño a los suyos), *Blindaje* (−25 % de daño recibido a los suyos) y *Reparación en campo* (cura a los suyos).
   - **Efectos**: daño en área, daño y curación por turnos, potenciadores y penalizaciones de daño (máximo ×2,5 combinado), reducciones (máximo 70 %, la guardia incluida), precisión y esquiva (máximo 85 %), perder el turno (aturdido, interrumpido, desactivado, excorporado), inmunidad (Proyección astral, Excorporar), Empatía (reparte el daño a medias), Dominio por bando, acción al azar (Adivinación), limpiar estados, recuperar PM y costes en PV (nunca matan: dejan 1 PV).
   - **Compatibilidad**: cada personaje tiene etiquetas (tejido, materia, metal, electrónica, datos, mente, vista, oído; por defecto, las de su naturaleza). El veneno no afecta a máquinas, *Inutilizar dispositivo* solo a electrónica, *Deslumbrar* necesita vista... Si no se puede usar, la opción sale apagada con el motivo.
   - **Objeto** → lo que llevas que sirve en combate: *Pochicola* (empiezas con 3; restaura 80 PV), *Tiritas* (40 PV), *Chocopolvos* (30 PM) y *Granada táctica* (120 de daño al rival, sin elegir a quién; la guardia del rival la reduce). Los que curan preguntan a quién del grupo se le dan. Como mucho se llevan **7 de cada cosa** (`ItemDB.MAX_STACK`): lo que no cabe no se coge. El rival lleva una Pochicola y la usa cuando va bajo de vida.
   - **Defender** → reduce a la mitad el daño hasta tu siguiente turno.
   - **Analizar** (con el escáner) → eliges un rival y descubre **una cosa suya al azar**: sus PV, sus PM, su naturaleza, un atributo o una habilidad (`Bestiary.scan`). Volver a usarlo descubre otra; una vez por turno de cada uno y sin gastar el turno. Lo descubierto se queda para siempre (la placa muestra los PV en cuanto se saben). A una persona, le ve los PV.
   - **Huir** → te rindes (cuenta como derrota).
   - **Animación por tipo de golpe** (`AttackFx`): ataque básico del grupo, tajo doble en aspa; *Biológico*, tres zarpazos y salpicadura; *Mecánico*, destello, ondas expansivas y chispas (sacude más); *Digital*, fallo de imagen con franjas, bloques y retícula; *Psíquico*, anillos ondulados que se cierran y estallan; *ARQ*, un sello con estrella que se dibuja y una columna de luz. Sale sobre el rival o sobre la ficha de quien recibe el golpe; el ataque básico de una criatura usa su naturaleza.
   - **Estados a la vista** (`StatusBadges`): bajo la placa del rival, pastillas con cada estado y sus turnos, del color de su origen (lima biológico, cian tecnológico, rosa psíquico, violeta arquetípico; rellenas si perjudican, con borde si ayudan). Si tiene uno perjudicial, la barra de PV late con ese color. En las fichas del grupo, rombos sobre el retrato y el retrato teñido y latiendo si hay un estado perjudicial, además de la pastilla de arriba.
   - **Estados sobre el rival**: cada estado perjudicial se ve animado sobre el retrato de la criatura (shader `status_fx.gdshaderinc`): burbujas de veneno, moco verde que gotea (corrosión), manchas amarillas (ácido), regueros rojos (sangrado), destellos y estrellas sobre la cabeza (aturdido), cortes y colores separados (interrumpido), apagado en gris (desactivado), anillos cian (inmovilizado), blanco quemado (deslumbrado), imagen ondulada y doble (desorientado), rejilla de datos (expuesto), ondas violetas (disonancia) y humo oscuro con el contorno morado (maldición). Aparecen y se van con un fundido.
   - La *Tensión* es solo visual por ahora. Datos en `CharacterDB.combat`, fórmulas y catálogo en `SkillDB`, lógica en `Battle`.
   - **Ficha de estado**: en «Estado» solo salen los estados que tienes (violeta, negativos; lima, positivos) o «Normal». Al pasar el ratón por uno aparece un tooltip con qué hace, los PV que quita o da por turno y los turnos que le quedan. Los textos están en `SkillDB.STATUSES`.
   - **Recompensa**: al ganar, recibes ¥ = nivel de la criatura × 120, con un +15 % por cada nivel que la criatura te saque y un −15 % por cada nivel que tú le saques (mínimo, el 10 %). Ejemplos: misma altura, nivel 15: ¥ 1.800; criatura 10 niveles por encima: ¥ 4.500; 10 niveles por debajo: ¥ 180. Se ve bajo «VICTORIA» y se suma a la cabecera. Constantes en `Battle.REWARD_*`.
10. **Primera incursión** (suceso `incursion_1` de `ChapterDB.BEATS`, ver `StoryBeats`): **desde el día 15**, la primera vez que Ren está **a solas con uno de su grupo** (Kenji, Rika, Shiori o Yuna): al hablar con él en un sitio donde no hay nadie más, o al terminar un plan con él solo. Si el día 17 aún no ha pasado, Kenji le cita a solas en Bowls por la tarde para escuchar su base nueva (plan `kenji_a_solas`), y al terminar salta. La conversación se corta con un temblor y aparece una criatura, elegida al azar en cada partida:
   - **Tiranosaurio mutante** (Digital, tier 2): *Corrupción de datos*, *Deslumbrar* y *Depuración*.
   - **Oni** (ARQ, tier 2): *Manifestación arcana*, *Marca funesta*, *Maldecir* y *Bendecir* (a otra criatura del grupo).
11. **Otras criaturas** (incursiones del guion y la grieta; en el capítulo 1 no hay combates al azar fuera de la mazmorra): las dos anteriores y además
   - **Engendro** (Psíquico, tier 1, una manifestación de la rabia): *Choque mental* y *Disonancia*. Tiene cuerpo pero no tejido vivo: no se envenena ni sangra.
   - **Turbina** (Mecánico, tier 1): *Impacto cinético* y *Chispazo*.
   - **Crawler** (Mecánico, tier 1): torreta cuadrúpeda. *Proyección de fragmentos* y *Chispazo*.
   - **Imp** (ARQ, tier 1): *Marca funesta*.
   - **Querubín** (ARQ, tier 1): *Manifestación arcana*.
   - **Troyano** (Digital, tier 1): *Corrupción de datos* y *Depuración*.
   - **Torreta** (Mecánico, tier 1): cañón que cuelga del techo. *Proyección de fragmentos* y *Chispazo*.
   - **Centinela** (Mecánico, tier 2, **jefe de la grieta**): mecha con orugas, cañón rotativo y un ojo rojo. *Proyección de fragmentos*, *Impacto cinético*, *Latigazo de cable* y *Servopatada*.
   - **Fauces** (Biológico, tier 2) y **Gusano** (Biológico, tier 1): criaturas de carne, con ficha y modelo pero sin sitio en el capítulo 1 (que es todo mecánico).
   - La naturaleza que antes se llamaba «Místico» se muestra ahora como **ARQ** (arquetípica: mitos, símbolos y leyendas encarnados). En el código sigue siendo `mystic`.
12. **Combate de la primera incursión**: Ren y quien estaba con él, **solo con lo básico**: *Atacar*, *Defender* y *Huir* (*Habilidad*, *Objeto* y *Analizar* salen apagados; regla `basic_only` de `CombatView.setup`). Si ganan, **los dos suben un nivel** (aviso «Ren y Kenji suben al nivel 2»); si pierden, la historia sigue igual, sin la subida. Cada miembro del grupo elige su acción en su turno (la ficha activa se resalta) y después actúa el rival. Fuera de la incursión, el primer combate contra una criatura sigue dando al compañero 2 habilidades al azar.

En combate, los comandos (*Atacar*, *Habilidad*, *Objeto*...) se eligen con clic o con el teclado; pasar el ratón por encima solo cambia la opción resaltada del submenú.

**Franjas del día**: el día tiene cuatro franjas (*mañana*, *día*, *tarde* y *noche*), que se ven en la cabecera de la fecha (`GameState.TIME_SLOTS`). Las actividades pasan a la siguiente: la clase (mañana → día) y las camas elásticas (día → tarde), marcadas con `advance_time` en `ChapterDB`. La **cama** de casa tiene, además de Examinar:
- **Siesta**: pasa una franja (de noche, equivale a dormir);
- **Dormir**: hasta la mañana siguiente, desde cualquier franja.
Durante un objetivo del guion la cama responde «Ahora no». Al pasar al día siguiente sale una animación (`DayTransition`): un reloj corre hasta las 7:00 y la hoja del calendario cambia de número y de día de la semana.

**Móvil («Terminal»)**: botón *T Terminal* abajo a la derecha, junto a *Mapa* (o tecla T). Solo se abre explorando, nunca en combate ni en conversación. Oscurece la escena y muestra la hora, el clima y las apps sobre el fondo de pantalla (`assets/phone/fondo.png`, con un velo oscuro para que se lea la interfaz). Se navega con ratón o flechas + Enter; *Esc* o el botón «<» vuelven atrás y *T* o un clic fuera lo cierran.
   - *Contactos*: Kenji, Rika, Shiori, Yuna y Mamá, y Akane cuando Ren tiene su número (ver «Gente que Ren no conoce»). Al elegir uno se abre el chat y puedes **saludar**: Ren escribe y el contacto responde tras un «escribiendo...». La respuesta sale del selector de diálogos (momento `movil` en el `.dialogue` de cada uno) y cambia según su ánimo, la relación, si ya le has escrito hoy y si pasó la incursión. Si el contacto **espera respuesta** (una invitación o un reproche por un plantón), en vez de *Saludar* salen botones con las respuestas; lo que os decís sale de `<id>_movil_plan` / `<id>_movil_plantado` en su `.dialogue`. Si no espera nada, salen *Saludar* y *Proponer plan*.
   - *Mensajes*: solo aparecen las conversaciones que ya existen, de la más reciente a la más antigua. Se guardan en la partida.
   - *Relaciones*: cómo está cada personaje con Ren: el tramo (Hostil, Fría, Neutral, Cercana o Íntima), su ánimo de hoy, barras de afecto, confianza y respeto, y además atracción, miedo, asco o resentimiento si destacan. Salen Kenji, Rika, Shiori, Yuna, Mamá, la madre de Kenji y Akane cuando ya es amiga. **Depuración** (ejecutando desde el editor o en una exportación con depuración): al tocar a alguien se abre un panel con barras deslizables (ratón o dedo) para cambiar en directo lo que siente por Ren u otro personaje («Hacia»), su ánimo y la intensidad; al cerrar se guarda la partida.
   - *Inventario*: los objetos que llevas, con cantidad y descripción.
   - *Equipo*: arma, accesorio y módulo de Ren y sus compañeros (de momento solo se muestran; no afectan al combate).
   - *Ajustes*: **Salir al menú principal** (pregunta, guarda la partida y vuelve al título; útil en el móvil, sin tecla Esc).
   - *Criaturas* (`Bestiary`): solo salen las que has **derrotado** (ganando; huir, perder o retirarse no cuenta) o **capturado**. Al elegir una se abre su **ficha**, como la pantalla de estado del combate: imagen, nivel, naturaleza, PV/PM, atributos y habilidades, con «??» o «???» en lo que no sabes. La primera victoria contra cada una descubre **una habilidad al azar** (en el resultado del combate sale «Nueva en Criaturas»); el resto se descubre escaneándola. Si está **capturada** se ve todo, con el marco dorado y una estrella («Capturada»).
   - *Inventario*: tocar el escáner recuerda dónde se usa (mazmorra y combate).
   - *Misiones* (`Quests`), en dos apartados: **Misiones** (lo que hay que hacer: el objetivo del guion en curso, *Ve a clase* los días lectivos por la mañana y decidir si entráis en la grieta, con los días que quedan) y **Planes de hoy** (los propuestos, los que has aceptado y los tuyos, con dónde, cuándo y si están sin contestar).

**Pantalla de estado**: en combate, clic en una ficha del grupo (o *Tab*, para quien está eligiendo) abre la pantalla del personaje. Muestra la ilustración en grises, el nivel, la naturaleza, los PV y PM, los atributos, las habilidades con su detalle (potencia, objetivo, recarga) y los estados alterados. La pestaña *Historia* cuenta quién es. Se cambia de miembro con las miniaturas, las flechas o AvPág/RePág, y se cierra con la X, *Esc*, *Tab* o un clic fuera.

![Combate](docs/capturas/combate.webp)

| | |
|---|---|
| ![Objeto](docs/capturas/combate_objeto.webp) | ![Victoria](docs/capturas/combate_victoria.webp) |
| ![Derrota](docs/capturas/combate_derrota.webp) | |

| | |
|---|---|
| ![Escenario](docs/capturas/escenario.webp) | ![Interacción](docs/capturas/interaccion.webp) |
| ![Conversación](docs/capturas/conversacion.webp) | ![Opciones](docs/capturas/conversacion_opciones.webp) |
| ![Introducción](docs/capturas/intro.webp) | ![Mapa](docs/capturas/mapa.webp) |

### Pendiente

- ✅ Interfaz de combate (prototipo 1 contra 1).
- ✅ Habilidades (42, con tiers y escalado por nivel) y grupo de dos.
- ⬜ Combate por naturalezas y asimilación. De la experiencia, lo marcado [PENDIENTE] en `docs/diseno/experiencia_y_niveles.md` (habilidades por nivel, crecimiento propio de cada personaje, nivel por planta en el editor).
- ⬜ Interfaz de estado de personaje.
- ⬜ Mapa y fondos definitivos (los actuales son provisionales, generados por código).
- ✅ Guardado automático y «Continuar» (al llegar a una ubicación y tras cada interacción), con 4 ranuras.
- ⬜ Opciones.
- ⬜ Relaciones, ánimo y cansancio de los personajes ([borrador](docs/diseno/personajes_y_relaciones.md)).
- ⬜ Sistema de naturalezas y asimilación ([documento de diseño](docs/diseno/sistema_de_naturalezas_y_asimilacion_parte_1.md)).
- ⬜ **Arreglar los diálogos** (apuntado por el usuario el 7-12-2026):
  - Las respuestas largas de Ren se salen de los cuadros de opción: hay que ajustar el texto al cuadro (o el cuadro al texto).
  - Los nombres de los sitios salen como genéricos: «Vamos a Colinas» en vez de «Vamos a las Colinas», como si fuera un nombre propio. Hay que nombrarlos bien (con su artículo, o con un nombre de verdad) y **lo decide el usuario** sitio por sitio antes de tocarlo.
- ⬜ Retrato de Sora (`assets/characters/sora.png`; ya declarado: en cuanto exista, sale en el sitio del plan). Kaito, Emi, Daichi, Nanami, Takumi y Hana ya lo tienen. Ver «Personajes» más abajo.

## Mapa 3D de Leganés

El mapa del juego (tecla **M**) es un modelo 3D de Leganés generado por código a partir de OpenStreetMap. Es como una maqueta: va recortada en rectángulo y tiene base, así que no asoma nada por los lados. Lleva una capa gris por encima y los rombos de las ubicaciones en 2D. Arriba se ven el día y la franja (mañana, día, tarde o noche).

- **Vista**: sale siempre recta (norte arriba) y con el mapa entero; la distancia se calcula sola.
- **Zoom**: rueda, pellizco o las teclas **+ / −** acercan hacia el ratón, y arrastrando te mueves. Con el teclado, el mapa sigue a la ubicación elegida.
- **Etiquetas** colocadas para no pisarse (a la derecha, a la izquierda, arriba o abajo del rombo); al tocar, gana la etiqueta y luego el rombo más cercano. Botón **✕** para cerrar (en táctil no hay tecla M).
- **Cambios del editor**: al abrir el mapa se relee `src/data/contenido/mapa3d.json` si ha cambiado, así que lo que guardas en el editor se ve aunque el juego ya esté abierto.

- **Luz según la franja del día**: cada franja usa una hora (mañana 8:00, día 13:00, tarde 19:30, noche 23:00). La luz se mezcla poco a poco entre cuatro momentos:
  - *Amanecer*: luz blanca y baja.
  - *Día*: luz alta.
  - *Atardecer*: luz anaranjada y rasante, con sombras largas.
  - *Noche*: luz global azul oscura y ventanas encendidas en los edificios.
- **Datos**: `assets/map/leganes.json` (edificios con altura, calles, zonas verdes, agua y vías, en metros). Cómo se regeneran: `tools/maps3d/README.md`.
- **Código**: `src/map3d/`:
  - `CityBuilder` construye las mallas (recorte, base y luces de las ventanas);
  - `CityMap` monta cámara, luz y marcadores;
  - `MapConfig` guarda los ajustes en `src/data/contenido/mapa3d.json` y calcula la luz de cada hora.
- **Editor**: abre `src/tools/editor_mapa/editor_mapa.tscn` en Godot y pulsa **F6**. La vista tiene la misma proporción que el mapa del juego.
  - **Ubicaciones**:
    - elige una en la lista y haz clic en el mapa para colocarla; los marcadores también se pueden arrastrar;
    - **Nombre** y **Descripción** cambian lo que se ve en el juego;
    - **+ Nuevo punto** crea una ubicación nueva. Al ir allí se ve el fondo genérico y, como no hay nadie, salta un combate;
    - **Personajes a la vez**: cuántos personajes puede haber como mucho en la ubicación seleccionada (0–6; por defecto 3). Debajo dice quién puede estar. Si pueden estar más de los que caben, cada franja del día se eligen al azar los que caben (siempre los mismos durante esa franja). Se guarda en `capacity` de `mapa3d.json`; lo aplica `LocationDB.cast`, que usan el escenario y quién está presente en las conversaciones.
    - **Fondo**: una fila por momento (Cualquier momento, Mañana, Día, Tarde, Noche) con miniatura, «Elegir…» (selector de archivos del sistema, que empieza en `~/Documents/assets-game/Ubicaciones/<lugar>/<momento>` si existe) y «Quitar». La imagen se copia al momento como `assets/backgrounds/<id>.png` o `<id>_<franja>.png` (PNG, JPG o WebP), sustituyendo la anterior; no hace falta Guardar. El de una franja tiene prioridad; sin ninguno sale el fondo provisional. Vale también para los puntos nuevos (`punto_N`).
    - **Quitar** borra solo la posición;
    - **Borrar** la quita del mapa: un punto nuevo se elimina del todo, y una ubicación del juego pasa a «Borradas del mapa», desde donde se puede **Recuperar**;
    - la casa y los destinos de la historia (instituto y Westfield Parquesur) no se pueden borrar;
    - las ubicaciones sin colocar salen con «(?)» en una posición provisional.
  - **Vista**: solo se guardan la **inclinación** y el **campo de visión**. Con el ratón puedes girar (clic derecho), hacer zoom (rueda o pellizco) y moverte (clic central, dos dedos o WASD) para trabajar, pero eso no se guarda. «Ver como en el juego» vuelve al encuadre del juego. También están aquí la intensidad y el color de la capa gris.
  - **Iluminación según la hora**:
    - «Ver a las» cambia la hora de la vista previa;
    - con los botones Amanecer, Día, Atardecer y Noche eliges qué momento editas: su hora, la dirección, altura, intensidad y color de la luz, la luz ambiente y cuántas ventanas se encienden;
    - las sombras se activan o desactivan para todo el día.
  - **Colores del modelo**: suelo, edificios, calles, aceras, zonas verdes, agua, vías, base de la maqueta y ventanas.
  - **Guardar** (o Cmd+S) escribe `src/data/contenido/mapa3d.json`.
- El minimapa del combate sigue usando el mapa provisional.
- Los datos son © colaboradores de OpenStreetMap (licencia ODbL). El crédito sale en la esquina del mapa.

## Herramientas

### Estudio de texturas (`src/tools/texture_studio/`)

Prepara imágenes como texturas de **suelo**, **techo** y **pared** para el dungeon crawler ([documento de diseño](docs/diseno/Diseno_Dungeon_Crawler_Godot.md)).

**Abrirlo:** ejecuta el juego desde el editor de Godot y pulsa **«Estudio de texturas»** arriba a la derecha del menú de inicio, o abre `src/tools/texture_studio/texture_studio.tscn` y pulsa **F6**. Solo funciona desde el editor, porque guarda archivos dentro del proyecto.

| Control | Qué hace |
|---|---|
| **Superficie** | Suelo / Techo (2 × 2 m, cuadrada) o Pared (2 × 2,5 m). Recorta la imagen a esa proporción. |
| **Resolución** | 256 / 512 / 1024 px por metro (suelo a 512 → 1024 × 1024 px). |
| **Repetible** | Mezcla los bordes para que la textura se repita sin costuras: en ambos ejes (suelo, techo) o solo en horizontal (pared). |
| **Zoom del recorte** | Arrastra la vista previa para elegir qué parte de la imagen usar; rueda para acercar. |
| **Simplificar** | Desenfoque previo que funde el ruido fino en manchas, para que el posterizado y las líneas sigan las formas grandes. |
| **Aplanado ← → Resalte** | Quita (−) o añade (+) saturación y contraste. |
| **Posterizado** | 0 = desactivado … 10 = 2 tonos por canal. |
| **Entintado** | 1 = sin líneas … 10 = todas las formas repasadas, estilo anime. Con grosor y color de línea (oscuro de cada forma o tinta). |

- **Comparar [C]** (mantener) muestra la imagen original. **Mosaico [T]** muestra la textura repetida en 3×3 para revisar costuras.
- **Guardar** escribe `assets/textures/<tema>/<superficie>/<nombre>.png` y, a su lado, un `.estilo.json` con los ajustes usados, para repetir el mismo estilo en otras texturas. **Guardar como…** permite elegir cualquier ruta.
- Puedes abrir imágenes con el botón o arrastrándolas a la ventana.
- Las medidas (casilla de 2 m, pared de 2,5 m, densidades) están en `src/data/tablas/texture_formats.gd` y las compartirá el editor de mapas.

![Estudio de texturas](docs/capturas/estudio_texturas.webp)

![Entintado](docs/capturas/texturas_entintado.webp)
![Posterizado](docs/capturas/texturas_posterizado.webp)
![Aplanado y resalte](docs/capturas/texturas_aplanado_resalte.webp)

### Editor de mazmorras (`src/tools/editor_mazmorras/`)

Dibuja mapas del dungeon crawler sobre un plano por casillas y los convierte en escenarios 3D ([documento de diseño](docs/diseno/Diseno_Dungeon_Crawler_Godot.md)). Usa las texturas del Estudio de texturas.

**Abrirlo:**
- **En el navegador (móvil o cualquier ordenador, sin Godot)**: `https://pochico.github.io/incursion-from-beyond-jrpg/editor-mazmorras/`. Abre y guarda las mazmorras de `main` en GitHub (cada guardado es un commit; pide el token de GitHub la primera vez, el mismo del editor de diálogos). En pantallas táctiles sale una barra sobre el plano: *Deshacer*, *Rehacer*, *Borrar* (lo que hace el clic derecho), *Mover plano*, zoom y *Encuadrar*; al probar el mapa, una cruceta. El Estudio de texturas y el relieve solo están en Godot.
- **En Godot**: el editor vive en la rama `herramientas/editor-mazmorras`; tráelo con `tools/herramientas/traer.sh`. Después, ejecuta el juego desde el editor de Godot y pulsa **«Editor de mazmorras»** arriba a la derecha del menú de inicio, o abre `editor_mazmorras.tscn` y pulsa **F6**.

| Herramienta | Qué hace |
|---|---|
| **Casillas [1]** | Clic izquierdo pinta (suelo y techo), derecho borra; se puede arrastrar. Las paredes del contorno salen solas. |
| **Muros [2]** | Clic en el borde entre dos casillas pintadas: muro. Clic derecho lo quita. Se puede arrastrar. |
| **Puertas [3]** | Clic en el borde entre dos casillas pintadas: puerta. Si ya hay una, la selecciona y se edita en «Selección»: estado inicial y objeto necesario (id del inventario). Clic derecho la quita. |
| **Texturas [4]** | Elige superficie (suelo, techo, pared) y textura de la paleta. La pared se pinta por cara: cada lado de un muro puede llevar una distinta. Clic derecho: vuelve a la del tema. Con «Suelo», **R** (o Mayús+R) gira el suelo de la casilla bajo el ratón, p. ej. para que una flecha apunte a la escalera. |
| **Inicio [5]** | Casilla de salida (en la planta que estás editando); clic otra vez para girar la orientación. |
| **Enemigos [6]** | Pone el enemigo elegido (los de `CharacterDB` con `enemy`) en una casilla; clic derecho lo quita. En el plano sale su cara; en 3D, su retrato de pie. |
| **Objetos [8]** | Deja en el suelo el objeto elegido (de `ItemDB`) con su cantidad. En el juego se coge desde la casilla de al lado. Clic derecho lo quita. |
| **Interruptores [9]** | Pone una palanca (bloquea el paso) o la selecciona. Con una seleccionada, clic en una puerta para vincularla o desvincularla: al accionarla, abre o cierra todas sus puertas. Clic derecho la quita. Una puerta puede marcarse como «Solo se abre con una palanca» o como **«Secreta»**: parece una pared más (en el plano, muro con trazos violeta) hasta que el jugador la examina con Usar; entonces se hunde y deja el paso abierto. **«Oculta»** (además de secreta): solo se encuentra con el pulso del resonador. |
| **Extracción [0]** | Clic en una casilla: zona de extracción segura (círculo cian en el juego y en el automapa). Saliendo desde ella el jugador se lleva lo conseguido en la incursión; la casilla de inicio ya lo es siempre. Clic derecho la quita. |
| **Luces** | Clic en una casilla: punto de luz (bombilla pequeña + luz puntual sin sombras) con los valores del panel: **color**, **potencia**, **alcance** (m), **caída** (cuánto se atenúa con la distancia: 1 normal, más = se apaga antes) y **altura**. Clic en una que ya está la selecciona y el panel la cambia en directo. En el plano, punto de color y su alcance en círculo. Clic derecho la quita. Puede compartir casilla con un objeto o un enemigo. |
| **Escaleras [7]** | Escalera que sube o baja hacia donde apunta la flecha (se entra andando en esa dirección). Crea la planta de arriba o de abajo si no existe, y la escalera de vuelta en la misma casilla. Clic otra vez para girarla, clic derecho la quita (con su pareja). Las de bajada sirven para volver a otra zona de la planta de abajo. |
| **Ascensor** | Cabina de ascensor en la casilla (en el plano, recuadro ámbar con dos flechas). Las cabinas en la **misma casilla** de distintas plantas forman un hueco, aunque se salten plantas: al entrar en una, el jugador elige a qué planta ir. Para que pida tarjeta, ponle delante una puerta con «Objeto necesario». Clic derecho la quita. |

- **Puertas de un solo lado**: en una puerta seleccionada, «Se abre desde» → «Solo desde el norte/sur/este/oeste». Desde el otro lado su consola sale en rojo y no se abre («No se abre desde este lado»); abierta, queda abierta como atajo. En el plano, flecha ámbar hacia el lado desde el que se abre.

- **Plantas**: «Planta» en el panel (▼ ▲, «+ Encima», «+ Debajo», «Borrar planta») o **Re Pág / Av Pág**. La planta de debajo se ve en gris para alinear. Solo se puede borrar la de arriba o la de abajo del todo.
- **Plano**: rueda o pellizco para el zoom, clic central o dos dedos para moverte.
- **Vista 3D**: muestra la planta que editas y se regenera con cada cambio. Clic derecho para girar, rueda para el zoom, «Techo» lo muestra u oculta.
- **Probar mapa [P]**: recorre el mapa en primera persona desde el inicio. W/S avanzar y retroceder, A/D girar 90°, Q/E paso lateral, Espacio abre o cierra la puerta de delante, Esc vuelve al editor. Al chocar con un enemigo (o pulsar Espacio delante) empieza el combate de verdad; si ganas, desaparece. Al entrar en una escalera cambias de planta; en un ascensor, vas a la siguiente planta del hueco (en el juego se elige).
- **Cmd/Ctrl+Z** deshace (cada trazo es un paso), **Cmd/Ctrl+Shift+Z** rehace y **Cmd/Ctrl+S** guarda en `src/data/contenido/mazmorras/<nombre>.json`. Hay un mapa de ejemplo (`ejemplo`): pasillo en L, puerta, sala con un Oni y escalera a una segunda planta con un pasillo y otro enemigo.

### Modo mazmorra en el juego (`src/screens/mazmorra/`)

- La única mazmorra es **la grieta** de Colinas (desde la fase `grieta`; se entra desde la acción **La grieta**, ver «Preparación»). No hay otra entrada desde el mundo.
- Al entrar empieza el **modo mazmorra** (`DungeonScreen`) con la interfaz del combate: cabecera, visor grande con la vista 3D, automapa en el hueco del minimapa, fichas del grupo, comandos (**Usar, Habilidades, Objetos, Escáner, Equipo, Mapa, Vista, Salir**) y barra de descripción y registro. En pantallas más anchas que 16:9 (móviles) el visor se estira y la columna derecha se pega al borde (también en el combate). El automapa grande se cierra con la **✕** de su esquina.
- **Equipo** (`Team`, valores en `TeamDB`, provisionales): al entrar (en la grieta), si tienes criaturas capturadas eliges **hasta 2** (una de cada especie; «Sin criaturas» para ir sin ellas). En el equipo caben **6** con Ren (hasta 3 personas y 2 criaturas), pero **luchan 4**: Ren y los tres primeros. Con **Equipo** ves quién lucha y quién espera y los cambias (solo fuera del combate); los que esperan conservan sus PV y PM. **Pueden negarse**: al entrar, una criatura puede no querer (más probable que acepte cuanto más nivel tenga Ren respecto a ella) y, en la grieta, una persona avisada también (cuanta más confianza con Ren, más acepta; el día límite no se echa atrás nadie; si se echan atrás todos, no se entra). Antes de cada combate, alguno de los que luchan puede **no querer pelear** esta vez y se queda fuera de ese combate («Kenji no quiere pelear esta vez»), con las mismas reglas. Las criaturas no hablan, no comentan y no suben de nivel.
- **Experiencia y niveles** ([diseño](docs/diseno/experiencia_y_niveles.md)): ganar un combate da EXP a quienes luchan (y la mitad a los compañeros que no están); también descubrir un pasadizo y llegar por primera vez a una planta. Las criaturas de la mazmorra tienen el nivel de su planta; en la calle, el de Ren. Al subir de nivel crecen PV, PM, atributos (+1 cada 2 niveles) y todo lo que calculan las habilidades. La victoria muestra «+ N EXP» y las subidas; la pantalla de estado, la EXP para el siguiente nivel.
- **Objetos de la mazmorra**: se ven en 3D, girando sobre una losa lima (modelos en `assets/models/items/<id>.glb`, reducidos con `tools/modelos/reducir_glb.py --max 512 --altura <m>`; sin modelo, la imagen `image` de `item_db.gd`, como la tarjeta, o una caja). Hay Pochicolas, Batidos Chocopolved, Granadas tácticas, tarjetas y **Cajas misteriosas**: al cogerlas eliges **Abrir ya** o **Guardar**. Las guardadas se abren cuando quieras desde *Objetos* en la mazmorra o tocándolas en el *Inventario* del móvil (sale un aviso con lo que traía). Cada caja trae siempre una **Batería del resonador** y además una cosa al azar (Pochicolas, un batido, una granada o ¥ 500; `loot_always` y `loot` de `item_db.gd`).
- **Criaturas que sueltan algo**: en el editor, «Suelta al morir» (`drop` en el mapa). Al vencerla, el objeto va directo al inventario. Si luego sales sin extraer y lo pierdes, la criatura vuelve para poder ganarlo otra vez.
- **Punto de guardado** (terminal con un rombo cian; herramienta «Guardado» del editor): se usa desde la casilla de al lado, guarda la partida y deja a salvo todo lo conseguido hasta ese momento (salir después sin extraer solo pierde lo de después). Al cargar, apareces en la calle, junto a la entrada.
- **Incursión**: los PV y PM del grupo no se recuperan entre combates (quien cae se queda con 1 PV); se recuperan al salir. Explorando se puede curar: **Objetos** (los que curan preguntan a quién del grupo se le dan; en combate, igual) y **Habilidades** (las que curan o recuperan PM, como Meditación o Voz celestial; gastan PM pero no turno ni recarga).
- **Extracción**: lo conseguido en la incursión (objetos cogidos y dinero de los combates) solo se conserva saliendo desde una **zona de extracción segura** (círculo cian; la entrada siempre lo es). Si pulsas **Salir** en otro sitio, una ventana avisa: «Si sales ahora perderás todo lo que hayas conseguido…» con **Salir** / **Continuar explorando**. Saliendo así, el inventario y el dinero vuelven a lo que había al entrar (lo gastado no se recupera) y los objetos vuelven a su sitio; puertas, palancas, criaturas vencidas y automapa se quedan como estaban. La partida no se guarda hasta salir.
- **Interactuar**: lo que hay justo delante (la puerta de ese borde, o la criatura, objeto o palanca de la casilla de delante) se recuadra en lima con una etiqueta («Abrir · Puerta cerrada», «Luchar · Imp», «Coger · Pochicola», «Accionar · Palanca»). Se usa con **clic encima**, **Espacio** o el comando **Usar**. Las criaturas también saltan al chocar con ellas; el combate es el de siempre y, si pierdes, retrocedes una casilla.
- **Luces del mapa**: puntos de luz puestos con el editor (`lights` de cada planta en el JSON). Para no cargar el renderizador (GL Compatibility da como mucho 8 luces por malla), solo se encienden las **6 más cercanas** al grupo que lleguen hasta él (`DungeonExplorer.MAX_MAP_LIGHTS`).
- **Puertas de seguridad**: dos hojas metálicas (imágenes `assets/dungeon/puerta_hoja_izq/der.png`) que se abren desde el centro hacia los lados. A la derecha de cada cara hay una **consola** (`puerta_teclado.png`) cuya pantalla y luz sobre el dintel se ponen **verdes** («> ACCESO») si se puede pasar y **rojas** («> BLOQUEADA») si falta la tarjeta o solo se abre con una palanca; cambian al coger la tarjeta o accionar la palanca. Con el cursor encima, la consola se recuadra aparte («Examinar · Consola de acceso»); al pulsarla avisa de que hace falta un dispositivo para hackearla (de momento no hay ninguno).
- **Grupo**: entras con los que elijas (hasta 3). Aparecen en las fichas de la derecha y luchan a tu lado en cada combate. **Clic en una ficha** (o **Tab**) abre su pantalla de estado, la misma del combate.
- **Comentarios**: el compañero habla de vez en cuando en el registro del visor, con su nombre y su voz: al entrar, al andar, ante una criatura, al coger algo, al cambiar de planta, ante una puerta cerrada, al accionar una palanca y, sobre todo, junto a una pared falsa (es la pista). Las frases están en `src/dialogue/mazmorra.dialogue` (un cue `mazmorra_<id>_<momento>` con una variante `%` por frase), así que se editan como cualquier diálogo, también desde el editor web; las lee `DungeonBanter`.
- **Paredes falsas**: delante de una, **Usar** la empuja y se abre un pasadizo.
- **Estilo visual de la mazmorra** (prueba; botón **Vista** o tecla **V**): pasa entre *Normal*, *PS2* (media resolución reescalada suave, filtrado bilineal, sin antialiasing, niebla azulada y algo de brillo) y *PS1* (~350×190 con píxeles nítidos, texturas sin filtrar y niebla cerrada). Solo afecta a la vista 3D de la mazmorra; dura lo que la sesión. Todo nativo de Godot (`src/dungeon/dungeon_look.gd`), sin shaders.
- **Escáner** (se encuentra en la grieta; antes no lo tiene nadie; está en Objetos y en la tecla **F**; también da el comando *Analizar* en combate, que sin él sale bloqueado; no se gasta, pero tiene **cargas**: cada incursión empieza con 3 y cada pulso gasta una; una **Pilas** dan 1 más; sin carga, te ofrece poner una batería; las cargas sobrantes no pasan a la siguiente incursión): con una **criatura justo delante**, la escanea (gasta una carga y descubre una cosa suya, como *Analizar*); si no, lanza un pulso rosado que sale del grupo y recorre 5 casillas a la redonda (en un pasillo se ve como un marco que se aleja por suelo, paredes y techo). Las paredes secretas sin abrir a su alcance brillan en rosa por los bordes (un marco suave; el centro, apenas teñido): más cuanto más cerca estabas (nivel 5 a una casilla, 1 a cinco; más lejos, nada). Una pared que brilla se recuadra como **«Inspeccionar · Pared que resuena»** y se abre al inspeccionarla. Las paredes **ocultas** solo se encuentran así: ni se pueden empujar a ciegas ni las comenta el compañero. Efecto en `src/dungeon/pulse.gdshader`; lo detectado se guarda en `detected` del estado de la mazmorra.
- **Escuadrón mecánico** (tier 2, el máximo de la grieta; fichas en `character_db.gd`, retratos `assets/enemies/squad_*.png`): **Squad Boss** (araña de cuatro patas con un ojo; *Pisotón sísmico*, *Rayo del ojo*, *Orden de ataque*, *Latigazo de cable*), **Squad Goliath** (tanque de artillería; *Bombardeo*, *Obús perforante*, *Proyección de fragmentos*), **Squad Snipe** (trípode con rifle; *Tiro certero*, *Fijar objetivo*, *Proyección de fragmentos*), **Squad Speed** (bípedo rapidísimo; *Ráfaga de garras*, *Embestida*, *Servopatada*) y **Squad Supp** (androide de apoyo; *Pulso EMP*, *Blindaje*, *Reparación en campo*, *Latigazo de cable*). Aún no están colocados en ningún mapa.
- **Música**: de día suena una canción del mundo al azar y, al acabar, otra (`assets/music/world/`: *Aqua Motif*, *Breezy Major Key*, *Bubble Logic* —dos versiones— y *Frutiger Aero Daydream*). De noche suena siempre *Bubbly Candlelight* (`assets/music/night/`). En combate, una de las de combate al azar y en bucle (`assets/music/combat/`: *Neon Rumble*, cinco versiones de *Neon Steel Clash* y *Wings of Void*); al acabar vuelve la de la franja. Cambia con un fundido. Para añadir canciones, déjalas en su carpeta (`Music`, `src/autoload/music.gd`).
- **Criaturas en 3D**: si existe `assets/models/enemies/<id del enemigo>.glb`, la criatura sale con ese modelo (a su tamaño, girándose para mirarte); si no, con su retrato plano. Tienen modelo el Oni, el Engendro, la Turbina, el Tiranosaurio, el Querubín, el Imp, el Troyano, la Torreta, el Centinela, Fauces, el Gusano, el Crawler y los cinco del escuadrón. La Torreta cuelga del techo con `hover`. Todos llevan un esqueleto estimado y una animación de reposo (`idle`) en bucle: respiran, miran a los lados y mueven brazos, colas, alas, pelo o cañones; cada criatura empieza en un punto distinto del bucle.
- **Controles**: W/S avanzar y retroceder, A/D girar, Q/E de lado, F escáner, M automapa, V vista, Tab equipo, Esc salir. En pantallas táctiles (`App.is_touch()`; para probarlo en el ordenador, `App.force_touch`) sale una **cruceta** sobre el visor con girar, avanzar, retroceder y de lado, y no se muestra la línea de teclas.
- **Combate táctil**: un toque nunca actúa solo. Tocar un comando abre sus opciones (también si solo tiene una) y tocar la opción hace la acción o, si va contra un rival, pone el marco lima sobre el de la izquierda. **Tocar a otro rival** mueve el marco y tocar al marcado confirma; tocar a un rival sin haber elegido nada lo marca para *Atacar*. Volver a tocar el comando que ya estaba elegido también funciona (antes a veces se perdía el toque).
- **La grieta** (`grieta.json`, primera versión, para que el usuario la rehaga en el editor): no se avanza solo hacia arriba, sino subiendo y bajando entre zonas conectadas. **Planta 0**: vestíbulo (entrada), sala norte con la escalera, ala oeste con un trastero oculto (solo con el escáner), una puerta con tarjeta que da al **ascensor** y una puerta al este **cerrada desde el otro lado**. **Planta 1**: la Tarjeta de acceso en el ala este (con una palanca que abre el pasillo de la sala sur) y, en la sala sur, una escalera que **baja** al ala este de la planta 0 (con el **escáner**), cuya puerta al vestíbulo se abre desde allí: el atajo de vuelta. Con la tarjeta, el ascensor lleva de la planta 0 a la **2** sin pasar por la 1 (rellano con punto de guardado y extracción). **Planta 2**: sala grande y cuarto del Oni; una escalera baja a una cámara aislada de la planta 1, que sube al ala del fondo de la 2, con otra puerta de un solo lado de vuelta a la sala y la escalera a la **planta 3**: antesala con guardado y extracción, y la sala del jefe: el **Centinela** con dos Torretas. Criaturas casi todas mecánicas: Torretas, Turbinas y Crawlers (y un Troyano) y un par de Imps al final.
- El mapa de cada mazmorra es `dungeon_map` en `LocationDB` (la grieta usa `src/data/contenido/mazmorras/grieta.json`, editable con el editor) y `battle_background` el fondo de sus combates (`assets/backgrounds/grieta_combate.png`).
- Texturas de la grieta (tema `grieta`, `assets/textures/grieta/`): ocho paneles de pared (`panel_1`…`panel_8`; el predeterminado es `panel_1` y el resto se reparte por las caras) y el suelo `salida`, solo en la casilla de delante de cada escalera con la flecha hacia ella. En `tema.json`, `"suelo": ""` indica que el suelo normal no usa ninguna de las del tema (sale el provisional). El progreso (puertas, criaturas vencidas, objetos cogidos y casillas vistas del automapa) se guarda en la partida (`GameState.dungeons`); al volver se empieza en la entrada. Salir pasa a la franja siguiente del día (salvo de noche).

**Con el Estudio de texturas:**
- El **tema** del mapa es una carpeta de `assets/textures/<tema>/`; la paleta muestra lo que hay en `suelo/`, `techo/` o `pared/`.
- **«Estudio de texturas»** abre el Estudio con ese tema y esa superficie ya elegidos. Al pulsar «Volver» regresas al editor con el mapa tal como estaba, aunque no lo hubieras guardado, y las texturas nuevas ya aparecen en la paleta.
- **«Usar como predeterminada del tema»** la guarda en `assets/textures/<tema>/tema.json`. Las superficies sin textura propia usan la predeterminada; si cambias de tema, cambian con él. Si el tema no tiene texturas, se usan unas provisionales (damero y ladrillo).
- Cada textura ocupa exactamente una casilla (2 × 2 m) o un tramo de pared (2 × 2,5 m), con las mismas medidas que el Estudio (`TextureFormats`).

### Editor de relieve (`src/tools/editor_relieve/`)

Da un poco de volumen a una textura, como en los juegos antiguos: marcas qué zonas salen y cuáles se meten, y en 3D las placas se desplazan según el ángulo (parallax) y sus bordes cogen luz y sombra (normal map). La pared sigue siendo plana, así que no cuesta geometría.

- **Abrirlo:** botón **«Relieve de la textura…»** bajo la paleta del editor de mazmorras (abre la textura elegida; «Volver» regresa con el mapa como estaba), o `src/tools/editor_relieve/editor_relieve.tscn` con **F6**.
- **Niveles** [1–4], de dentro a fuera: **Hueco**, **Base**, **Placa** y **Placa saliente**. Clic derecho pone Base (borra).
- **Herramientas:** **Rellenar zona [F]** (clic en una placa y se rellena lo unido de color parecido; se frena en las juntas y tapa los agujeros del óxido; si se escapa o se queda corto, cambia la tolerancia), **Lazo [L]** (clic a clic pones puntos por el borde; se cierra con clic en el primero, doble clic o Intro y se rellena lo de dentro; clic derecho o Retroceso quita el último punto, Esc cancela), **Rectángulo [R]** y **Pincel [B]**.
- **«Partir de la imagen»** hace un primer intento según lo claro y lo oscuro; **G** muestra el relieve en grises. A la derecha, una vista previa 3D con la luz en movimiento.
- **Profundidad** (de todo el tema, `"relieve"` en `tema.json`) y **suavizado** de los bordes.
- Guarda en `assets/textures/<tema>/<superficie>/relieve/`: `<nombre>.png` (altura en grises, la que usa el juego) y `<nombre>.niveles.png` (los niveles, para seguir editando). Las texturas sin relieve se ven planas como antes.

**Código** (`src/dungeon/`), pensado para usarlo también en el juego:
- `DungeonMap`: datos y reglas de paso, por plantas. Cada casilla es dueña de sus bordes norte y oeste, así que una puerta es la misma vista desde los dos lados. Enemigos y escaleras son «cosas» de una casilla.
- `DungeonBuilder`: genera la geometría, con una malla por textura y las UV según la posición en el mundo. Los muros tienen grosor (`WALL_THICK`, 0,3 m): cada cara se mete medio grosor en su casilla, las puertas llevan jambas y dintel, y en cada vértice con muros hay un pilar que cierra esquinas y extremos (un tabique suelto en mitad de una sala se ve como un bloque).
- `DungeonExplorer`: movimiento por casillas con cola de una acción, choque con los muros, escaleras entre plantas, ascensores (`elevator_entered` → la pantalla pregunta la planta → `ride`), puertas de un solo lado (`opens_from`), lo que hay delante (`front()`) y su uso (puertas, palancas, objetos, encuentros con la señal `encounter`), estado guardable y luz del grupo.
- `DungeonTextures`: temas, paleta, texturas predeterminadas y relieve (`relief_for`). En el juego carga las texturas importadas; el editor activa `live_files` para leer los PNG recién exportados.

### Herramientas en el móvil (sin Godot ni PC)

Portada: `https://pochico.github.io/incursion-from-beyond-jrpg/`, con el editor de escenas, el de mazmorras, la captura de movimiento y el juego de pruebas. Cada herramienta vive en su rama (`herramientas/editor-dialogos`, `herramientas/editor-mazmorras`, `herramientas/captura-movimiento`); al subir a ellas o a `main`, la pipeline `.github/workflows/publicar.yml` las junta con el juego de `main` y las publica en GitHub Pages en unos minutos. Lo que se guarda desde los editores va directo a `main`, así que el juego lo tiene en cuanto se hace `git pull`.

- Tenerlas en local: `tools/herramientas/traer.sh`. Subir cambios hechos en local: `tools/herramientas/llevar.sh editor-mazmorras|editor-dialogos|captura-movimiento "mensaje"`.
- Requisito, una sola vez: en GitHub, *Settings → Pages → Build and deployment → Source: GitHub Actions*.

### Captura de movimiento (web, también en el móvil)

`https://pochico.github.io/incursion-from-beyond-jrpg/captura-movimiento/` (rama `herramientas/captura-movimiento`, carpeta `tools/captura-movimiento/`; basada en [MotionBridge](https://github.com/adonisglobal/motionbridge), MIT).

- **Vídeo**: *Grabar* abre la cámara del móvil; *Elegir vídeo*, la galería (MP4, MOV, WebM; hasta 60 s). Mejor con el cuerpo entero a la vista, el móvil quieto y 1–2 s al principio con los brazos en cruz.
- **Análisis** en el propio dispositivo con MediaPipe (el vídeo no se sube; la primera vez descarga el modelo, ~14 MB). La vista 3D se pausa mientras tanto.
- **Personaje**: un `.glb`/`.fbx` propio. Si tiene esqueleto, los huesos se asignan solos y se corrigen a mano. Si no lo tiene (como los enemigos de `assets/models/enemies/`), o con *Rig automático*, se le pone un esqueleto aproximado y se abre el modo **Esqueleto**: tocar y arrastrar cada articulación (simetría izquierda/derecha, vistas de frente y de lado); al soltar, el esqueleto y la piel se recalculan.
- **Exportar**: *Descargar GLB animado* (modelo, esqueleto y animación, para `assets/` y su `AnimationPlayer` en Godot), BVH para Blender y JSON del movimiento.

### Editor de escenas (web, también en el móvil)

App web en `https://pochico.github.io/incursion-from-beyond-jrpg/editor-dialogos/` (código en la rama `herramientas/editor-dialogos`, carpeta `docs/editor-dialogos/`). Lee los diálogos del repositorio en GitHub, permite cambiar **qué conversación sale y cuándo** y guarda los cambios en el repo. Funciona en el navegador del móvil y del ordenador; en el móvil, «Añadir a pantalla de inicio» lo deja como una app.

- **Navegación**: tocar el título vuelve a la lista de diálogos; el botón «atrás» del móvil vuelve a la pantalla anterior (o cierra la ventana abierta) en vez de salir.
- **Escenas**: la lista con nombres legibles. Cada escena se ve con un título (el que le pongas, guardado como `# titulo: …` en el `.dialogue`, o uno sacado del nombre interno: `dia1_clase` → «Día 1 · clase»), las caras de quien habla, cuándo sale en una frase («Al hablar · si la fase es «rutina»») y su primera línea. Chips arriba: *Todas*, *Historia* (por días: Día 1, Día 2…, Incursiones…) y uno por personaje con su cara (por tipo: Charlas, Móvil, Planes, Citas y ligar, Peleas, Incursiones, Conocerse). Cada grupo (un día, un tipo de escena o, en *Todas*, un personaje con sus tipos dentro) se pliega y despliega tocando su cabecera, con *Plegar todo / Desplegar todo*; lo plegado se recuerda en el navegador y al buscar se ve todo. Buscador por título o por lo que se dice, filtro por momento y avisos si algo está mal.
- **Nueva escena**: título, de quién es y cuándo sale; el nombre interno se genera solo (en *Avanzado* se puede cambiar).
- **Escena**: arriba, el título (editable), **▶ Ver escena** y el simulador. **Cuándo sale** en una frase; «Cambiar» abre las reglas completas. Debajo, la escena en bloques (el diagrama de conversación) y una **barra para añadir**: *Línea*, *Narración*, *Ren*, *Ren elige* (respuestas), *Entra*, *Sale*, *Efecto* (tiembla todo, destello, fundido a negro, vuelve la imagen), *Fondo* (otra ubicación mientras dura la charla), *Pausa* y *Fin*; se añaden al final o debajo del bloque abierto. Los bloques de escena son comandos que el juego ejecuta (`Story.fondo/entra/sale/efecto/esperar`). En *Avanzado*: nombre interno y archivo, el texto completo del `.dialogue`, la revisión y borrar.
- **▶ Ver escena**: la reproduce a pantalla completa como en el juego, con el fondo del sitio que elijas, los retratos (y sus gestos), los efectos y las respuestas de Ren para elegir rama; al final, si salta a otra escena, se puede seguir en ella.
- **Reglas** (en «Cambiar»): las reglas `# cuando:` con controles (momento, fase, ánimo, tramo, dimensiones de la relación, «una vez», «visto», «sabe», indicadores, presentes, interacciones de hoy, resultado del combate, y «no» para negar), una frase que explica cuándo sale, el peso y la puntuación. El texto del diálogo con atajos y vista previa. Crear, renombrar (actualiza los `visto` y `=>` que lo usan), mover de archivo y borrar.
- **Conversación (diagrama)**: en *Escena* y en *Simular* (la del diálogo que sale), cada «siguiente» del juego es una burbuja: personajes a la izquierda con su color, Ren a la derecha, narración en el centro, numeradas por pasos. Las respuestas de Ren salen como pestañas («Ren responde · elige una opción»): al elegir una se ve su rama. También se muestran las variantes al azar (`%`), las condiciones (`if`), los efectos (afecto +2, ánimo, indicadores…) y el final o el salto a otro diálogo. Toca cualquier burbuja para editarla: quién habla, el texto, el estilo y la postura de las respuestas de Ren (con los estilos que ya usan los diálogos), a qué diálogo salta; y subir, bajar, borrar, añadir línea debajo, añadir respuestas de Ren, otra opción o una línea dentro de la rama. La pestaña «Texto» sigue dando el texto completo.
- **Menciones**: en una respuesta de Ren, «Menciona a…» marca a quién se refiere (`#alude=rika`); en el juego, si está presente, se da por aludido y reacciona del todo, como el interlocutor. «Si está presente, contesta…» añade, tras una línea o dentro de la rama de una respuesta, la réplica de ese personaje solo para cuando esté (`if Story.present("rika")`). Los nombres que aparecen en el texto salen marcados con «•». En el simulador, esas ramas se abren o no según los presentes que marques.
- **Opciones por persona**: en una respuesta de Ren, «Una opción por cada persona» la repite para cada personaje que cumpla unos filtros (afecto u otra dimensión, relación, género, edad, presente, solo entre…), con `{persona}` donde va el nombre. Nunca sale quien pregunta ni el interlocutor. En el diagrama sale una pestaña 👤 por persona; las líneas siguientes usan `{persona}` y `if Story.persona == "rika"` para ramas propias. Ejemplo en el capítulo 1: «Tuve una cita con {persona}» (afecto ≥ 15).
- **Gestos (cara del retrato)**: al editar una línea de cualquier personaje salvo Ren, «Cara en esta línea» muestra sus gestos con miniatura (Normal, enfado, sorpresa…) o «Según su ánimo» (sin etiqueta: decide el juego). Se guarda como `[#cara=enfado]`. Las burbujas del diagrama llevan la carita del gesto, y los avisos marcan un gesto que ese personaje no tiene. Los gestos y retratos se leen de `character_db.gd`; las miniaturas (`docs/editor-dialogos/caras/`) se regeneran con `tools/editor_dialogos/miniaturas.sh` al añadir retratos.
- **Simular**: eliges personaje, momento y situación (fase, ánimo, relación, interacciones, resultado, presentes, lo que sabe, indicadores, lo ya visto) y dice qué diálogo sale, con qué puntuación y por qué falla cada uno de los demás. Usa el mismo selector que el juego (comprobado con `tools/editor_dialogos/paridad.sh`). «Inicio de partida» parte de las fichas; «Cargar partida…» lee un `partida.json`.
- **Guardar**: muestra las diferencias y sube un solo commit a `main` (solo los cues tocados cambian en el archivo). Si alguien ha cambiado ese archivo en GitHub mientras tanto, no sube nada y avisa. Sin conexión: abre `.dialogue` locales y descárgalos.
- **Token**: para guardar hace falta un *fine-grained token* de GitHub (github.com → Settings → Developer settings → Fine-grained tokens → Generate new token):
  - *Repository access* → *Only select repositories* → este repositorio.
  - *Permissions* → botón **+** → marca **Contents** → cambia su acceso de *Read-only* a **Read and write**. *Metadata* (solo lectura) se añade sola; no hace falta nada más.
  - Pégalo en la app en ⋯ → Ajustes. Se guarda solo en ese navegador.

### Copia organizada de las imágenes (`tools/assets/`)

`tools/assets/organizar.sh` copia todas las imágenes del juego a `~/Documents/assets-game`, ordenadas:

```
assets-game/
  Personajes/<Nombre>/              ren.png, kenji_enfado.png...
  Enemigos/<Tipo>/                  oni.png... (Biológico, Mecánico, Digital, Psíquico, ARQ)
  Ubicaciones/<Nombre>/<Momento>/   Cualquier momento, Mañana, Día, Tarde, Noche
  Ubicaciones/<Nombre>/Objetos/     objetos examinables (cama, estantería...)
  Ubicaciones/<Nombre>/Personajes/  poses de los personajes en ese lugar
  Ubicaciones/<Nombre>/Combate/     fondo de combate de una mazmorra
  Sin clasificar/                   lo que no reconoce
  Versiones anteriores/             lo sustituido (nunca borra nada)
```

- Cada vez que se ejecuta, copia lo nuevo o cambiado del proyecto y **ordena la carpeta**: una imagen soltada en la raíz va a su sitio según su nombre (`kenji_triste.png` → Personajes/Kenji, `plaza_tarde.png` → Ubicaciones/Plaza Mayor/Tarde); si no la reconoce, a «Sin clasificar». Un fondo con nombre libre dentro de una carpeta de momento (p. ej. `Ubicaciones/Instituto/Noche/aula.png`) se entiende como `instituto_noche.png`.
- Avisa de lo que hay en la carpeta y no en el proyecto (o es más nuevo). `--importar` lo copia al proyecto con el nombre que espera el juego; `--prueba` solo dice lo que haría; `--destino` cambia la carpeta.
- Personajes, enemigos (y su naturaleza), ubicaciones y franjas se leen del código: lo que se añada al juego se clasifica solo.

## Cómo añadir contenido

- **Diálogos**: `src/dialogue/*.dialogue` (plugin [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager), en `addons/`). Uno por personaje más `general.dialogue`. Cada conversación lleva una regla `# cuando:` que decide cuándo sale; ver [el documento de diseño](docs/diseno/personajes_y_relaciones.md).
- **Personajes**: `src/data/tablas/character_db.gd` (nombre, color del brillo, retrato y posición en el escenario). La personalidad, las reacciones y las relaciones iniciales van en una ficha `src/data/contenido/personajes/<id>.json` (Rika, Kenji, Shiori, Akane, Yuna, Mamá y la madre de Kenji, y los extras, amigos de fuera del grupo a los que no se les habla directamente: Daichi, Nanami, Sora, Takumi y Hana, con `extra` en CharacterDB). Además de carácter (`traits`) y gustos (`likes`), cada ficha dice qué le gusta en la gente (`likes_in_people`: rasgo → peso) y a quién le atrae (`identity.attracted_to`); las reacciones a cada estilo (`reactions.styles`, incluido `cortante`) valen para lo que dice Ren y para lo que dicen los demás. Yuna es la novia de Kenji desde el verano, nueva en el instituto y en su clase. Mamá (`madre_ren`) y la madre de Kenji (`madre_kenji`) son amigas. Durante el guion del capítulo 1, los que reaccionan a las opciones de Ren son los del `cast` de cada paso (`chapter_db.gd`). Los retratos están en `assets/characters/` (PNG con transparencia); los gestos son `<id>_<gesto>.png` y se declaran en `faces` del personaje (`enfado`, `sorpresa`, `incomodo`).
- **Combate**: nivel, atributos, habilidades y etiquetas en `combat` de cada personaje (`character_db.gd` o su ficha JSON); catálogo, estados y fórmulas en `src/data/tablas/skill_db.gd`, objetos en `src/data/tablas/item_db.gd`, lógica en `src/systems/battle.gd` (sin interfaz: devuelve eventos que la vista anima).
- **Ubicaciones**: `src/data/tablas/location_db.gd` (nombre, descripción, posición en el mapa y paleta del fondo provisional).
- **Personajes integrados en un lugar (poses)**: `assets/poses/<lugar>/<personaje>.png` (recorte con transparencia) y un nodo `<personaje>` en la escena `layout` del lugar (`src/rooms/<lugar>_layout.tscn`, como los objetos de casa) que marca su sitio sobre el fondo; se ajusta a mano en Godot. Sin pose, el personaje sale con su retrato de pie. Ejemplo: Cloacas.
- **Carpeta de modelos** (fuera del repositorio, para no hacerlo pesado): en GitHub, *Releases*, una carpeta por categoría: **Modelos · Enemigos**, **Objetos**, **Personajes**, **Escenarios** y **Otros**. Ahí están los modelos del juego con nombre fácil (`enemigo-mecanico-torreta.glb`, `objeto-pochicola.glb`) y ahí subes los tuyos: abre la carpeta, *Edit* (lápiz), arrastra o elige los archivos y *Update release*. Como sea que se llamen, en menos de una hora se renombran solos (minúsculas, sin tildes, con el prefijo de la carpeta, corrigiendo un prefijo mal escrito como «enemig-» y, en enemigos del juego, su naturaleza). Si lo que subes se llama igual que un modelo que ya usa el juego, se borra y queda solo el del juego, que es el que tiene esqueleto e idle: para cambiar uno del juego, mételo en `assets/models/enemies/` (reducir y generar el idle) y la descripción de la carpeta lista todo con enlaces de descarga. Lo hace la acción «Modelos: carpeta» (`.github/workflows/modelos.yml` + `tools/modelos/carpeta.py`), que también puedes lanzar a mano en *Actions*. El repositorio es público: lo que subas ahí también se puede descargar.
- **Modelos 3D de enemigos** (p. ej. de Meshy): descárgalos en **GLB**, en metros, con el origen en los pies y mirando hacia delante (+Z); casilla 2 × 2 m, paredes 2,5 m, enemigos ~1,9 m. Pásalos por `tools/modelos/reducir_glb.py ~/Downloads/<id>.glb`, que reduce las texturas a 1024 px (JPG si no hay transparencia; `--max 2048` para más) y lo guarda como `assets/models/enemies/<id>.glb`. El nombre del archivo es el id del enemigo (`oni`, `imp`, `turbina`...). Si sale de Meshy en centímetros (diminuto), añade `--altura <metros>` (el Tiranosaurio va con `--altura 1.7`, porque es el doble de largo que de alto). Después, para que tenga esqueleto e idle, mide sus huesos en `tools/modelos/idle/rigs.gd` (articulaciones en metros, movimientos por hueso) y ejecuta `godot --headless --path . -s tools/modelos/idle/generar.gd -- <id>` (`--colores <carpeta>` guarda una copia con un color por hueso para comprobar el reparto); si reduces otra vez un modelo, pierde el esqueleto y hay que repetirlo. Las criaturas que vuelan llevan `"hover": <metros>` en su ficha de `character_db.gd`: flotan a esa altura, suben y bajan despacio y dejan una sombra en el suelo (el Querubín, a 0,7 m).
- **Fondos reales**: deja `assets/backgrounds/<id>.png` (p. ej. `plaza.png`, 1920×1080) y sustituye automáticamente al fondo generado. Para una franja del día, `<id>_<franja>.png` (`manana`, `dia`, `tarde`, `noche`; p. ej. `instituto_noche.png`) tiene prioridad en esa franja; el fondo cambia al pasar el tiempo.

## Estructura

El mapa completo por capas (quién llama a quién, el paso del tiempo, las partes
de cada pantalla y las pruebas) está en [`docs/arquitectura.md`](docs/arquitectura.md).

```
project.godot
addons/                   Dialogue Manager 4.2 (MIT) y el complemento de exportación
assets/                   Por tipo, carpetas en inglés: characters/, enemies/, backgrounds/,
                          poses/<lugar>/, props/, items/, phone/, dungeon/ (puertas y consolas),
                          models/{enemies,items}/, textures/<tema>/, music/{world,night,combat}/,
                          fonts/, map/
src/
  autoload/               App, GameState (estado y guardado), Story (lo que ven los diálogos), SceneRouter, Music
  systems/                Lógica sin interfaz: Social, Romance, Lies, Invites, Bonds, NpcLife, Battle, Capture,
                          DayCycle (paso del tiempo), StoryRules (selector de conversaciones)…
  data/
    tablas/               Tablas *_db.gd (personajes, objetos, habilidades, ubicaciones…; ChapterDB, el guion)
    capitulo1/            Pasos, planes, sucesos y mensajes del capítulo 1 (los expone ChapterDB)
    contenido/            Fichas de personajes, mazmorras, mapa 3D y partidas de prueba (JSON)
  dialogue/               Diálogos (.dialogue), uno por personaje + general, mazmorra y la historia (capitulo1_*)
  screens/
    titulo/               Menú de inicio
    mundo/                Escenario, HUD, viajes y guion (world_screen) y sus partes por tema:
                            mundo_tiempo, mundo_tiendas, mundo_mazmorras, mundo_entreno,
                            mundo_quedadas, mundo_incursiones
    mazmorra/             Modo mazmorra (dungeon_screen) y sus partes: mazmorra_cautivo, mazmorra_incursion
    combate/              Interfaz de combate (la usan el mundo y la mazmorra)
    conversacion/         Interfaz de conversación (la usan el mundo y la mazmorra)
    movil/                El móvil («Terminal») y la depuración de relaciones
    mapa/                 Mapa de viaje superpuesto (M)
  ui/                     UIStyle, iconos, componentes reutilizables y shaders
  dungeon/                Motor 3D de las mazmorras (lo comparten el juego y el editor)
  map3d/                  Mapa 3D de Leganés
  rooms/                  Escenas de cada lugar (sitio de objetos y poses)
  tools/                  Herramientas en Godot: texture_studio, editor_relieve, editor_mapa
                          (y editor_mazmorras, en su rama)
tests/                    Pruebas sin ventana (tests/ejecutar.sh), paridad del editor y
                          generadores de partidas de prueba
tools/                    Scripts externos (Python, Node, git…)
docs/
  index.html              Portada de la web de herramientas
  arquitectura.md         Mapa del código por capas
  diseno/                 Documentos de diseño de mecánicas
  pruebas/                Página del juego de pruebas (la web la exporta la publicación)
  ui/referencias/         Referencias visuales de cada interfaz
  capturas/               Capturas del estado actual
```

`docs/` tiene un `.gdignore` para que Godot no importe su contenido.

## Guía de estilo de interfaz

Las constantes están en `src/ui/ui_style.gd`:

| Uso | Color |
|---|---|
| Acento principal (selección, marcas) | Lima `#c6f432` |
| Acento secundario (sombras, río, rarezas) | Violeta `#9b5cf0` |
| Mazmorras / tensión | Magenta `#c23cf0` |
| Paneles | Negro `#0b0b0d` translúcido |
| Texto y líneas finas | Blanco `#f2f2f4` |

Rasgos recurrentes: texto en cursiva, formas en paralelogramo «/», marcas «///» y líneas blancas de 2 px con quiebro diagonal.

Los componentes son `@tool`, así que se ven tal cual en el editor de Godot.
