# Demo de unos 30 minutos — propuesta

> **[PROPUESTA]** Lo que se habló el 21 de diciembre de 2026 sobre cómo plantear
> la demo. No hay nada montado todavía y las decisiones del final siguen abiertas.

La idea no es meter todo el capítulo 1, sino un recorrido corto y guiado que
enseñe lo que el juego tiene de especial: un día normal en Leganés, la relación
con los amigos, el primer monstruo y un trozo de la grieta. Sería un modo aparte
desde el título («Demo») que se salta las semanas de en medio.

## Estructura (minutos aproximados)

### Acto 1 · Un día de clase (0–8 min)
- Empieza en el **día 8**, no en el 1. Tiene las escenas que escribió el usuario
  (`dia8_despertar`, `dia8_clase`, `dia8_camas`), que son su voz más pura, y
  Kenji presenta a Yuna, un momento social pequeño y gracioso.
- Despertar en casa (la foto, la gorra del Lega) → desayuno con Mamá → clase de
  Matemáticas II con los dos grupos juntos → mediodía en el instituto con los de
  2.º B → camas elásticas en Parquesur.
- Se enseña lo básico: hablar con la gente, el selector de conversaciones y el
  paso de franjas.

### Acto 2 · Tarde libre (8–16 min)
- El jugador abre el **móvil** y ve mensajes de Rika, Shiori y Kenji, cada uno
  con su voz. Prueba la app Misiones y la Agenda.
- **Un plan** a elegir entre dos o tres (por ejemplo, Kenji en Bowls o Shiori en
  la biblioteca). Se acepta por mensaje, se va por el **mapa 3D** y se juega al
  llegar.
- Una **escena de confianza** o de amistad, para que se note que las relaciones
  avanzan.
- Por la noche cambia la música, se ve un poco de la vida de los demás (una
  anécdota por el móvil) y a dormir.

### Acto 3 · Pum, monstruo (16–21 min)
- Salto con rótulo: «Una semana después».
- **Incursión 1**: Ren está a solas con el amigo del plan del acto 2 y, sin
  aviso, aparece la criatura.
- Combate básico, solo con ataques. Suben de nivel juntos y sale la pantalla de
  nivel.
- La reunión en las Cloacas, muy recortada («no se lo creen»), y la grieta en
  Colinas con su cinemática.

### Acto 4 · La grieta (21–30 min)
- Elegir equipo (`TeamPicker`, hasta 4).
- Un tramo cerrado de la mazmorra: las primeras zonas de `grieta.json`
  (palanca, puerta con tarjeta, terminal de guardado, compañeros comentando) y
  salida al **complejo exterior** de la luna roja, con puentes, barandillas y
  ventanas.
- Tres o cuatro combates con sonidos distintos y alguna habilidad de grupo.
- Para cerrar, un **enemigo fuerte** que fuerce la retirada que ya existe
  («mejor huir», salen a la fuerza).
- Pantalla final: «Fin de la demo» y lo que viene (escáner, el Pidl, captura).

## Lo que haría falta

| Pieza | Estado |
|---|---|
| Escenas del día 8, planes, móvil, combate, incursión 1, reunión, grieta, mazmorras | Ya existen |
| Modo demo: un indicador `GameState.demo`, botón en el título y una ranura de guardado aparte | Nuevo, poco trabajo |
| Saltos de tiempo con rótulo (día 8 → incursión → grieta) que monten el estado con las funciones del juego, igual que las partidas de prueba | Nuevo |
| Quitar el azar que rompa el ritmo: que el amigo del plan sí dé el número y que la incursión salte seguro en el acto 3 | Ajustes pequeños |
| Mazmorra recortada: un mapa `demo_grieta` hecho en el editor, con un trozo de la grieta y otro del exterior | Diseño en el editor |
| Enemigo de cierre y pantalla «Fin de la demo» | Nuevo; el jefe real aún no existe |
| Pistas ligeras para quien no conoce el juego («Pulsa T para el móvil»): mejor como fichas de `TutorialDB`, que ya existen | Casi hecho |
| Exportar APK y web (la versión «Web público», sin opciones de pruebas, ya se publica en `/jugar/web/`) | Ya hay herramientas |

## Huecos que se notarían en una demo
- **Mamá** no sale dibujada (decisión del usuario): en la demo aparece solo en
  sus escenas y por el móvil, sin esperar verla.
- El **fondo de Colinas con la grieta** sigue pendiente de la imagen del
  usuario, y es justo el plano estrella del acto 3.
- Los **fondos y mapas** aún no son definitivos: se eligen los sitios que mejor
  se ven.
- Las **criaturas** son provisionales: conviene que las 3–4 que salen tengan buen
  aspecto.

## Decisiones abiertas
1. ¿Con quién está Ren a solas en la incursión? ¿Lo elige el jugador con el plan
   del acto 2 o se fija?
2. ¿La demo cierra con la retirada forzada, fiel al guion, o con un minijefe que
   se pueda ganar, que deja mejor sabor?
3. ¿Entra en la demo el exterior de la luna roja, aunque en la historia todavía
   no exista?
