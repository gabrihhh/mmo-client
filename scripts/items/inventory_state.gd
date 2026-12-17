class_name InventoryState
extends RefCounted
## Inventário recebido do servidor (mensagem "inventory"): o que está vestido, a mochila e as
## habilidades de cada item. Só leitura: para trocar, o cliente pede ([method Network.send_equip]) e
## o servidor responde com o inventário novo. Ver mmo-docs [JOGO-04].

## Slots vestidos na ordem da HUD (3 cartas da arma, depois cabeça, peito, pés).
## ATENÇÃO: igual a EQUIP_SLOTS em mmo-server/src/items/catalog.ts.
const SLOTS: Array[String] = ["hand", "head", "chest", "feet"]


## Um item possuído (vestido ou na mochila).
class Item:
	extends RefCounted
	var uid: String = ""
	var item_id: String = ""
	## Nome no idioma atual (`item.<id>.name`, [I18n]); o nome do servidor fica de reserva.
	var name: String:
		get:
			return I18n.item_name(item_id, _name)
		set(value):
			_name = value
	## Frase curta da ficha no idioma atual (`item.<id>.desc`).
	var description: String:
		get:
			return I18n.item_desc(item_id, _description)
		set(value):
			_description = value
	## Conjunto ("Mago", "Cavaleiro", "Atirador"; é um id: dá a cor da moldura, [ItemIcons]). Na tela: [method I18n.set_name].
	var set_name: String = ""
	var _name: String = ""
	var _description: String = ""
	## Vida máxima extra enquanto vestido ([JOGO-09]).
	var bonus_hp: float = 0.0
	## Perfil do conjunto em baixo/médio/alto: "damage", "health", "healing", "cooldown" → "zero" | "low" |
	## "medium" | "high" ([JOGO-09]). Vazio = sem perfil.
	## ATENÇÃO: espelha SetProfileView em mmo-server/src/net/protocol.ts.
	var profile: Dictionary[String, String] = {}
	## "hand", "head", "chest" ou "feet"; vazio em material e poção (não se vestem, [JOGO-34]).
	var slot: String = ""
	## "equipment", "material" ou "potion" ([JOGO-34]).
	## ATENÇÃO: ItemKind do ItemView em mmo-server/src/net/protocol.ts.
	var kind: String = "equipment"
	## Unidades na vaga (peça = 1) e o máximo de uma pilha (peça = 1; empilhável = 99).
	var count: int = 1
	var max_stack: int = 1
	## Ataque simples (só armas); null nos outros.
	var basic_attack: AbilityView = null
	var abilities: Array[AbilityView] = []
	## Nível de melhoria no ferreiro ([JOGO-16]): 0 = +0, sem teto.
	var level: int = 0
	## Raridade ([JOGO-31], [ItemRarity]): "common" … "legendary". ATENÇÃO: ItemView.rarity (mmo-server protocol.ts).
	var rarity: String = "common"
	## Pontos de cada atributo ganhos no ferreiro (id de [ItemAttributes] → pontos; só os que têm).
	var attrs: Dictionary[String, int] = {}
	## Atributos que o ferreiro aceita para este item, na ordem da tela.
	var upgrade_attributes: Array[String] = []
	## Preço (moedas) e chance (0 a 1) da próxima melhoria, prontos do servidor.
	var upgrade_cost: int = 0
	var upgrade_chance: float = 1.0
	## Fusão ([JOGO-20]): experiência juntada rumo ao próximo nível, quanto ele pede e quanto este item vale se for
	## fundido em outro igual. ATENÇÃO: ItemView.xp/xpNext/fusionXp em mmo-server/src/net/protocol.ts.
	var xp: float = 0.0
	var xp_next: float = 0.0
	var fusion_xp: float = 0.0
	## Quanto a Loja do Ferreiro paga por este item, em moedas ([JOGO-23]).
	## ATENÇÃO: sellPrice do ItemView em mmo-server/src/net/protocol.ts (conta em src/items/shop.ts).
	var sell_price: int = 0
	## Vaga na grade da mochila (0 = primeira); -1 = fora da mochila ou sem vaga (o servidor sempre manda na mochila).
	## ATENÇÃO: ItemView.pos em mmo-server/src/net/protocol.ts.
	var pos: int = -1

	## Nome com o nível: "Espada Longa +3" (+0 = só o nome); pilha com a quantidade: "Areia x12" ([JOGO-34]).
	func display_name() -> String:
		if is_stackable():
			return name if count <= 1 else I18n.t("market.item_count", {"item": name, "count": count})
		return name if level <= 0 else "%s +%d" % [name, level]

	## Material, poção ou Sacola de horda ("bag", [JOGO-42]): empilha, não se veste, não vai ao Ferreiro ([JOGO-34]).
	func is_stackable() -> bool:
		return kind != "equipment"

	static func from_dict(data: Dictionary) -> Item:
		var item: Item = Item.new()
		item.uid = Protocol.read_string(data, "uid")
		item.item_id = Protocol.read_string(data, "itemId")
		item.name = Protocol.read_string(data, "name")
		item.description = Protocol.read_string(data, "description")
		item.set_name = Protocol.read_string(data, "set")
		item.slot = Protocol.read_string(data, "slot")
		var kind: String = Protocol.read_string(data, "kind")
		item.kind = kind if kind in ["equipment", "material", "potion", "bag"] else "equipment"
		item.count = maxi(1, Protocol.read_int(data, "count", 1))
		item.max_stack = maxi(1, Protocol.read_int(data, "maxStack", 1))
		item.bonus_hp = Protocol.read_float(data, "bonusHp")
		var profile: Dictionary = Protocol.read_dict(data, "profile")
		for key: String in ["damage", "health", "healing", "cooldown"]:
			var tier: String = Protocol.read_string(profile, key)
			if not tier.is_empty():
				item.profile[key] = tier
		var attack: Dictionary = Protocol.read_dict(data, "basicAttack")
		if not attack.is_empty():
			item.basic_attack = AbilityView.from_dict(attack, item.slot)
			item.basic_attack.is_basic_attack = true
		for ability: Dictionary in Protocol.read_dict_array(data, "abilities"):
			item.abilities.append(AbilityView.from_dict(ability, item.slot))
		item.level = Protocol.read_int(data, "level")
		# Sacola de horda ([JOGO-42]): o N do id (`horde_bag_<N>`) vira o "+N" dourado do slot, como o nível das roupas.
		if item.kind == "bag" and item.item_id.begins_with("horde_bag_"):
			item.level = item.item_id.trim_prefix("horde_bag_").to_int()
		item.rarity = ItemRarity.normalize(Protocol.read_string(data, "rarity"))
		var attrs: Dictionary = Protocol.read_dict(data, "attrs")
		for id: String in ItemAttributes.IDS:
			var points: int = Protocol.read_int(attrs, id)
			if points > 0:
				item.attrs[id] = points
		var allowed: Variant = data.get("upgradeAttributes")
		if allowed is Array:
			for id: Variant in allowed as Array:
				if id is String:
					item.upgrade_attributes.append(id as String)
		item.upgrade_cost = Protocol.read_int(data, "upgradeCost")
		item.upgrade_chance = Protocol.read_float(data, "upgradeChance", 1.0)
		item.xp = Protocol.read_float(data, "xp")
		item.xp_next = Protocol.read_float(data, "xpNext")
		item.fusion_xp = Protocol.read_float(data, "fusionXp")
		item.sell_price = Protocol.read_int(data, "sellPrice")
		item.pos = Protocol.read_int(data, "pos", -1)
		return item


