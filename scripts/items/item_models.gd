class_name ItemModels
extends RefCounted
## Liga cada item à peça voxel que aparece no boneco quando ele está vestido ([ART-02], [CRIA-08]) e à postura da arma.
##
## Cada item tem uma pasta em res://assets/itens/<slot>/<nome>/ ([ART-08]) com uma malha feita para cada corpo:
## male/<slot>-<nome>.glb e female/<slot>-<nome>.glb, geradas no mmo-create (voxel por camadas) **já presas no esqueleto
## padrão** do corpo voxel: o [EquipmentView] só pendura a malha no esqueleto do personagem. Corpo sem malha própria usa
## a do outro corpo (reserva: os dois corpos têm o mesmo esqueleto; a arma vem só em male/); item sem malha nenhuma
## (os conjuntos que ainda não ganharam voxel) continua valendo, mas não aparece no boneco (dono, 2026-12-07).
## Item novo: crie a pasta (mesma arquitetura), ponha as malhas e adicione a linha itemId → pasta.
## ATENÇÃO: os itemIds vêm de mmo-server/src/items/catalog.ts; o mmo-docs/tools/gerar_catalogo_itens.py lê esta tabela
## para escrever o index.md de cada pasta.

## itemId → pasta do item (res://assets/itens/<slot>/<nome>; slot: hand, head, chest, boot).
const _FOLDERS: Dictionary[String, String] = {
	"arcane_staff": "res://assets/itens/hand/mage",
	"mage_hat": "res://assets/itens/head/mage",
	"mage_tunic": "res://assets/itens/chest/mage",
	"mage_shoes": "res://assets/itens/boot/mage",
	"knight_sword": "res://assets/itens/hand/knight",
	"knight_helm": "res://assets/itens/head/knight",
	"knight_plate": "res://assets/itens/chest/knight",
	"knight_greaves": "res://assets/itens/boot/knight",
	"ranger_crossbow": "res://assets/itens/hand/ranger",
	"ranger_hood": "res://assets/itens/head/ranger",
	"ranger_jerkin": "res://assets/itens/chest/ranger",
	"ranger_boots": "res://assets/itens/boot/ranger",
	"assassin_daggers": "res://assets/itens/hand/assassin",
	"assassin_hood": "res://assets/itens/head/assassin",
	"assassin_vest": "res://assets/itens/chest/assassin",
	"assassin_boots": "res://assets/itens/boot/assassin",
	"healer_tome": "res://assets/itens/hand/healer",
	"healer_circlet": "res://assets/itens/head/healer",
	"healer_robe": "res://assets/itens/chest/healer",
	"healer_sandals": "res://assets/itens/boot/healer",
}
## Skins da Loja premium ([JOGO-37]): cosmético → nome da pasta da skin em cada slot (res://assets/itens/<slot>/<nome>,
## mesma arquitetura de um item: male/<slot>-<nome>.glb e female/). A skin de conjunto troca cabeça, peito e pés; a de
## arma troca a mão. Skin sem malha ainda (o dono aprova uma por vez no mmo-create, [CRIA-08]) = a peça normal aparece.
## ATENÇÃO: ids de mmo-server/src/premium/cosmetics.ts (COSMETICS).
const _SKIN_NAMES: Dictionary[String, String] = {
	"skin_set_knight": "skin_knight",
	"skin_set_assassin": "skin_assassin",
	"skin_set_ranger": "skin_ranger",
	"skin_set_healer": "skin_healer",
	"skin_set_mage": "skin_mage",
	"skin_weapon_knight": "skin_knight",
	"skin_weapon_assassin": "skin_assassin",
	"skin_weapon_ranger": "skin_ranger",
	"skin_weapon_healer": "skin_healer",
	"skin_weapon_mage": "skin_mage",
}
## Peças de cada conjunto (ItemDef.set) por slot: o detalhe da Loja prova a skin de conjunto com cabeça, peito e pés
## do conjunto e a de arma com a arma dele ([JOGO-27]). ATENÇÃO: MAGE_SET… em mmo-server/src/items/catalog.ts.
const SET_ITEMS: Dictionary[String, Dictionary] = {
	"Mago": {"hand": "arcane_staff", "head": "mage_hat", "chest": "mage_tunic", "feet": "mage_shoes"},
	"Cavaleiro": {"hand": "knight_sword", "head": "knight_helm", "chest": "knight_plate", "feet": "knight_greaves"},
	"Atirador": {"hand": "ranger_crossbow", "head": "ranger_hood", "chest": "ranger_jerkin", "feet": "ranger_boots"},
	"Assassino": {"hand": "assassin_daggers", "head": "assassin_hood", "chest": "assassin_vest", "feet": "assassin_boots"},
	"Curandeiro": {"hand": "healer_tome", "head": "healer_circlet", "chest": "healer_robe", "feet": "healer_sandals"},
}
## Slot do look → pasta de slot em res://assets/itens (os pés ficam em "boot").
const _SLOT_FOLDERS: Dictionary[String, String] = {"hand": "hand", "head": "head", "chest": "chest", "feet": "boot"}

