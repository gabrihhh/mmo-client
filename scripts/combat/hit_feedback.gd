class_name HitFeedback
extends RefCounted
## Reação VISUAL de um personagem ao apanhar ([JOGO-30]): clarão no corpo e recuo curto para longe de quem bateu.
## Um por personagem (jogador local, outros jogadores, monstros, bonecos), atualizado pelo [method update] no
## _process dele. Mexe só no nó visual "Body" (filho da raiz): a posição de verdade continua vindo do servidor
## ([INFRA-09]); o recuo é um deslocamento do desenho que volta sozinho a zero.
##
## Clarão: uma passada extra por cima de cada malha do corpo ([member GeometryInstance3D.material_overlay]) durante
## [constant FLASH_SECONDS]. Funciona com qualquer material (anime, boneco de palha, itens); a passada que já existia
## (brilho de item, [ItemGlow]) é guardada e devolvida no fim. Fora do clarão não custa nada.

## Duração do clarão (s).
const FLASH_SECONDS: float = 0.12
## Força inicial do clarão (0..1, mistura com branco).
const FLASH_STRENGTH: float = 0.75
## Com "Reduzir clarões" ([LocalSettings.reduce_flash]): tinta vermelha fraca em vez do branco forte.
const FLASH_REDUCED_STRENGTH: float = 0.3
const FLASH_REDUCED_COLOR: Color = Color(1.0, 0.35, 0.3)
## Recuo (m) de um golpe normal e de um crítico.
const KNOCKBACK_M: float = 0.15
const KNOCKBACK_CRIT_M: float = 0.25
## Tempo (s) para chegar ao recuo máximo e para voltar dele.
const KNOCKBACK_OUT_SECONDS: float = 0.05
const KNOCKBACK_BACK_SECONDS: float = 0.18

const _FLASH_SHADER: Shader = preload("res://assets/shaders/hit_flash.gdshader")

## Força atual do clarão (0..1). Zero em repouso.
var flash_amount: float = 0.0
## Deslocamento visual atual (m, no mundo). Zero em repouso.
var offset: Vector3 = Vector3.ZERO

var _flash_left: float = 0.0
var _material: ShaderMaterial = null
## Malhas que receberam o clarão → passada que tinham antes (restaurada no fim).
var _overlaid: Dictionary[GeometryInstance3D, Material] = {}
var _knock_direction: Vector3 = Vector3.ZERO
var _knock_distance: float = 0.0
## Tempo desde o golpe (s); < 0 = sem recuo em andamento.
var _knock_time: float = -1.0


## Golpe recebido: clarão em [param body] e recuo na direção [param away] (do atacante para o alvo, no chão;
## zero = sem recuo). [param crit]: recuo maior.
func hit(body: Node3D, away: Vector3, crit: bool) -> void:
	_start_flash(body)
	var flat: Vector3 = Vector3(away.x, 0.0, away.z)
	if flat.length_squared() > 0.0001:
		_knock_direction = flat.normalized()
		_knock_distance = KNOCKBACK_CRIT_M if crit else KNOCKBACK_M
		_knock_time = 0.0


## Avança [param delta] s e aplica em [param body] (clarão e posição local). Chamar todo quadro.
func update(body: Node3D, delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		var t: float = _flash_left / FLASH_SECONDS
		flash_amount = t * t
		if _material != null:
			_material.set_shader_parameter("amount", flash_amount * _flash_peak())
		if _flash_left <= 0.0:
			_end_flash()
	if _knock_time >= 0.0:
		_knock_time += delta
		offset = _knock_direction * _knock_distance * knock_curve(_knock_time)
		if _knock_time >= KNOCKBACK_OUT_SECONDS + KNOCKBACK_BACK_SECONDS:
			_knock_time = -1.0
			offset = Vector3.ZERO
		if body != null and body.get_parent() is Node3D:
			# Body é filho da raiz do personagem: converte o deslocamento do mundo para o espaço da raiz.
			var root: Node3D = body.get_parent() as Node3D
			body.position = root.global_transform.basis.inverse() * offset


## true se não há clarão nem recuo em andamento.
func is_resting() -> bool:
	return _flash_left <= 0.0 and _knock_time < 0.0


## Fração do recuo (0..1) em [param seconds] desde o golpe: sai rápido (ease-out) e volta suave (ease-in-out).
## 0 no início e exatamente 0 no fim.
static func knock_curve(seconds: float) -> float:
	if seconds <= 0.0:
		return 0.0
	if seconds < KNOCKBACK_OUT_SECONDS:
		var out: float = seconds / KNOCKBACK_OUT_SECONDS
		return 1.0 - (1.0 - out) * (1.0 - out)
	var back: float = clampf((seconds - KNOCKBACK_OUT_SECONDS) / KNOCKBACK_BACK_SECONDS, 0.0, 1.0)
	return 1.0 - back * back * (3.0 - 2.0 * back)


func _flash_peak() -> float:
	return FLASH_REDUCED_STRENGTH if LocalSettings.reduce_flash() else FLASH_STRENGTH


func _start_flash(body: Node3D) -> void:
	if body == null:
		return
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = _FLASH_SHADER
	_material.set_shader_parameter("flash_color", FLASH_REDUCED_COLOR if LocalSettings.reduce_flash() else Color.WHITE)
	_material.set_shader_parameter("amount", _flash_peak())
	_flash_left = FLASH_SECONDS
	flash_amount = 1.0
	# Roupa/arma podem ter mudado desde o último golpe: junta as malhas de novo.
	_collect(body)


func _collect(node: Node) -> void:
	if node is GeometryInstance3D and not (node is Label3D) and (node as Node3D).is_visible_in_tree():
		var geometry: GeometryInstance3D = node as GeometryInstance3D
		if not _overlaid.has(geometry):
			_overlaid[geometry] = geometry.material_overlay
			geometry.material_overlay = _material
	for child: Node in node.get_children():
		_collect(child)


func _end_flash() -> void:
	flash_amount = 0.0
	for geometry: GeometryInstance3D in _overlaid.keys():
		# Só devolve se ninguém trocou a passada no meio (ex.: item novo com brilho).
		if is_instance_valid(geometry) and geometry.material_overlay == _material:
			geometry.material_overlay = _overlaid[geometry]
	_overlaid.clear()
