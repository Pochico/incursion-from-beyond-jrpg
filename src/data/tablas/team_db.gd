class_name TeamDB
## Equipo en las mazmorras (ver Team): cuántos van, cuántos luchan y las ganas de
## entrar o de pelear de cada uno. Valores provisionales [PROPUESTA].

## Criaturas capturadas que pueden ir con el grupo.
const MAX_CREATURES := 2
## Todo el equipo, Ren incluido (hasta 3 personas de ChapterDB.EXPEDITION_SIZE + 2 criaturas).
const MAX_TEAM := 6
## Los que luchan a la vez, Ren incluido (Battle: el jugador y ALLIES).
const MAX_FIGHTERS := 4

## Criaturas: probabilidad según el nivel de Ren frente al de la criatura
## (base + paso × (nivel de Ren − nivel de la criatura)), entre MIN y MAX.
const CREATURE_ENTER := {"base": 0.6, "step": 0.08, "min": 0.25, "max": 0.97}
const CREATURE_FIGHT := {"base": 0.8, "step": 0.05, "min": 0.4, "max": 0.98}

## Personas: según su confianza con Ren (-100..100): base + paso × confianza.
const HUMAN_ENTER := {"base": 0.75, "step": 0.0025, "min": 0.4, "max": 0.99}
const HUMAN_FIGHT := {"base": 0.85, "step": 0.0015, "min": 0.55, "max": 0.99}
