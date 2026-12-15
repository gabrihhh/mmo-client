class_name CastleState
extends RefCounted
## Castelo das guildas do mapa em que estou ([JOGO-29]), como vem em [constant Protocol.MSG_CASTLE_STATE]: dono, cavaleiros,
## bandeira, capturas e baú. Só exibição: o servidor decide tudo. [member capture_ends_in] e [member treasury] são só meus.
##
## ATENÇÃO: espelho de CastleStateData em mmo-server/src/net/protocol.ts.

## Id do mapa (= da zona).
var map_id: String = ""
## Guilda dona; vazio = sem dono. [member owner_tag] e [member owner_name] para o chip "Castelo [TAG]" e a bandeira.
var owner_guild_id: String = ""
var owner_tag: String = ""
var owner_name: String = ""
## Cavaleiros vivos e total (o boss conta). A bandeira aparece com 0 vivos.
var knights_alive: int = 0
var knights_total: int = 0
## A bandeira está de pé?
var flag_active: bool = false
## Ids de quem está capturando agora.
var capturers: Array[String] = []
## Segundos que faltam para a MINHA captura terminar; -1 = não estou capturando.
var capture_ends_in: float = -1.0
## Bolsas no baú (só a quantidade).
var chest_bags: int = 0
## Gold no cofre, só se sou da guilda dona; -1 = não sou.
var treasury: int = -1
## Segundos até a próxima bolsa (relógio global de 3 h) no instante em que a mensagem chegou; -1 = relógio parado.
var next_payout_in: float = -1.0
## [method Time.get_ticks_msec] de quando a mensagem chegou: o cliente conta sozinho entre as mensagens.
var received_msec: int = 0


## Tem dono?
func has_owner() -> bool:
	return not owner_guild_id.is_empty()


## Segundos que faltam para a próxima bolsa, contados no aparelho desde a mensagem; -1 = relógio parado.
func payout_seconds_left(now_msec: int = Time.get_ticks_msec()) -> float:
	if next_payout_in < 0.0:
		return -1.0
	return maxf(0.0, next_payout_in - float(now_msec - received_msec) / 1000.0)


## Estou capturando?
func is_capturing() -> bool:
	return capture_ends_in >= 0.0


## Lê o `castle_state` do servidor. Campos faltando viram o valor neutro.
static func from_dict(data: Dictionary) -> CastleState:
	var state: CastleState = CastleState.new()
	state.map_id = Protocol.read_string(data, "mapId")
	state.owner_guild_id = Protocol.read_string(data, "ownerGuildId")
	state.owner_tag = Protocol.read_string(data, "ownerTag")
	state.owner_name = Protocol.read_string(data, "ownerName")
	state.knights_alive = Protocol.read_int(data, "knightsAlive")
	state.knights_total = Protocol.read_int(data, "knightsTotal")
	var flag: Variant = data.get("flagActive")
	state.flag_active = flag is bool and flag == true
	var ids: Variant = data.get("capturers")
	if ids is Array:
		var list: Array = ids
		for id: Variant in list:
			if id is String:
				var text: String = id
				state.capturers.append(text)
	state.capture_ends_in = Protocol.read_float(data, "captureEndsIn", -1.0)
	state.chest_bags = Protocol.read_int(data, "chestBags")
	state.treasury = Protocol.read_int(data, "treasury", -1)
	state.next_payout_in = Protocol.read_float(data, "nextPayoutIn", -1.0)
	state.received_msec = Time.get_ticks_msec()
	return state


## Bolsas do castelo na zona ([constant Protocol.MSG_BAG_STATE]): quem carrega, as do chão e o círculo de PvP livre.
## ATENÇÃO: espelho de BagStateData em mmo-server/src/net/protocol.ts.
class BagState:
	extends RefCounted
	## Uma bolsa no chão: id e ponto (m, coordenadas do mapa). O valor é segredo de quem a leva.
	class Drop:
		extends RefCounted
		var id: String = ""
		var x: float = 0.0
		var z: float = 0.0

	## Ids de quem carrega uma bolsa.
	var carriers: Array[String] = []
	var drops: Array[Drop] = []
	## Raio (m) do círculo de PvP livre em volta de cada carregador e de cada bolsa no chão.
	var radius: float = 40.0
	## Gold da bolsa que EU carrego; -1 = não carrego.
	var my_gold: int = -1
	## Segundos que faltam para eu terminar de pegar uma bolsa do chão; -1 = não estou pegando.
	var pickup_ends_in: float = -1.0

	## Eu carrego uma bolsa?
	func carrying() -> bool:
		return my_gold >= 0

	## Estou pegando uma bolsa do chão?
	func is_picking_up() -> bool:
		return pickup_ends_in >= 0.0

	## Lê o `bag_state` do servidor.
	static func from_dict(data: Dictionary) -> BagState:
		var state: BagState = BagState.new()
		var ids: Variant = data.get("carriers")
		if ids is Array:
			var list: Array = ids
			for id: Variant in list:
				if id is String:
					var text: String = id
					state.carriers.append(text)
		for entry: Dictionary in Protocol.read_dict_array(data, "drops"):
			var drop: Drop = Drop.new()
			drop.id = Protocol.read_string(entry, "id")
			drop.x = Protocol.read_float(entry, "x")
			drop.z = Protocol.read_float(entry, "z")
			state.drops.append(drop)
		state.radius = Protocol.read_float(data, "radius", 40.0)
		state.my_gold = Protocol.read_int(data, "myGold", -1)
		state.pickup_ends_in = Protocol.read_float(data, "pickupEndsIn", -1.0)
		return state
