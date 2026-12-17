class_name HordeData
extends RefCounted
## Dados da Horda como o servidor manda (mmo-docs [JOGO-42]): a tela da fila ([Info]), o estado da partida ([State]), o
## fim ([Result]) e o que a sacola aberta deu ([BagResult]). Só leitura/exibição: quem decide fila, hordas, votação e
## prêmio é o servidor.
##
## ATENÇÃO: espelho de HordeInfoData / HordeStateData / HordeResultData / HordeBagResultData em
## mmo-server/src/net/protocol.ts.

## Fases da partida. ATENÇÃO: HordePhaseName em mmo-server/src/net/protocol.ts.
## Esperando todos carregarem a arena (30 s no máximo; passou, a partida é cancelada).
const PHASE_LOADING: String = "loading"
## Contagem antes da horda (5-4-3-2-1 na primeira; 3-2-1 entre as outras).
const PHASE_COUNTDOWN: String = "countdown"
## Os monstros da horda em campo.
const PHASE_WAVE: String = "wave"
## Votação sair/ficar (hordas 5, 10, 15...).
const PHASE_VOTE: String = "vote"
const PHASE_OVER: String = "over"

## Votos.
const VOTE_STAY: String = "stay"
const VOTE_LEAVE: String = "leave"

## Fim da partida.
const OUTCOME_LEFT: String = "left"
const OUTCOME_WIPED: String = "wiped"
const OUTCOME_CANCELLED: String = "cancelled"


## Tela da Horda ([constant Protocol.MSG_HORDE_INFO]).
class Info:
	extends RefCounted
	## Estou numa fila ou numa janela de aceite.
	var queued: bool = false
	## Quantas entradas esperam vaga.
	var waiting: int = 0

	static func from_dict(data: Dictionary) -> Info:
		var info: Info = Info.new()
		var queued: Variant = data.get("queued")
		info.queued = queued is bool and queued == true
		info.waiting = Protocol.read_int(data, "waiting")
		return info


## Um jogador da partida.
class Member:
	extends RefCounted
	var id: String = ""
	var name: String = ""
	## Morto (assiste até a contagem seguinte).
	var dead: bool = false
	## Sem conexão (o corpo continua na arena).
	var offline: bool = false
	## Já votou.
	var voted: bool = false


## Estado da partida ([constant Protocol.MSG_HORDE_STATE]).
class State:
	extends RefCounted
	var phase: String = ""
	## Horda em jogo (na contagem, a que vai começar): também o nível dos monstros.
	var wave: int = 1
	## Segundos até a fase acabar (no instante em que chegou; [member received_ms]); 0 na horda.
	var seconds_left: int = 0
	var monsters_alive: int = 0
	var monsters_total: int = 20
	## Meu voto na votação aberta; "" = ainda não votei.
	var my_vote: String = ""
	var members: Array[Member] = []
	## Quando chegou (Time.get_ticks_msec), para contar o tempo na tela.
	var received_ms: int = 0

	## Segundos que faltam agora (conta o tempo desde que chegou).
	func seconds_now() -> int:
		return maxi(0, seconds_left - int((Time.get_ticks_msec() - received_ms) / 1000.0))

	## Mortos na partida agora.
	func dead_count() -> int:
		var count: int = 0
		for member: Member in members:
			if member.dead:
				count += 1
		return count

	## true se [param player_id] está morto (assistindo).
	func is_dead(player_id: String) -> bool:
		for member: Member in members:
			if member.id == player_id:
				return member.dead
		return false

	static func from_dict(data: Dictionary) -> State:
		var state: State = State.new()
		state.phase = Protocol.read_string(data, "phase")
		state.wave = Protocol.read_int(data, "wave", 1)
		state.seconds_left = Protocol.read_int(data, "secondsLeft")
		state.monsters_alive = Protocol.read_int(data, "monstersAlive")
		state.monsters_total = Protocol.read_int(data, "monstersTotal", 20)
		state.my_vote = Protocol.read_string(data, "myVote")
		state.received_ms = Time.get_ticks_msec()
		for entry: Dictionary in Protocol.read_dict_array(data, "members"):
			var member: Member = Member.new()
			member.id = Protocol.read_string(entry, "id")
			member.name = Protocol.read_string(entry, "name")
			member.dead = _flag(entry, "dead")
			member.offline = _flag(entry, "offline")
			member.voted = _flag(entry, "voted")
			state.members.append(member)
		return state

	static func _flag(data: Dictionary, key: String) -> bool:
		var value: Variant = data.get(key)
		return value is bool and value == true


## Fim da partida para mim ([constant Protocol.MSG_HORDE_RESULT]).
class Result:
	extends RefCounted
	## [constant OUTCOME_LEFT] / [constant OUTCOME_WIPED] / [constant OUTCOME_CANCELLED].
	var outcome: String = ""
	## Horda alcançada.
	var wave: int = 0
	var gold: int = 0
	var xp: float = 0.0
	## Sacolas de horda recebidas (1 na saída).
	var bags: int = 0
	## Meu nível real depois do prêmio.
	var level: int = 0

	static func from_dict(data: Dictionary) -> Result:
		var result: Result = Result.new()
		result.outcome = Protocol.read_string(data, "outcome")
		result.wave = Protocol.read_int(data, "wave")
		result.gold = Protocol.read_int(data, "gold")
		result.xp = Protocol.read_float(data, "xp")
		result.bags = Protocol.read_int(data, "bags")
		result.level = Protocol.read_int(data, "level")
		return result


## O que uma Sacola de horda aberta deu ([constant Protocol.MSG_HORDE_BAG_RESULT]).
class BagResult:
	extends RefCounted
	var wave: int = 0
	## Fragmentos de rubi somados.
	var fragments: int = 0
	## Equipamentos que vieram (a ficha completa, como no baú).
	var items: Array[Dictionary] = []

	static func from_dict(data: Dictionary) -> BagResult:
		var result: BagResult = BagResult.new()
		result.wave = Protocol.read_int(data, "wave")
		result.fragments = Protocol.read_int(data, "fragments")
		result.items = Protocol.read_dict_array(data, "items")
		return result
