class_name ZoneExit
extends RefCounted
## Uma saída da zona ([MUN-07]), como vem no welcome ([member Network.exits]): o arco na borda de um mapa da grade (no
## lobby, o portão no muro) que leva à zona [member to]. Passar é andando: encostar no arco aberto faz o servidor mandar
## o welcome da outra zona. A [Zone] escreve a placa em cima ([member name] e níveis) e o aviso de nível ao chegar.
## ATENÇÃO: espelha ExitView em mmo-server/src/net/protocol.ts.

## Zona de destino (ex.: "campina", "lobby").
var to: String = ""
## Nome do destino (placa do arco).
var name: String = ""
## Faixa de nível recomendada do destino; o lobby vem com 0 e 0 (sem faixa).
var min_level: int = 0
var max_level: int = 0
## Meio do arco no chão (m).
var x: float = 0.0
var z: float = 0.0
## Para onde o arco leva (graus): 0 = sul/+Z, 90 = leste/+X, 180 = norte/−Z, 270 = oeste/−X.
var facing: float = 0.0
## O mapa do outro lado ainda não existe ("Em breve"): o arco aparece fechado e não passa.
var closed: bool = false


## Lê do welcome; null se faltar o destino.
static func from_dict(data: Dictionary) -> ZoneExit:
	var exit: ZoneExit = ZoneExit.new()
	exit.to = Protocol.read_string(data, "to")
	exit.name = Protocol.read_string(data, "name")
	exit.min_level = Protocol.read_int(data, "minLevel")
	exit.max_level = Protocol.read_int(data, "maxLevel")
	exit.x = Protocol.read_float(data, "x")
	exit.z = Protocol.read_float(data, "z")
	exit.facing = Protocol.read_float(data, "facing")
	var closed_value: Variant = data.get("closed")
	exit.closed = closed_value is bool and closed_value == true
	return exit if not exit.to.is_empty() else null


## Texto da placa: "Nome" + "nv a-b" (sem faixa no lobby) + "Em breve" quando fechado.
func label() -> String:
	var text: String = I18n.map_name(to, name)
	if max_level > 0:
		text += "\n" + I18n.t("zone.level_range", {"min": min_level, "max": max_level})
	if closed:
		text += "\n" + I18n.t("zone.coming_soon")
	return text
