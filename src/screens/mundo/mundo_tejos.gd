class_name WorldFlirts
extends RefCounted
## Tejos y celos en el mundo: alguien se lanza por su cuenta delante de Ren
## (Flirting), quien lo recibe contesta, y las parejas que lo ven reaccionan
## (Jealousy). También las reacciones cuando liga Ren («Ligar» del menú).
## Parte de WorldScreen (src/screens/mundo/world_screen.gd), que la crea y le da
## acceso a su escena (`world`): fundidos, conversación, personajes y modo.

const PROTAGONIST := "ren"

var world: WorldScreen


func _init(screen: WorldScreen) -> void:
	world = screen


## Escena `cue` si existe; si no, `fallback`.
static func _cue(cue: String, fallback: String) -> Dictionary:
	return Story.cue(cue if Story.has_cue(cue) else fallback)


## Ren liga con `id` y su pareja está delante: `<id>_ligar_delante` (o la genérica).
func flirt_in_front_cue(id: String) -> Dictionary:
	Jealousy.current = id
	return _cue(id + "_ligar_delante", "generico_ligar_delante")


## Las parejas que han visto ligar a `from` reaccionan, cada una a su manera: si
## ligaba Ren, `<id>_ve_ligar`; si otra persona, `<id>_ve_tejos`.
func play_jealousy(watchers: Array[String], from: String = PROTAGONIST) -> void:
	for w: String in watchers:
		if w == PROTAGONIST:
			continue
		Jealousy.current = w
		if from == PROTAGONIST:
			await world._conversation.play(_cue(w + "_ve_ligar", "generico_ve_ligar"), w, true, true)
		else:
			await world._conversation.play(_cue(w + "_ve_tejos", "generico_ve_tejos"), w, true, true)


## Alguien de los presentes se lanza por su cuenta (Flirting.now). Devuelve si ha
## pasado. Se llama con el mundo en modo explorar.
func ambient() -> bool:
	if world.mode != WorldScreen.Mode.EXPLORE or GameState.story_step != "":
		return false
	var f := Flirting.now()
	if f.is_empty():
		return false
	world.mode = WorldScreen.Mode.TALK
	world.get_viewport().gui_release_focus()
	world._set_cast_interactive(false)
	world._fade_cast(false, 0.25)
	world._show_hud(false)
	await play_current()
	GameState.save_game()
	world._fade_cast(true, 0.3)
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	return true


## Las escenas de `Flirting.last`: los tejos, la respuesta (o lo que contesta Ren),
## lo que hace Ren si va con su pareja y los celos de quien lo vea.
func play_current() -> void:
	var from: String = Flirting.last.from
	var to: String = Flirting.last.to
	if to == PROTAGONIST:
		await world._conversation.play(_cue(from + "_tejos_ren", "generico_tejos_ren"), from, true, true)
	else:
		await world._conversation.play(_cue(from + "_tejos", "generico_tejos"), from, true, true)
		await world._conversation.play(_cue(to + "_tejos_responde", "generico_tejos_responde"), to, true, true)
	var watchers := Flirting.resolve()
	if Flirting.ren_sees() != "":
		await world._conversation.play(Story.cue("ren_ve_tejos"), Romance.ren_partner(), true, true)
	await play_jealousy(watchers, from)
	# Alguien que aprecia a uno de los dos lo comenta (o lo preguntará por el móvil).
	var seen := Flirting.witness(Social.present(), watchers)
	if seen.get("how", "") == "comenta":
		await world._conversation.play(_cue(seen.who + "_comenta_tejos", "generico_comenta_tejos"), seen.who, true, true)
	Flirting.last = {}
	await world._conversation.close()


## Los cortados que vieron unos tejos lo preguntan por el móvil (`<id>_movil_tejos`):
## cada línea suya llega como mensaje. Devuelve quién ha escrito.
func deliver_texts() -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in Flirting.take_texts():
		var who: String = t.who
		if not Acquaintance.is_friend(who):
			continue
		Flirting.last = t.flirt
		var entry := _cue(who + "_movil_tejos", "generico_movil_tejos")
		Story.speaker = CharacterDB.display_name(who)
		var line: DialogueLine = await DialogueManager.get_next_dialogue_line(entry.resource, entry.cue)
		while line != null:
			if line.character != "":
				GameState.add_message(who, who, line.text)
			line = await DialogueManager.get_next_dialogue_line(entry.resource, line.next_id)
		Flirting.last = {}
		Bitacora.nota("Tejos", "%s le pregunta a Ren por el móvil." % Bitacora.who(who))
		out.append(who)
	return out
