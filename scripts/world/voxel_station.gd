class_name VoxelStation
extends Node3D
## Estação fixa em voxel ([CRIA-09]): a **forja do Ferreiro** ([JOGO-16]), a **tenda do Mercador** ([JOGO-25]), o
## **Armazém** ([JOGO-26]) — os três em base redonda de 4 m, nos encaixes da praça do lobby ([CRIA-11]) — ou o
## **portal** de teleporte ([MUN-06]), no lugar do NPC de serviço do servidor, pousada no chão, com o nome em cima. O
## modelo vem do mmo-create (`kind: "prop"`, cor por vértice, origem no chão, frente em +Z) e recebe o
## [VoxelMaterial]. Fica **de frente para o centro da praça** (a origem; no centro, o portal olha para o sul, para a
## câmera). Não anda, não é alvo nem leva dano; perto dela a HUD mostra o botão do serviço.

## Modelo e altura do nome (m) de cada serviço.
## ATENÇÃO: as chaves são os `service` do mmo-server (`TEST_NPCS` em `src/zones/zones.ts`).
const STATIONS: Dictionary[String, Dictionary] = {
	"blacksmith": {"scene": preload("res://assets/props/blacksmith/blacksmith.glb"), "label_height": 3.4},
	"market": {"scene": preload("res://assets/props/market/market.glb"), "label_height": 3.5},
	"storage": {"scene": preload("res://assets/props/storage/storage.glb"), "label_height": 3.5},
	"portal": {"scene": preload("res://assets/props/portal/portal.glb"), "label_height": 4.5},
}


## Se [param service] tem estação voxel (senão o NPC aparece como personagem/boneco).
static func handles(service: String) -> bool:
	return STATIONS.has(service)


## Põe a estação de `state.service` no lugar de [param state] (o NPC do servidor), no chão da zona.
func setup(state: PlayerState) -> void:
	var info: Dictionary = STATIONS[state.service]
	var scene: PackedScene = info["scene"]
	var label_height: float = info["label_height"]
	name = "Station_%s" % state.id
	position = Vector3(state.x, ZoneTerrain.height_at(state.x, state.z), state.z)
	# De frente (+Z do modelo) para a origem; no centro, para o sul (+Z, a câmera).
	rotation.y = 0.0 if Vector2(state.x, state.z).length() < 0.5 else atan2(-state.x, -state.z)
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
