class_name HordeScenery
extends Node3D
## Cenário da arena da Horda ([JOGO-42]): o **mesmo coliseu voxel** do Coliseu ([ArenaScenery], [CRIA-12]) — chão de areia,
## arquibancada e portões —, mas **sem a barreira do meio** (todos os jogadores são aliados e ficam juntos). Usa as
## funções públicas do [ArenaScenery] sem alterá-lo. O muro invisível do servidor e da predição prende todos dentro
## ([method Movement.constrain_arena] com lado 0).
## ATENÇÃO: o raio vem do `welcome.horde.radius` (mmo-server HORDE_RADIUS, 20 m); a areia do modelo tem ~20,3 m.


func _ready() -> void:
	ZoneTerrain.flat = true
	VoxelZoneScenery.add_map(self, ArenaScenery.MODEL)
	VoxelZoneScenery.add_props(self, ArenaScenery.PROPS, ArenaScenery.PROPS_DIR)