## Corpos com pasta própria dentro da pasta do item. ATENÇÃO: = BODY_TYPES do servidor (corpos de jogador). Corpo de
## monstro (o zumbi) não tem pasta: usa a malha do masculino ([method model_path] cai na reserva; zumbi não veste nada).
const BODIES: Array[String] = [Protocol.BODY_MALE, Protocol.BODY_FEMALE]

## Cache de [method model_path]: "itemId|corpo" → caminho ("" = sem malha). Evita perguntar ao disco a cada troca.
static var _path_cache: Dictionary[String, String] = {}
## Postura parada por arma na mão ([CharacterAnimator.set_idle_animation]); sem linha = "idle". Só vale com a arma
## aparecendo no boneco ([EquipmentView]).
const _IDLE: Dictionary[String, String] = {
	"knight_sword": "idle_sword",
	"arcane_staff": "idle_staff",
	"ranger_crossbow": "idle_rifle",
}
## Armas em par ([EquipmentView]): a mesma malha aparece nas duas mãos (a da esquerda girada, curva do outro lado).
const _DUAL: Array[String] = ["assassin_daggers"]
## Giro da arma em volta do próprio comprimento (graus) na mão ([EquipmentView]); sem linha = 0. Sem giro, a largura
## da grade voxel fica para o lado do personagem e a espessura para cima. A besta tem o arco na espessura ([CRIA-08]):
## girada 90°, o arco fica deitado (horizontal) e o virote (coluna 0) por cima, com a empunhadura embaixo.
const _HOLD_ROLL_DEG: Dictionary[String, float] = {
	"ranger_crossbow": 90.0,
}
## Corrida por arma na mão ([CharacterAnimator.set_run_animation], [ART-11]); sem linha = "run". Só com a arma aparecendo.
const _RUN: Dictionary[String, String] = {
	"ranger_crossbow": "run_rifle",
}


## Começa a carregar, em segundo plano, as malhas de todos os itens (chamar ao abrir a zona). Sem isso, a primeira
## vez que um item aparece o jogo para para ler a malha do disco — no celular, um engasgo visível.
## [method instantiate] usa o que já carregou (ou espera terminar).
static func preload_all() -> void:
	for item_id: String in _FOLDERS:
		for body: String in BODIES:
			var path: String = model_path(item_id, body)
			if not path.is_empty() and not ResourceLoader.has_cached(path):
				ResourceLoader.load_threaded_request(path)
				_preloading.append(path)


## Caminhos pedidos por [method preload_all] que podem ainda estar carregando.
static var _preloading: Array[String] = []


## true quando todos os modelos pedidos por [method preload_all] terminaram de carregar (ou falharam). A tela de
## entrada ([ZoneLoadingScreen]) espera isto.
static func is_preloaded() -> bool:
	while not _preloading.is_empty():
		if ResourceLoader.load_threaded_get_status(_preloading.back()) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_preloading.pop_back()
	return true


## Pasta do item [param item_id] (res://assets/itens/<slot>/<nome>), ou "" se ele não tiver pasta.
static func folder(item_id: String) -> String:
	return _FOLDERS.get(item_id, "")


