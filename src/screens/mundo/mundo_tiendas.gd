class_name WorldShops
extends RefCounted
## Tiendas (el Pidl, Wez y Delta) y el capturador: repararlo en casa o pedírselo a alguien, y la escena de la primera captura fuera de la grieta.
## Parte de WorldScreen (src/screens/mundo/world_screen.gd), que la crea y le da
## acceso a su escena (`world`): fundidos, conversación, personajes y modo.

var world: WorldScreen


func _init(screen: WorldScreen) -> void:
	world = screen


## En casa, con el capturador descargado (Capture).
func can_repair_here() -> bool:
	return GameState.location_id == LocationDB.HOME and Capture.needs_repair()


## Reparar el capturador en casa: dinero y una franja del día.
func repair_capturer() -> void:
	world.mode = WorldScreen.Mode.MENU
	world._set_cast_interactive(false)
	var ok := await ConfirmPopup.ask(world, "Reparar el capturador",
			Idioma.f("Te pasas un buen rato con el soldador. Cuesta ¥ %s en piezas y una franja del día.", UIStyle.format_money(Capture.REPAIR_HOME)),
			"Reparar", "Ahora no", UIStyle.LIME)
	if ok:
		var problem := Capture.repair_home()
		if problem != "":
			Toast.show_in(world, problem, UIStyle.RED, 3.0, 250.0)
		else:
			Toast.show_in(world, "Capturador reparado: vuelve a tener carga", UIStyle.LIME, 4.0, 250.0)
			if GameState.slot_id() != "noche":
				world.tiempo.pass_time()
			GameState.save_game()
			world._refresh_hints()
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._update_empty_hint()


## Pedirle a `who` que lleve el capturador a reparar: el doble, listo mañana.
func ask_repair(who: String) -> void:
	world.mode = WorldScreen.Mode.MENU
	var ok := await ConfirmPopup.ask(world, Idioma.f("Que %s lo lleve a arreglar", CharacterDB.display_name(who)),
			Idioma.f("Cuesta ¥ %s (el doble que en casa), pero no pierdes tiempo. Te lo devuelve mañana por la mañana.", UIStyle.format_money(Capture.REPAIR_FRIEND)),
			"Dárselo", "Ahora no", UIStyle.LIME)
	if ok:
		var problem := Capture.ask_repair(who)
		Toast.show_in(world, problem if problem != "" else Idioma.f("%s se lleva el capturador", CharacterDB.display_name(who)),
				UIStyle.RED if problem != "" else UIStyle.LIME, 3.5, 250.0)
		if problem == "":
			GameState.save_game()
			world._refresh_hints()
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._focus_character(who)


## Primera captura: al volver a la calle, la criatura habla desde el capturador.
func first_capture_scene() -> void:
	var creature := Capture.pending_scene()
	if creature == "" or not Story.has_cue("primera_captura"):
		return
	world.mode = WorldScreen.Mode.TALK
	world._set_cast_interactive(false)
	world._show_hud(false)
	Capture.scene_done()
	await world._conversation.play(Story.cue("primera_captura"), creature)
	GameState.save_game()
	world._show_hud(true)
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
	world._update_empty_hint()


## Tienda del sitio ("" si no hay o hay un paso de la historia en curso): la de
## la ubicación (el Pidl) o Wez y Delta si están ahora (Merchants).
func shop_here() -> String:
	if GameState.story_step != "":
		return ""
	if Merchants.here_now():
		return Merchants.SHOP
	return LocationDB.get_location(GameState.location_id).get("shop", "")


func open_shop() -> void:
	world.mode = WorldScreen.Mode.TALK
	world._set_cast_interactive(false)
	var shop := shop_here()
	if shop == Merchants.SHOP:
		# Wez y Delta: la primera vez se presentan; venden armas para el grupo.
		world._show_hud(false)
		var first: bool = not GameState.get_flag(Merchants.MET)
		await world._conversation.play(Story.cue("wez_delta_presentacion" if first else "wez_delta_vuelven"), "")
		GameState.set_flag(Merchants.MET)
		await ShopPanel.open(world, shop, Merchants.carriers())
		await world._conversation.play(Story.cue("wez_delta_despedida"), "")
		world._show_hud(true)
		world._refresh_hints()
	else:
		await ShopPanel.open(world, shop)
	GameState.save_game()
	world.queue_redraw()
	world.mode = WorldScreen.Mode.EXPLORE
	world._set_cast_interactive(true)