## Item vestido em cada slot (sem chave = vazio).
var equipped: Dictionary[String, Item] = {}
## Itens na mochila.
var bag: Array[Item] = []
var bag_capacity: int = 0
## Armazém ([JOGO-26]): itens guardados, espaços (20 por aba) e preço da próxima aba (moedas).
## ATENÇÃO: storage/storageCapacity/storageTabCost do InventoryView em mmo-server/src/net/protocol.ts.
var storage: Array[Item] = []
var storage_capacity: int = 0
var storage_tab_cost: int = 0
## As 2 cartas de consumível da HUD ([JOGO-34]): poção posta e quantas há somando a mochila. Vazia = id "".
## ATENÇÃO: consumables do InventoryView em mmo-server/src/net/protocol.ts.
var consumable_ids: Array[String] = ["", ""]
var consumable_names: Array[String] = ["", ""]
var consumable_counts: Array[int] = [0, 0]
## As vagas da mochila na grade: [code]cells()[k][/code] = item da vaga k ou null (vaga livre, pode ter buraco no meio).
## Quem tem [member Item.pos] válido e livre fica nele; os outros ocupam as primeiras vagas livres (mesma regra do
## servidor, mmo-server/src/items/bagLayout.ts). Tamanho = o maior entre a capacidade e os itens.
func cells() -> Array[Item]:
	var result: Array[Item] = []
	result.resize(maxi(bag_capacity, bag.size()))
	var loose: Array[Item] = []
	for item: Item in bag:
		if item.pos >= 0 and item.pos < result.size() and result[item.pos] == null:
			result[item.pos] = item
		else:
			loose.append(item)
	var next: int = 0
	for item: Item in loose:
		while result[next] != null:
			next += 1
		result[next] = item
	return result