## Malha voxel de [param item_id] feita para o corpo [param body] ("male"/"female"): o .glb da pasta do corpo. Sem
## malha desse corpo, a do outro corpo (reserva). "" = o item não tem malha (não aparece no boneco).
static func model_path(item_id: String, body: String) -> String:
	var key: String = "%s|%s" % [item_id, body]
	if _path_cache.has(key):
		return _path_cache[key]
	var result: String = ""
	var item_folder: String = folder(item_id)
	if not item_folder.is_empty():
		# Nome do arquivo = "<slot>-<nome>", das duas últimas partes da pasta (ex.: head/knight → head-knight).
		var file_name: String = "%s-%s" % [item_folder.get_base_dir().get_file(), item_folder.get_file()]
		var order: Array[String] = [body]
		for other: String in BODIES:
			if other != body:
				order.append(other)
		for candidate_body: String in order:
			var path: String = "%s/%s/%s.glb" % [item_folder, candidate_body, file_name]
			if result.is_empty() and ResourceLoader.exists(path):
				result = path
	_path_cache[key] = result
	return result


## Malha da skin [param cosmetic_id] no slot [param slot] ("hand", "head", "chest", "feet") para o corpo [param body];
## "" = a skin não tem malha nesse slot (aparece a peça normal). Mesma regra de nome e de corpo reserva dos itens.
static func skin_model_path(cosmetic_id: String, slot: String, body: String) -> String:
	var skin: String = _SKIN_NAMES.get(cosmetic_id, "")
	var slot_folder: String = _SLOT_FOLDERS.get(slot, "")
	if skin.is_empty() or slot_folder.is_empty():
		return ""
	var key: String = "skin:%s|%s|%s" % [cosmetic_id, slot, body]
	if _path_cache.has(key):
		return _path_cache[key]
	var result: String = ""
	var order: Array[String] = [body]
	for other: String in BODIES:
		if other != body:
			order.append(other)
	for candidate_body: String in order:
		var path: String = "res://assets/itens/%s/%s/%s/%s-%s.glb" % [slot_folder, skin, candidate_body, slot_folder, skin]
		if result.is_empty() and ResourceLoader.exists(path):
			result = path
	_path_cache[key] = result
	return result


## Malha que aparece no slot [param slot] vestindo [param item_id] com o visual [param cosmetics] ([member
## PlayerState.cosmetics]): a da skin (conjunto em cabeça/peito/pés, arma na mão) se houver malha, senão a do item.
## "" = nada aparece.
static func shown_model_path(slot: String, item_id: String, cosmetics: Dictionary[String, String], body: String) -> String:
	var skin_id: String = String(cosmetics.get("weapon" if slot == "hand" else "set", ""))
	if not skin_id.is_empty():
		var skin_path: String = skin_model_path(skin_id, slot, body)
		if not skin_path.is_empty():
			return skin_path
	return model_path(item_id, body)


## Cria a cena do .glb [param path] (de [method shown_model_path]); null se vazio ou não carregou.
static func instantiate_path(path: String) -> Node3D:
	if path.is_empty():
		return null
	var scene: PackedScene = load(path) as PackedScene
	return null if scene == null else scene.instantiate() as Node3D


## true se [param item_id] tem malha para algum corpo (aparece no boneco).
static func has_model(item_id: String) -> bool:
	return not model_path(item_id, Protocol.BODY_MALE).is_empty()


## Cria a cena da malha do item [param item_id] para o corpo [param body], ou null se ele não tiver malha.
static func instantiate(item_id: String, body: String) -> Node3D:
	var path: String = model_path(item_id, body)
	if path.is_empty():
		return null
	var scene: PackedScene = load(path) as PackedScene
	if scene == null:
		push_warning("Modelo do item %s não carregou: %s" % [item_id, path])
		return null
	return scene.instantiate() as Node3D


## Corrida do personagem com [param item_id] na mão ("run" se a arma não tiver corrida própria).
static func run_animation(item_id: String) -> String:
	return _RUN.get(item_id, "run")


## true se [param item_id] é arma em par: aparece uma cópia em cada mão (adagas gêmeas do Assassino).
static func is_dual(item_id: String) -> bool:
	return _DUAL.has(item_id)


## Giro (rad) da arma [param item_id] em volta do comprimento na mão (0 se a arma não tiver giro próprio).
static func hold_roll(item_id: String) -> float:
	return deg_to_rad(_HOLD_ROLL_DEG.get(item_id, 0.0))


## Animação parada do personagem com [param item_id] na mão ("idle" se a arma não tiver postura própria).
static func idle_animation(item_id: String) -> String:
	return _IDLE.get(item_id, "idle")
