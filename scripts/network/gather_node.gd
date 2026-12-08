class_name GatherNode
extends RefCounted
## Um ponto de coleta do mapa ([JOGO-34]): montinho de areia ou cogumelo. Vem no welcome ([member Network.gather_nodes]);
## some só para quem coletou e volta sozinho depois de [member hidden_until_ms].
## ATENÇÃO: espelha GatherNodeView em mmo-server/src/net/protocol.ts.

## Distância máxima (m) para o botão "Coletar" aparecer. ATENÇÃO: GATHER_RANGE em mmo-server/src/zones/gathering.ts
## (lá soma o corpo, 0,4 m: o botão aparece um pouco antes do limite do servidor, nunca depois).
const RANGE: float = 2.5

var id: String = ""
## "sand", "red_mushroom" ou "blue_mushroom".
var item_id: String = ""
## Posição no chão (m).
var x: float = 0.0
var z: float = 0.0
## Até quando (ms de [method Time.get_ticks_msec]) está sumido para mim; 0 / passado = visível.
var hidden_until_ms: int = 0


## Lê do welcome; null se faltar o id.
static func from_dict(data: Dictionary) -> GatherNode:
	var node: GatherNode = GatherNode.new()
	node.id = Protocol.read_string(data, "id")
	node.item_id = Protocol.read_string(data, "itemId")
	node.x = Protocol.read_float(data, "x")
	node.z = Protocol.read_float(data, "z")
	return node if not node.id.is_empty() else null


## Está visível (não coletei há pouco)?
func is_available() -> bool:
	return Time.get_ticks_msec() >= hidden_until_ms
