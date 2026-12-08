class_name ZoneCatalog
extends RefCounted
## Arquivos de cada zona comum ([MUN-06]): o mapa voxel (gerado no mmo-create, [CRIA-10] / [CRIA-11]), a imagem das
## alturas do chão ([ZoneTerrain]), o mapa do Menu ([ZoneMap]) e as zonas de nível/fogueiras ([ZoneInfo]). A zona atual
## é a do último welcome ([member Network.zone_id]); [VoxelZoneScenery] liga tudo ao montar o cenário.
## ATENÇÃO: os ids = LOBBY_ZONE_ID / MAP_0_40_ZONE_ID em mmo-server/src/zones/zones.ts; as metades e passos = o
## `half`, `tile` (× 0,05 m) e `mapMeters` dos jobs `lobby-voxel` / `mapa-0-40-voxel` no mmo-create.

## Lobby: castelo com a praça redonda (sem PvP).
const LOBBY: String = "lobby"
## Mapa do nível 0 ao 40.
const MAP_0_40: String = "map_0_40"

## Por zona: [code]model[/code] (o .glb voxel só com o chão, um objeto por bloco de 40 m), [code]props[/code] (lista dos
## cenários e de cada cópia, desenhados em MultiMesh; malha de cada um em [code]props_dir[/code]/<nome>.glb),
## [code]height[/code] (imagem das alturas: um ponto a cada [code]height_step[/code] m de −[code]half[/code] a
## +[code]half[/code]), [code]map[/code] (mapa do Menu, [code]map_step[/code] m por pixel de −half a +half),
## [code]info[/code] (zonas de nível e fogueiras; vazio = nenhuma) e [code]arrival[/code] (aviso ao chegar na zona).
const ZONES: Dictionary[String, Dictionary] = {
	LOBBY: {
		"model": "res://assets/zones/lobby/lobby.glb",
		"height": "res://assets/zones/lobby/lobby_height.png",
		"map": "res://assets/zones/lobby/lobby_map.png",
		"info": "",
		"arrival": "Lobby · área segura (sem PvP)",
		"props": "res://assets/zones/lobby/lobby_props.json",
		"props_dir": "res://assets/zones/lobby/props/",
		"half": 40.0,
		"height_step": 0.25,
		"map_step": 0.5,
	},
	MAP_0_40: {
		"model": "res://assets/zones/map_0_40/map_0_40.glb",
		"height": "res://assets/zones/map_0_40/map_0_40_height.png",
		"map": "res://assets/zones/map_0_40/map_0_40_map.png",
		"info": "res://assets/zones/map_0_40/map_0_40_info.json",
		"arrival": "Mapa 0-40 · a praça é segura, fora dela o PvP vale",
		"props": "res://assets/zones/map_0_40/map_0_40_props.json",
		"props_dir": "res://assets/zones/map_0_40/props/",
		"half": 170.0,
		"height_step": 0.5,
		"map_step": 2.0,
	},
}


## Zona escolhida à mão por ferramentas sem servidor (ex.: tools/placeholders/preview_zone.gd); vazio = a do welcome.
static var forced_id: String = ""


## Id da zona atual (do welcome); fora do jogo (testes, ferramentas) ou zona sem entrada aqui (arena), o mapa 0-40.
static func current_id() -> String:
	if ZONES.has(forced_id):
		return forced_id
	if Network.instance != null and ZONES.has(Network.instance.zone_id):
		return Network.instance.zone_id
	return MAP_0_40


## Dados da zona atual ([constant ZONES]).
static func current() -> Dictionary:
	return ZONES[current_id()]


## Texto ou caminho [param key] ("model", "props", "props_dir", "height", "map", "info", "arrival") da zona atual.
static func path(key: String) -> String:
	var value: Variant = current().get(key, "")
	return value if value is String else ""


## Número [param key] ("half", "height_step", "map_step") da zona atual.
static func number(key: String) -> float:
	var value: Variant = current().get(key, 0.0)
	return value if value is float else 0.0
