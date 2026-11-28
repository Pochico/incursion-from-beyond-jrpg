class_name ShopDB
extends RefCounted
## Tiendas: qué vende cada una y a qué precio (¥). Valores provisionales.
##
## `stock` = existencias limitadas (no se reponen; lo que queda se guarda en
## GameState.shop_stock). Sin `stock`, se puede comprar sin límite, siempre
## que no se pase de ItemDB.MAX_STACK en el inventario.
##
## - pidl: el supermercado (desde la fase `escaner`). En el capítulo 1 vende lo
##   justo para que se pueda comprar, pero no ir cargado.
## - wez_delta: Wez y Delta, que aparecen al azar en el túnel de Leganés Norte
##   («Túnel tren», `location`) después de la primera exploración (ver Merchants).
##   Armas caras y pocas.

const ALL := {
	"pidl": {
		"name": "Pidl",
		"items": {"pochicola": 900, "batido": 1000, "tiritas": 400, "bateria": 700},
	},
	"wez_delta": {
		"name": "Wez y Delta", "location": "punto_2",
		"items": {"tabla": 4000, "bate": 7000, "tuberia": 9000, "pistola_airsoft": 18000},
		"stock": {"tabla": 2, "bate": 1, "tuberia": 1, "pistola_airsoft": 1},
	},
}


static func shop(id: String) -> Dictionary:
	return ALL.get(id, {})


static func price(shop_id: String, item_id: String) -> int:
	return int(shop(shop_id).get("items", {}).get(item_id, 0))


## Existencias que quedan (-1 = sin límite).
static func stock(shop_id: String, item_id: String) -> int:
	var base: Dictionary = shop(shop_id).get("stock", {})
	if not base.has(item_id):
		return -1
	return int(GameState.shop_stock.get(shop_id, {}).get(item_id, base[item_id]))
