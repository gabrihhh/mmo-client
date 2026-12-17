class_name HordeClient
extends RefCounted
## Cliente da Horda ([JOGO-42]): recebe as mensagens `horde_*` do servidor e as repassa como sinais, guarda o estado da
## partida (fase, horda, monstros, votação) e manda os pedidos (fila, aceite, voto, abrir sacola). O [Network] só cria
## este objeto, entrega a ele as mensagens `horde_*` ([method handle]) e o welcome da arena ([method on_welcome]).
## Quem decide fila, hordas, votação e prêmio é o servidor.
##
## ATENÇÃO: espelho de mmo-server/src/net/protocol.ts (Horde*) e de mmo-server/src/horde/.

## Tela da Horda chegou (fila e quantos esperam).
signal info_received(info: HordeData.Info)
## "Partida encontrada": [param seconds] para aceitar, [param total] jogadores (o grupo todo aceita).
signal found(seconds: int, total: int)
## Quantos já aceitaram a partida encontrada.
signal accept_status(accepted: int, total: int)
## A partida encontrada caiu, sem punição: [param reason] "you_refused" / "other_refused" / "left".
signal cancelled(reason: String)
## Estado novo da partida (também em [member state]).
signal state_changed(state: HordeData.State)
## Fim da partida para mim (prêmio já aplicado na conta).
signal result_received(result: HordeData.Result)
## O que uma Sacola de horda aberta deu.
signal bag_opened(result: HordeData.BagResult)

## Raio do muro redondo da arena (m, do welcome; só vale com `kind` "horde").
var radius: float = 0.0
## Último estado da partida; null fora de uma partida.
var state: HordeData.State = null

## Fim da partida ainda não mostrado: chega junto com o welcome da volta ao lobby, quando a cena ainda vai trocar; a
## zona que abrir mostra e limpa ([method take_result]).
var _pending_result: HordeData.Result = null
## Envia uma mensagem ao servidor: (type: String, data: Dictionary).
var _sender: Callable


func _init(sender: Callable) -> void:
	_sender = sender


## Welcome novo: guarda o raio da arena; fora da Horda esquece a partida.
func on_welcome(is_horde: bool, data: Dictionary) -> void:
	var horde: Dictionary = Protocol.read_dict(data, "horde")
	radius = Protocol.read_float(horde, "radius") if is_horde else 0.0
	if not is_horde:
		state = null


## Esquece tudo (desconectou).
func reset() -> void:
	state = null
	radius = 0.0
	_pending_result = null


## Fim da partida esperando para aparecer (e o esquece); null = nenhum.
func take_result() -> HordeData.Result:
	var result: HordeData.Result = _pending_result
	_pending_result = null
	return result


## Trata uma mensagem do servidor; `false` = não é da Horda.
func handle(type: String, data: Dictionary) -> bool:
	match type:
		Protocol.MSG_HORDE_INFO:
			info_received.emit(HordeData.Info.from_dict(data))
		Protocol.MSG_HORDE_FOUND:
			found.emit(Protocol.read_int(data, "seconds"), Protocol.read_int(data, "total"))
		Protocol.MSG_HORDE_ACCEPT_STATUS:
			accept_status.emit(Protocol.read_int(data, "accepted"), Protocol.read_int(data, "total"))
		Protocol.MSG_HORDE_CANCELLED:
			cancelled.emit(Protocol.read_string(data, "reason"))
		Protocol.MSG_HORDE_STATE:
			state = HordeData.State.from_dict(data)
			state_changed.emit(state)
		Protocol.MSG_HORDE_RESULT:
			_pending_result = HordeData.Result.from_dict(data)
			result_received.emit(_pending_result)
		Protocol.MSG_HORDE_BAG_RESULT:
			bag_opened.emit(HordeData.BagResult.from_dict(data))
		_:
			return false
	return true


## Pede a tela da Horda (resposta em [signal info_received]).
func send_open() -> void:
	_sender.call(Protocol.MSG_HORDE_OPEN, {})


## Entra na fila (solo, ou o grupo inteiro se eu sou o líder; só no lobby: o servidor confere).
func send_queue() -> void:
	_sender.call(Protocol.MSG_HORDE_QUEUE, {})


## Sai da fila (na janela de aceite cancela a partida de todos, sem punição).
func send_leave() -> void:
	_sender.call(Protocol.MSG_HORDE_LEAVE, {})


## Aceita (true) ou recusa (false) a partida encontrada.
func send_answer(accept: bool) -> void:
	_sender.call(Protocol.MSG_HORDE_ACCEPT if accept else Protocol.MSG_HORDE_DECLINE, {})


## A arena terminou de carregar: a contagem 5-1 começa quando todos mandarem (30 s no máximo).
func send_ready() -> void:
	_sender.call(Protocol.MSG_HORDE_READY, {})


## Voto da votação: [constant HordeData.VOTE_STAY] ou [constant HordeData.VOTE_LEAVE].
func send_vote(choice: String) -> void:
	_sender.call(Protocol.MSG_HORDE_VOTE, {"choice": choice})


## Abre a Sacola de horda [param uid] da mochila (só fora da arena).
func send_bag_open(uid: String) -> void:
	_sender.call(Protocol.MSG_HORDE_BAG_OPEN, {"uid": uid})
