class_name ArenaScenery
extends Node3D
## Cenário da arena do Coliseu ([JOGO-28]): o **coliseu voxel** do mmo-create ([CRIA-12], job `coliseu-voxel`):
## - chão de areia plano (altura 0) de ~20 m de raio, medalhão de pedra no meio e as marcas dos times no chão (azul =
##   time 0 em x = −12, vermelho = time 1 em x = +12, onde nascem); o muro invisível do servidor e da predição prende os
##   jogadores dentro ([method Movement.constrain_arena]);
## - arquibancada com plateia em volta, portões dos times (azul a oeste, vermelho a leste), camarote ao norte e mureta
##   baixa no sul (lado da câmera), em MultiMesh como os cenários das zonas ([method VoxelZoneScenery.add_props]);
## - **barreira do meio** (plano translúcido em x = 0), visível só na preparação e nas pausas, quando prende cada time
##   no seu lado ([method ColosseumData.MatchState.barrier_active]).
## Chão plano: liga [member ZoneTerrain.flat] (os personagens e efeitos ficam na altura 0).
## > mudança (2026-12-09): era um placeholder por código (discos de pedra e muro de blocos, [LowPolyShapes]).
## ATENÇÃO: a areia (20,3 m) e as marcas dos times seguem o `ARENA_RADIUS` (20 m) e os lados de
## mmo-server/src/arena/match.ts (time 0 em x < 0); mudou lá → mudar o job `coliseu-voxel` do mmo-create e copiar de novo.

## Chão voxel da arena (só o chão; um objeto por bloco de 40 m).
const MODEL: String = "res://assets/zones/arena/arena.glb"
## Lista dos cenários e das cópias (MultiMesh) e a pasta da malha de cada um.
const PROPS: String = "res://assets/zones/arena/arena_props.json"
const PROPS_DIR: String = "res://assets/zones/arena/props/"
## Raio usado se o welcome não trouxe (m).
const DEFAULT_RADIUS: float = 20.0
## Barreira: altura (m).
const BARRIER_HEIGHT: float = 3.0

var _barrier: MeshInstance3D = null


func _ready() -> void:
	ZoneTerrain.flat = true
	var radius: float = DEFAULT_RADIUS
	if Network.instance != null and Network.instance.arena_radius > 0.0:
		radius = Network.instance.arena_radius
	VoxelZoneScenery.add_map(self, MODEL)
	VoxelZoneScenery.add_props(self, PROPS, PROPS_DIR)
	_add_barrier(radius)
	if Network.instance != null:
		Network.instance.colosseum_state_changed.connect(_on_state)
		_on_state(Network.instance.colosseum_state)


## Barreira do meio: plano translúcido em x = 0 (some no round).
func _add_barrier(radius: float) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.12, BARRIER_HEIGHT, radius * 2.0)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.55, 0.85, 1.0, 0.35)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = material
	_barrier = MeshInstance3D.new()
	_barrier.name = "Barrier"
	_barrier.mesh = mesh
	_barrier.position = Vector3(0.0, BARRIER_HEIGHT * 0.5, 0.0)
	_barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_barrier)


## Placar novo: a barreira aparece fora do round.
func _on_state(state: ColosseumData.MatchState) -> void:
	if _barrier != null:
		_barrier.visible = state == null or state.barrier_active()
