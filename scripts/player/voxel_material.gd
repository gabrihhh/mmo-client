class_name VoxelMaterial
extends RefCounted
## Material único dos modelos voxel ([CRIA-08]): a cor de cada face vem da **cor por vértice** que o mmo-create grava
## (sem textura) e o acabamento é fosco (rugosidade 0,85, como no mmo-create). O importador do Godot não liga a cor
## por vértice sozinho no material do .glb; por isso o corpo e as peças vestidas recebem este material por cima
## ([member GeometryInstance3D.material_override]). Um material só para todos ajuda o renderer mobile a agrupar.

## Rugosidade do acabamento fosco (0 = espelho, 1 = giz), igual ao material do mmo-create.
const ROUGHNESS: float = 0.85

static var _shared: StandardMaterial3D = null


## O material compartilhado (criado na primeira vez).
static func shared() -> StandardMaterial3D:
	if _shared == null:
		_shared = StandardMaterial3D.new()
		_shared.vertex_color_use_as_albedo = true
		_shared.vertex_color_is_srgb = false  # o .glb guarda a cor em linear (padrão do glTF)
		_shared.roughness = ROUGHNESS
		_shared.metallic = 0.0
	return _shared


## Põe o material voxel em todas as malhas de [param root] (e filhas).
static func apply(root: Node) -> void:
	if root is MeshInstance3D:
		(root as MeshInstance3D).material_override = shared()
	for child: Node in root.get_children():
		apply(child)
