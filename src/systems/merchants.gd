class_name Merchants
extends RefCounted
## Wez y Delta (ShopDB "wez_delta"): venden armas en el túnel de Leganés Norte
## («Túnel tren», ubicación creada en el editor del mapa) desde la primera
## exploración de la grieta. No tienen día ni hora: en cada franja de cada día
## están o no al azar (CHANCE), y es lo mismo durante toda la franja. Si ya no
## les queda nada, no vuelven.

const SHOP := "wez_delta"
const CHANCE := 0.35
const FROM_PHASE := "exploracion_1"
## Ya se han presentado (la primera vez, `wez_delta_presentacion`).
const MET := "wez_delta_vistos"


static func location() -> String:
	return ShopDB.shop(SHOP).get("location", "")


## ¿Están ahora en el sitio de Ren?
static func here_now() -> bool:
	if GameState.location_id != location() or not GameState.phase_at_least(FROM_PHASE) or not has_stock():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%d" % [SHOP, str(GameState.date), GameState.time_slot])
	return rng.randf() < CHANCE


static func has_stock() -> bool:
	for id: String in ShopDB.shop(SHOP).items:
		if ShopDB.stock(SHOP, id) != 0:
			return true
	return false


## Quién puede llevar un arma: Ren y los que pueden entrar en la grieta (ChapterDB.EXPEDITION).
static func carriers() -> Array:
	return [CharacterDB.PROTAGONIST] + ChapterDB.EXPEDITION.filter(func(w: String) -> bool: return Acquaintance.is_friend(w))
