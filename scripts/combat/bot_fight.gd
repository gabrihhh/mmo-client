class_name BotFight
extends Node
## Ferramenta de desenvolvimento (`-- --bot-fight`): o jogador local veste o conjunto do Mago (cajado) e luta sozinho
## contra o boneco de treino mais perto — ataque simples + uma carta por vez.
## `-- --bot-fight=espada`: conjunto do Cavaleiro (espada), anda até o boneco e bate (o kit de treino saiu em 2026-11-17).
## `-- --bot-fight=mago` / `=cavaleiro` / `=atirador` / `=assassino` / `=curandeiro`: veste o conjunto inteiro
## ([JOGO-03], [JOGO-09]) e usa as cartas dele.
## A conta nasce pelada ([JOGO-04]): o bot veste da mochila o que faltar antes de lutar.
## Serve para ver animações, projéteis e avisos no chão sem tocar na tela ([JOGO-08]).
##
## Exemplo: `godot --path . -- --dev-user=Bot --bot-fight`. Só pede coisas ao servidor (que decide tudo).

## Argumento de linha de comando que liga o bot.
const ARG: String = "--bot-fight"
## Intervalo (s) entre uma carta e outra.
const CAST_INTERVAL: float = 2.2
## Modo → [itens a vestir (o primeiro é a arma), cartas em ordem, anda até o boneco (corpo a corpo)?].
const MODES: Dictionary[String, Array] = {
	"mago": [["arcane_staff", "mage_hat", "mage_tunic", "mage_shoes"], ["ice_lance", "arcane_nova", "starfall", "meditation", "arcane_barrier"], false],
	"cavaleiro": [["knight_sword", "knight_helm", "knight_plate", "knight_greaves"], ["line_cleave", "challenge", "rallying_cry", "steel_wall", "iron_stance"], true],
	"atirador": [["ranger_crossbow", "ranger_hood", "ranger_jerkin", "ranger_boots"], ["piercing_bolt", "bolt_rain", "quick_shot", "bandage", "leather_guard"], false],
	"assassino": [["assassin_daggers", "assassin_hood", "assassin_vest", "assassin_boots"], ["backstab", "blade_flurry", "evasion", "smoke_veil"], true],
	# Curandeiro não dá dano ([JOGO-09]): o ataque simples não pega o boneco; as cartas curam/protegem o próprio bot.
	"curandeiro": [["healer_tome", "healer_circlet", "healer_robe", "healer_sandals"], ["greater_heal", "healing_circle", "holy_shield", "grace", "aegis"], false],
}
## Modos de antes com outro nome: sem modo = "mago" (cajado), "espada" = "cavaleiro".
const MODE_ALIASES: Dictionary[String, String] = {"": "mago", "espada": "cavaleiro"}
## Corpo a corpo: chega até esta distância (m) do boneco antes de bater.
const MELEE_DISTANCE: float = 1.8

## Itens a vestir (o primeiro é a arma), cartas e se anda até o boneco.
var _wear: Array[String] = []
var _rotation: Array[String] = []
var _melee: bool = false
## Espera (s) a resposta do último "vestir" antes de pedir outro (senão repete o pedido a cada quadro).
## Segundos até o próximo golpe do ataque simples.
var _attack_wait: float = 0.0
var _equip_wait: float = 0.0

var _player: LocalPlayer = null
var _next_cast: float = 1.5
var _index: int = 0


## Cria o bot em [param parent] se o argumento estiver na linha de comando.
static func attach_if_requested(parent: Node, player: LocalPlayer) -> void:
	var mode: String = ""
	var found: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == ARG or arg.begins_with(ARG + "="):
			mode = arg.trim_prefix(ARG).trim_prefix("=")
			mode = MODE_ALIASES.get(mode, mode)
			found = MODES.has(mode)
	if not found:
		return
	var bot: BotFight = BotFight.new()
	bot.name = "BotFight"
	bot._player = player
	bot._wear.assign(MODES[mode][0])
	bot._rotation.assign(MODES[mode][1])
	bot._melee = MODES[mode][2]
	parent.add_child(bot)


func _process(delta: float) -> void:
	var network: Network = Network.instance
	if network == null or network.inventory == null or not is_instance_valid(_player):
		return
	# Veste um item por vez (o inventário novo chega antes do próximo).
	_equip_wait -= delta
	if _equip_wait > 0.0:
		return
	for item: InventoryState.Item in network.inventory.bag:
		if item.item_id in _wear:
			var worn: InventoryState.Item = network.inventory.item_in(item.slot)
			if worn == null or worn.item_id != item.item_id:
				network.send_equip(item.uid)
				_next_cast = 1.0
				_equip_wait = 0.5
				return
	var dummy: PlayerState = _nearest_dummy(network)
	if dummy == null:
		return
	var to_target: Vector3 = dummy.position - _player.global_position
	to_target.y = 0.0
	# Ataque simples livre ([JOGO-05]): um golpe na direção do boneco a cada tempo de execução (o raio do Livro também
	# fere inimigos).
	_attack_wait -= delta
	if _attack_wait <= 0.0:
		var attack: AbilityView = network.inventory.basic_attack()
		_attack_wait = maxf(attack.cast_time_s, 0.1) + 0.05
		network.send_cast(attack.id, "", to_target.x, to_target.z)
	var walk: bool = _melee and to_target.length() > MELEE_DISTANCE
	_player.bot_direction = Vector2(to_target.x, to_target.z).normalized() if walk else Vector2.ZERO
	_next_cast -= delta
	# Andar cancela o lançamento ([JOGO-06]): só lança parado.
	if _next_cast > 0.0 or walk:
		return
	_next_cast = CAST_INTERVAL
	var ability: String = _rotation[_index % _rotation.size()]
	_index += 1
	var me: Vector3 = _player.global_position
	var to_dummy: Vector3 = dummy.position - me
	match ability:
		"ice_lance", "line_cleave", "piercing_bolt":
			network.send_cast(ability, "", to_dummy.x, to_dummy.z)
		"starfall", "bolt_rain":
			network.send_cast(ability, "", dummy.x, dummy.z)
		"quick_shot", "backstab":
			network.send_cast(ability, dummy.id)
		_:
			network.send_cast(ability)


func _nearest_dummy(network: Network) -> PlayerState:
	var best: PlayerState = null
	var best_distance: float = INF
	for npc: PlayerState in network.get_npcs():
		# NPC de serviço (ferreiro, mercado, armazém) não apanha: não serve de alvo.
		if npc.dead or npc.service != "":
			continue
		var distance: float = npc.position.distance_to(_player.global_position)
		if distance < best_distance:
			best = npc
			best_distance = distance
	return best
