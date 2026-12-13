class_name TeleportFx
extends Node3D
## Nuvem de faíscas do Teleporte ([JOGO-08], sapatilhas do Mago): aparece onde o personagem **some** e onde ele
## **reaparece**. Crie com [method burst]; se apaga sozinha. Só visual (o servidor move tudo num passo de movimento).

## Duração (s) da nuvem na tela.
const LIFETIME: float = 0.7
## Faíscas por nuvem (menos com "Reduzir clarões", [LocalSettings.reduce_flash]).
const SPARKS: int = 28
const SPARKS_REDUCED: int = 10
## Quanto tempo (s) o personagem fica escondido entre sumir e aparecer (cobre o deslize da interpolação dos outros).
const HIDDEN_SECONDS: float = 0.3


## Solta a nuvem de cor [param color] em [param at] (mundo) dentro de [param parent].
static func burst(parent: Node, at: Vector3, color: Color) -> void:
	var fx: TeleportFx = TeleportFx.new()
	var particles: CPUParticles3D = CPUParticles3D.new()
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.16
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cube.material = material
	particles.mesh = cube
	particles.amount = SPARKS_REDUCED if LocalSettings.reduce_flash() else SPARKS
	particles.lifetime = LIFETIME
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.initial_velocity_min = 1.5
	particles.initial_velocity_max = 4.5
	particles.gravity = Vector3(0.0, -4.0, 0.0)
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.4
	particles.emitting = true
	fx.add_child(particles)
	parent.add_child(fx)
	fx.global_position = at + Vector3(0.0, 0.2, 0.0)
	fx.get_tree().create_timer(LIFETIME + 0.2).timeout.connect(fx.queue_free)
