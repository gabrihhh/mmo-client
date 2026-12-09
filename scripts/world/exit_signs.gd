class_name ExitSigns
extends Node3D
## Placas dos arcos e portões da zona ([MUN-07]): em cima de cada saída do welcome ([member Network.exits]), o nome do
## mapa do outro lado e a faixa de nível; arco fechado diz "Em breve" (em cinza). O arco em si é cenário do mapa voxel
## (mmo-create, [CRIA-13]); quem decide a passagem é o servidor (andar até o arco).

## Altura da placa (m): logo acima da verga do arco (6 m).
const SIGN_HEIGHT: float = 6.8
## Quanto a placa vem para dentro da zona (m), para não sumir atrás da montanha da borda.
const SIGN_INSET: float = 1.5


## Cria uma placa para cada saída de [param exits].
func setup(exits: Array[ZoneExit]) -> void:
	for exit: ZoneExit in exits:
		var out: Vector3 = Vector3(sin(deg_to_rad(exit.facing)), 0.0, cos(deg_to_rad(exit.facing)))
		var label: Label3D = Label3D.new()
		label.text = exit.label()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.008
		label.font_size = 44
		label.outline_size = 12
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.modulate = Color(0.7, 0.7, 0.7) if exit.closed else Color(1.0, 0.85, 0.45)
		var ground: float = ZoneTerrain.height_at(exit.x, exit.z)
		label.position = Vector3(exit.x, ground + SIGN_HEIGHT, exit.z) - out * SIGN_INSET
		add_child(label)
