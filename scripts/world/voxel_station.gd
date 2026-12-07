class_name VoxelStation
extends Node3D
## Estação fixa da praça em voxel ([CRIA-09]): a **forja do Ferreiro** ([JOGO-16]), a **tenda do Mercador**
## ([JOGO-25]) ou o **Armazém** ([JOGO-26]), no lugar do NPC de serviço do servidor, pousada no chão, com o nome em
## cima. O modelo vem do mmo-create (`kind: "prop"`, cor por vértice, origem no chão, frente em +Z) e recebe o
## [VoxelMaterial]. Não anda, não é alvo nem leva dano; perto dela a HUD mostra o botão do serviço.

## Modelo, giro em Y (graus; 45 = de frente para a câmera isométrica, [CLI-02]) e altura do nome (m) de cada serviço.
## ATENÇÃO: as chaves são os `service` do mmo-server (`TEST_NPCS` em `src/zones/zones.ts`).
const STATIONS: Dictionary[String, Dictionary] = {
	"blacksmith": {"scene": preload("res://assets/props/blacksmith/blacksmith.glb"), "facing": 25.0, "label_height": 3.3},
	"market": {"scene": preload("res://assets/props/market/market.glb"), "facing": 45.0, "label_height": 3.2},
	"storage": {"scene": preload("res://assets/props/storage/storage.glb"), "facing": 35.0, "label_height": 3.3},
}


## Se [param service] tem estação voxel (senão o NPC aparece como personagem/boneco).
static func handles(service: String) -> bool:
	return STATIONS.has(service)


## Põe a estação de `state.service` no lugar de [param state] (o NPC do servidor), no chão da zona.
func setup(state: PlayerState) -> void:
	var info: Dictionary = STATIONS[state.service]
	var scene: PackedScene = info["scene"]
	var facing: float = info["facing"]
	var label_height: float = info["label_height"]
	name = "Station_%s" % state.id
	position = Vector3(state.x, ZoneTerrain.height_at(state.x, state.z), state.z)
	rotation_degrees.y = facing
	var model: Node = scene.instantiate()
	VoxelMaterial.apply(model)
	add_child(model)
	var label: Label3D = Label3D.new()
	label.text = state.name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.0065
	label.font_size = 40
	label.outline_size = 10
	label.position = Vector3(0.0, label_height, 0.0)
	label.modulate = Color(1.0, 0.85, 0.45)
	add_child(label)