## O item da vaga [param index] da mochila, ou null (livre / fora da grade).
func bag_cell(index: int) -> Item:
	var all: Array[Item] = cells()
	return all[index] if index >= 0 and index < all.size() else null


## Ataque simples sem arma.
var unarmed_attack: AbilityView = AbilityView.new("punch", "Soco", "hand", AbilityView.AimType.DIRECTION, 1.5)


## Cria a partir do payload da mensagem "inventory".
static func from_dict(data: Dictionary) -> InventoryState:
	var state: InventoryState = InventoryState.new()
	var slots: Dictionary = Protocol.read_dict(data, "equipped")
	for slot: String in SLOTS:
		var item_data: Dictionary = Protocol.read_dict(slots, slot)
		if not item_data.is_empty():
			state.equipped[slot] = Item.from_dict(item_data)
	for item_data: Dictionary in Protocol.read_dict_array(data, "bag"):
		state.bag.append(Item.from_dict(item_data))
	state.bag_capacity = Protocol.read_int(data, "bagCapacity")
	for item_data: Dictionary in Protocol.read_dict_array(data, "storage"):
		var stored: Item = Item.from_dict(item_data)
		if stored != null:
			state.storage.append(stored)
	state.storage_capacity = Protocol.read_int(data, "storageCapacity")
	state.storage_tab_cost = Protocol.read_int(data, "storageTabCost")
	var cards: Variant = data.get("consumables")
	if cards is Array:
		var list: Array = cards as Array
		for i: int in range(mini(2, list.size())):
			if list[i] is Dictionary:
				var card: Dictionary = list[i] as Dictionary
				state.consumable_ids[i] = Protocol.read_string(card, "itemId")
				state.consumable_names[i] = Protocol.read_string(card, "name")
				state.consumable_counts[i] = Protocol.read_int(card, "count")
	var unarmed: Dictionary = Protocol.read_dict(data, "unarmedAttack")
	if not unarmed.is_empty():
		state.unarmed_attack = AbilityView.from_dict(unarmed, "hand")
		state.unarmed_attack.is_basic_attack = true
	return state


## Unidades de [param item_id] somando as pilhas da mochila ([JOGO-34]).
func count_of(item_id: String) -> int:
	var total: int = 0
	for item: Item in bag:
		if item.item_id == item_id:
			total += item.count
	return total


## Unidades de cada item que o jogador possui (vestido + mochila + armazém), por id. Mudar de lugar não altera o total.
func totals() -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var all: Array[Item] = []
	all.append_array(equipped.values())
	all.append_array(bag)
	all.append_array(storage)
	for item: Item in all:
		result[item.item_id] = result.get(item.item_id, 0) + item.count
	return result


## O que entrou em relação ao [param before] (null = nada a comparar): item (nome já com o idioma) → unidades a mais.
func gains_since(before: InventoryState) -> Dictionary[String, int]:
	var gained: Dictionary[String, int] = {}
	if before == null:
		return gained
	var old_totals: Dictionary[String, int] = before.totals()
	var names: Dictionary[String, String] = {}
	var all: Array[Item] = []
	all.append_array(equipped.values())
	all.append_array(bag)
	all.append_array(storage)
	for item: Item in all:
		names[item.item_id] = item.name
	var new_totals: Dictionary[String, int] = totals()
	for item_id: String in new_totals:
		var more: int = new_totals[item_id] - old_totals.get(item_id, 0)
		if more > 0:
			gained[names[item_id]] = more
	return gained


## Item vestido no [param slot], ou null.
func item_in(slot: String) -> Item:
	if not equipped.has(slot):
		return null
	return equipped[slot]


## As 6 cartas na ordem da HUD: 3 da arma, cabeça, peito, pés. Slot vazio → null nas posições dele.
func cards() -> Array[AbilityView]:
	var result: Array[AbilityView] = []
	var per_slot: Dictionary[String, int] = {"hand": 3, "head": 1, "chest": 1, "feet": 1}
	for slot: String in SLOTS:
		var item: Item = item_in(slot)
		for i: int in range(per_slot[slot]):
			result.append(item.abilities[i] if item != null and i < item.abilities.size() else null)
	return result


## Ataque simples atual: o da arma vestida, ou o soco.
func basic_attack() -> AbilityView:
	var weapon: Item = item_in("hand")
	return weapon.basic_attack if weapon != null and weapon.basic_attack != null else unarmed_attack
