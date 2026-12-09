class_name ZoneCatalog
extends RefCounted
## Arquivos de cada zona comum ([MUN-06]): o mapa voxel (gerado no mmo-create, [CRIA-10] / [CRIA-11]), a imagem das
## alturas do chão ([ZoneTerrain]), o mapa do Menu ([ZoneMap]) e as zonas de nível/fogueiras ([ZoneInfo]). A zona atual
## é a do último welcome ([member Network.zone_id]); [VoxelZoneScenery] liga tudo ao montar o cenário.
## ATENÇÃO: os ids, nomes, níveis e casas na grade = WORLD_MAPS em mmo-server/src/zones/world.ts; as metades e passos
## = o `half`, `tile` (× 0,05 m) e `mapMeters` dos jobs `lobby-voxel` / `mapa-<id>-voxel` no mmo-create.

## Lobby: castelo com a praça redonda (sem PvP), no meio da grade 3x3.
const LOBBY: String = "lobby"

## Por zona: [code]model[/code] (o .glb voxel só com o chão, um objeto por bloco de 40 m), [code]props[/code] (lista dos
## cenários e de cada cópia, desenhados em MultiMesh; malha de cada um em [code]props_dir[/code]/<nome>.glb),
## [code]height[/code] (imagem das alturas: um ponto a cada [code]height_step[/code] m de −[code]half[/code] a
## +[code]half[/code]), [code]map[/code] (mapa do Menu, [code]map_step[/code] m por pixel de −half a +half),
## [code]info[/code] (zonas de nível e fogueiras; vazio = nenhuma), [code]arrival[/code] (aviso ao chegar na zona),
## [code]min_level[/code]/[code]max_level[/code] (faixa recomendada: abaixo dela o aviso de chegada diz o nível) e
## [code]grid[/code] (casa na grade 3x3 do mundo, [MUN-07]: x e z de −1 a 1; o lobby é (0, 0)).
## Os mapas da grade são gerados no mmo-create (`npm run create -- world`, jobs `mapa-<id>-voxel`, [CRIA-13]).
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
		"min_level": 0,
		"max_level": 0,
		"grid": Vector2i(0, 0),
	},
	"campina": {
		"model": "res://assets/zones/campina/campina.glb",
		"height": "res://assets/zones/campina/campina_height.png",
		"map": "res://assets/zones/campina/campina_map.png",
		"info": "res://assets/zones/campina/campina_info.json",
		"arrival": "Campina dos Novatos · nv 0-5 · PvP ligado",
		"props": "res://assets/zones/campina/campina_props.json",
		"props_dir": "res://assets/zones/campina/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 0,
		"max_level": 5,
		"grid": Vector2i(0, 1),
	},
	"bosque": {
		"model": "res://assets/zones/bosque/bosque.glb",
		"height": "res://assets/zones/bosque/bosque_height.png",
		"map": "res://assets/zones/bosque/bosque_map.png",
		"info": "res://assets/zones/bosque/bosque_info.json",
		"arrival": "Bosque dos Gemidos · nv 5-10 · PvP ligado",
		"props": "res://assets/zones/bosque/bosque_props.json",
		"props_dir": "res://assets/zones/bosque/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 5,
		"max_level": 10,
		"grid": Vector2i(1, 0),
	},
	"vala": {
		"model": "res://assets/zones/vala/vala.glb",
		"height": "res://assets/zones/vala/vala_height.png",
		"map": "res://assets/zones/vala/vala_map.png",
		"info": "res://assets/zones/vala/vala_info.json",
		"arrival": "Vala dos Esquecidos · nv 10-15 · PvP ligado",
		"props": "res://assets/zones/vala/vala_props.json",
		"props_dir": "res://assets/zones/vala/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 10,
		"max_level": 15,
		"grid": Vector2i(0, -1),
	},
	"charco": {
		"model": "res://assets/zones/charco/charco.glb",
		"height": "res://assets/zones/charco/charco_height.png",
		"map": "res://assets/zones/charco/charco_map.png",
		"info": "res://assets/zones/charco/charco_info.json",
		"arrival": "Charco Podre · nv 15-20 · PvP ligado",
		"props": "res://assets/zones/charco/charco_props.json",
		"props_dir": "res://assets/zones/charco/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 15,
		"max_level": 20,
		"grid": Vector2i(-1, 0),
	},
	"ruinas": {
		"model": "res://assets/zones/ruinas/ruinas.glb",
		"height": "res://assets/zones/ruinas/ruinas_height.png",
		"map": "res://assets/zones/ruinas/ruinas_map.png",
		"info": "res://assets/zones/ruinas/ruinas_info.json",
		"arrival": "Ruínas Caídas · nv 20-25 · PvP ligado",
		"props": "res://assets/zones/ruinas/ruinas_props.json",
		"props_dir": "res://assets/zones/ruinas/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 20,
		"max_level": 25,
		"grid": Vector2i(1, 1),
	},
	"cemiterio": {
		"model": "res://assets/zones/cemiterio/cemiterio.glb",
		"height": "res://assets/zones/cemiterio/cemiterio_height.png",
		"map": "res://assets/zones/cemiterio/cemiterio_map.png",
		"info": "res://assets/zones/cemiterio/cemiterio_info.json",
		"arrival": "Cemitério Antigo · nv 25-30 · PvP ligado",
		"props": "res://assets/zones/cemiterio/cemiterio_props.json",
		"props_dir": "res://assets/zones/cemiterio/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 25,
		"max_level": 30,
		"grid": Vector2i(-1, 1),
	},
	"forte": {
		"model": "res://assets/zones/forte/forte.glb",
		"height": "res://assets/zones/forte/forte_height.png",
		"map": "res://assets/zones/forte/forte_map.png",
		"info": "res://assets/zones/forte/forte_info.json",
		"arrival": "Forte Sangrento · nv 30-35 · PvP ligado",
		"props": "res://assets/zones/forte/forte_props.json",
		"props_dir": "res://assets/zones/forte/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 30,
		"max_level": 35,
		"grid": Vector2i(1, -1),
	},
	"trono": {
		"model": "res://assets/zones/trono/trono.glb",
		"height": "res://assets/zones/trono/trono_height.png",
		"map": "res://assets/zones/trono/trono_map.png",
		"info": "res://assets/zones/trono/trono_info.json",
		"arrival": "Trono do Rei Zumbi · nv 35-40 · PvP ligado",
		"props": "res://assets/zones/trono/trono_props.json",
		"props_dir": "res://assets/zones/trono/props/",
		"half": 95.0,
		"height_step": 0.5,
		"map_step": 1.0,
		"min_level": 35,
		"max_level": 40,
		"grid": Vector2i(-1, -1),
	},
}


