class_name ItemRarity
extends RefCounted
## Raridade dos itens ([JOGO-31]): nome e cor de cada uma. Quem sorteia é o servidor (baú dos acampamentos); o
## cliente só mostra: nome colorido e "Raro"/"Épico"... na ficha ([ItemDetailPanel]) e um filete colorido por dentro
## da moldura do quadradinho ([ItemSlot]). Comum não ganha nada (fica como antes).
##
## ATENÇÃO: ids espelhados de mmo-server/src/items/rarity.ts (RARITIES).

## Ids, da mais comum para a mais rara.
const IDS: Array[String] = ["common", "uncommon", "rare", "epic", "legendary"]
## Nome de cada uma na tela.
const NAMES: Dictionary[String, String] = {
	"common": "Comum", "uncommon": "Incomum", "rare": "Raro", "epic": "Épico", "legendary": "Lendário",
}
## Cor de cada uma (verde, azul, roxo, laranja: o padrão dos RPGs, fácil de reconhecer).
const COLORS: Dictionary[String, Color] = {
	"common": Color(0.92, 0.9, 0.86),
	"uncommon": Color(0.45, 0.9, 0.4),
	"rare": Color(0.35, 0.62, 1.0),
	"epic": Color(0.72, 0.42, 1.0),
	"legendary": Color(1.0, 0.62, 0.18),
}


## Id válido (desconhecido ou vazio = "common").
static func normalize(rarity: String) -> String:
	return rarity if rarity in IDS else "common"


## Cor da raridade [param rarity].
static func color(rarity: String) -> Color:
	return COLORS[normalize(rarity)]


## Nome da raridade [param rarity] ("Raro").
static func title(rarity: String) -> String:
	return NAMES[normalize(rarity)]


## true se é comum (sem destaque).
static func is_common(rarity: String) -> bool:
	return normalize(rarity) == "common"
