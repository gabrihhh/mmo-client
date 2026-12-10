class_name CraftRecipe
extends RefCounted
## Uma receita da Fornalha (aba do Ferreiro) ou da Bancada de alquimia ([JOGO-34]), do welcome
## ([member Network.recipes]). ATENÇÃO: espelha RecipeView em mmo-server/src/net/protocol.ts.

var id: String = ""
## "furnace" (Fornalha) ou "alchemy" (Bancada).
var station: String = ""
## Ingredientes por vez: item_id → quantidade (na ordem do servidor em [member ingredient_ids]).
var ingredient_ids: Array[String] = []
var ingredient_names: Dictionary[String, String] = {}
var ingredient_amounts: Dictionary[String, int] = {}
## O que sai e quantas unidades por vez.
var output: String = ""
var output_name: String = ""
var amount: int = 1


## Lê do welcome; null se faltar o id.
static func from_dict(data: Dictionary) -> CraftRecipe:
	var recipe: CraftRecipe = CraftRecipe.new()
	recipe.id = Protocol.read_string(data, "id")
	recipe.station = Protocol.read_string(data, "station")
	recipe.output = Protocol.read_string(data, "output")
	recipe.output_name = Protocol.read_string(data, "outputName")
	recipe.amount = maxi(1, Protocol.read_int(data, "amount", 1))
	for ingredient: Dictionary in Protocol.read_dict_array(data, "ingredients"):
		var item_id: String = Protocol.read_string(ingredient, "itemId")
		if item_id.is_empty():
			continue
		recipe.ingredient_ids.append(item_id)
		recipe.ingredient_names[item_id] = Protocol.read_string(ingredient, "name")
		recipe.ingredient_amounts[item_id] = maxi(1, Protocol.read_int(ingredient, "amount", 1))
	return recipe if not recipe.id.is_empty() else null


## Quantas vezes dá para fazer com a mochila de [param inventory] (só ingredientes; espaço o servidor confere).
func max_times(inventory: InventoryState) -> int:
	if inventory == null or ingredient_ids.is_empty():
		return 0
	var times: int = 999
	for item_id: String in ingredient_ids:
		times = mini(times, inventory.count_of(item_id) / ingredient_amounts[item_id])
	return times


## "2 Areia" / "1 Cogumelo vermelho + 1 Vidro": ingredientes de uma vez, para a tela.
func ingredients_text(times: int = 1) -> String:
	var parts: Array[String] = []
	for item_id: String in ingredient_ids:
		parts.append("%d %s" % [ingredient_amounts[item_id] * times, I18n.item_name(item_id, ingredient_names[item_id])])
	return " + ".join(parts)
