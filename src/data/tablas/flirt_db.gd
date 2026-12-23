class_name FlirtDB
extends RefCounted
## Tirarse los tejos por su cuenta (Flirting): cuándo se lanza cada uno, a Ren o
## entre ellos, delante de los demás. Valores provisionales. Las frases van en los
## .dialogue (`<id>_tejos_ren`, `generico_tejos`, `generico_tejos_responde`,
## `generico_ve_tejos`, `ren_ve_tejos`).

## Atracción y afecto mínimos de quien se lanza hacia la otra persona.
const ATTRACTION := 35.0
const AFFECTION := 10.0
## A su propia pareja basta con menos (son cariñitos).
const PARTNER_ATTRACTION := 20.0

## Atrevimiento (0..1): sale de los rasgos de la ficha (pesos) o de
## `citas.atrevimiento` si la ficha lo trae.
const BOLDNESS_TRAITS := {"extroversion": 0.4, "impulsividad": 0.4, "franqueza": 0.2}
## Por debajo, es de los cortados: solo con poca gente delante (`SHY_AUDIENCE`
## testigos como mucho), salvo que le atraiga muchísimo (`SHY_OVERRIDE`).
const SHY_BOLDNESS := 0.4
const SHY_AUDIENCE := 1
const SHY_OVERRIDE := 70.0
## Tono: descarado con este atrevimiento y esta atracción; si no, sutil.
const BLATANT_BOLDNESS := 0.6
const BLATANT_ATTRACTION := 55.0

## Con pareja (que no es a quien tira los tejos), según su fidelidad:
## - fiel: nunca.
## - normal: solo si su pareja no está delante y le atrae mucho.
## - infiel: sí; delante de su pareja, solo si es muy atrevido.
const NORMAL_AWAY_ATTRACTION := 55.0
const CHEAT_IN_FRONT_BOLDNESS := 0.65
## Tirarle los tejos a alguien con su pareja delante: solo los muy atrevidos.
const TARGET_PARTNER_BOLDNESS := 0.7

## Probabilidad base de que pase en un momento dado, por el ánimo de quien se lanza.
const CHANCE := 0.2
const MOOD := {"alegre": 1.4, "curioso": 1.1, "tranquilo": 1.0, "ansioso": 0.6, "irritado": 0.5, "triste": 0.2}
## Despecho (Heartbreak) con Ren delante: los dependientes y tóxicos van a por Ren;
## los orgullosos y tóxicos ligan con otra persona para que Ren lo vea.
const EX_WANTS_BACK: Array[String] = ["dependiente", "toxico"]
const EX_SHOWS_OFF: Array[String] = ["orgulloso", "toxico"]
const EX_BONUS := 2.0
## Delante de Ren, como mucho esto por franja y sitio (para que no sea un no parar).
const PER_SLOT := 1
## Cada uno se lanza como mucho esto al día (delante de Ren o no).
const PER_FLIRTER_DAY := 1
## En un plan sin Ren, como mucho esto por plan.
const PER_OUTING := 1

## Lo que cambia: si le siguen el rollo, los dos (atracción y afecto); si le cortan,
## quien se lanzó (más rencor cuanto más orgullo).
const FOLLOWED := {"atraccion": 3.0, "afecto": 1.0}
const CUT := {"afecto": -1.0, "resentimiento": 1.0}
const CUT_PRIDE := 3.0   # rencor extra con orgullo 100

## Testigos: alguien delante que aprecia (afecto ≥ esto) a uno de los dos, aunque sea
## de amistad, lo comenta. Si es atrevido (≥ `WITNESS_BOLDNESS`), en el momento
## (`<id>_comenta_tejos`); si es más cortado, después por el móvil (`<id>_movil_tejos`,
## al pasar la franja). Con esta probabilidad.
const WITNESS_AFFECTION := 25.0
const WITNESS_BOLDNESS := 0.5
const WITNESS_CHANCE := 0.6