## As 9 casas da grade do mundo ([MUN-07]) para o Mapa do Menu: casa (x, z), nome curto, faixa de nível e se já
## existe (mapa fechado = "Em breve"). ATENÇÃO: = WORLD_MAPS em mmo-server/src/zones/world.ts.
const WORLD_GRID: Array[Dictionary] = [
	{"grid": Vector2i(-1, -1), "name": "Trono", "min": 35, "max": 40, "open": true},
	{"grid": Vector2i(0, -1), "name": "Vala", "min": 10, "max": 15, "open": true},
	{"grid": Vector2i(1, -1), "name": "Forte", "min": 30, "max": 35, "open": true},
	{"grid": Vector2i(-1, 0), "name": "Charco", "min": 15, "max": 20, "open": true},
	{"grid": Vector2i(0, 0), "name": "Lobby", "min": 0, "max": 0, "open": true},
	{"grid": Vector2i(1, 0), "name": "Bosque", "min": 5, "max": 10, "open": true},
	{"grid": Vector2i(-1, 1), "name": "Cemitério", "min": 25, "max": 30, "open": true},
	{"grid": Vector2i(0, 1), "name": "Campina", "min": 0, "max": 5, "open": true},
	{"grid": Vector2i(1, 1), "name": "Ruínas", "min": 20, "max": 25, "open": true},
]


## Zona escolhida à mão por ferramentas sem servidor (ex.: tools/placeholders/preview_zone.gd); vazio = a do welcome.
static var forced_id: String = ""


## Id da zona atual (do welcome); fora do jogo (testes, ferramentas) ou zona sem entrada aqui (arena), o lobby.
static func current_id() -> String:
	if ZONES.has(forced_id):
		return forced_id
	if Network.instance != null and ZONES.has(Network.instance.zone_id):
		return Network.instance.zone_id
	return LOBBY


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


## Número inteiro [param key] ("min_level", "max_level") da zona atual.
static func integer(key: String) -> int:
	var value: Variant = current().get(key, 0)
	return value if value is int else 0


## Casa na grade 3x3 do mundo ([MUN-07]) da zona [param zone_id] (x e z de −1 a 1); fora da grade, (0, 0).
static func grid_of(zone_id: String) -> Vector2i:
	var data: Dictionary = ZONES.get(zone_id, {})
	var value: Variant = data.get("grid", Vector2i.ZERO)
	return value if value is Vector2i else Vector2i.ZERO
