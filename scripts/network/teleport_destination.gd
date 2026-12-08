class_name TeleportDestination
extends RefCounted
## Um destino do portal da zona ([MUN-06]), como vem no `welcome` (`teleports`): a zona, o nome na janela de teleporte e
## a faixa de nível recomendada (só informação; -1 = sem faixa, ex.: o Lobby).
## ATENÇÃO: TeleportDestination em mmo-server/src/net/protocol.ts.

## Id da zona (vai no [constant Protocol.MSG_TELEPORT]).
var zone: String = ""
## Nome na janela ("Mapa 0-40", "Lobby").
var name: String = ""
var min_level: int = -1
var max_level: int = -1


## Lê um destino do welcome; null se faltar a zona.
static func from_dict(data: Dictionary) -> TeleportDestination:
	var destination: TeleportDestination = TeleportDestination.new()
	destination.zone = Protocol.read_string(data, "zone")
	if destination.zone.is_empty():
		return null
	destination.name = Protocol.read_string(data, "name")
	if destination.name.is_empty():
		destination.name = destination.zone
	destination.min_level = Protocol.read_int(data, "minLevel", -1)
	destination.max_level = Protocol.read_int(data, "maxLevel", -1)
	return destination


## "nv 0-40" (vazio sem faixa).
func level_text() -> String:
	if min_level < 0 or max_level < 0:
		return ""
	return "nv %d-%d" % [min_level, max_level]
