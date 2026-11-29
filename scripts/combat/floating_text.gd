class_name FloatingText
extends Label3D
## Número que pula, sobe em arco e some (dano, cura, avisos). Ver mmo-docs [JOGO-05] e [JOGO-30]. Crie com
## [method spawn].
##
## Nasce maior e "assenta" com um pequeno passo além do tamanho final (ease "back"), sobe desacelerando para um lado
## sorteado e some no fim. Os textos são REAPROVEITADOS: ao terminar, o nó fica escondido numa reserva por cena e o
## próximo [method spawn] usa ele em vez de criar outro (luta cheia não cria/apaga nós a cada golpe; [CLI-13]).

## Duração na tela (s) de um texto normal e de um grande (crítico, nível).
const LIFETIME: float = 0.9
const LIFETIME_BIG: float = 1.15
## Quanto sobe no total (m).
const RISE: float = 1.2
## Quanto anda para o lado no total (m), para números seguidos não se sobreporem.
const DRIFT: float = 0.45
## Tamanho ao nascer (vezes o final) de um texto normal e de um grande.
const POP_SCALE: float = 1.5
const POP_SCALE_BIG: float = 2.1
## Tamanho final de um texto grande (vezes o normal).
const BIG_SCALE: float = 1.45
## Tempo (s) do pulo inicial até o tamanho final.
const POP_SECONDS: float = 0.16
## Fração final da vida em que o texto some (antes disso fica opaco).
const FADE_FROM: float = 0.55
## Máximo de textos guardados na reserva (o resto é apagado).
const POOL_MAX: int = 48

## Reserva de textos escondidos, prontos para reuso (de qualquer cena; o pai é conferido no reuso).
static var _pool: Array[FloatingText] = []

var _age: float = 0.0
var _lifetime: float = LIFETIME
var _start: Vector3 = Vector3.ZERO
var _drift: Vector3 = Vector3.ZERO
var _pop: float = POP_SCALE
var _rest_scale: float = 1.0
var _color: Color = Color.WHITE


## Mostra [param text_value] em [param world_position] (acima do alvo) dentro de [param parent]. [param big]:
## maior e mais demorado (crítico, subir de nível).
static func spawn(parent: Node, world_position: Vector3, text_value: String, color: Color, big: bool = false) -> void:
	var label: FloatingText = _take(parent)
	label.text = text_value
	label._color = color
	label.modulate = color
	label._age = 0.0
	label._lifetime = LIFETIME_BIG if big else LIFETIME
	label._pop = POP_SCALE_BIG if big else POP_SCALE
	label._rest_scale = BIG_SCALE if big else 1.0
	label.render_priority = 6 if big else 5
	var side: float = -1.0 if randf() < 0.5 else 1.0
	label._drift = Vector3(side * randf_range(0.5, 1.0) * DRIFT, 0.0, 0.0)
	label._start = world_position + Vector3(randf_range(-0.15, 0.15), 0.0, 0.0)
	label.global_position = label._start
	label.scale = Vector3.ONE * label._rest_scale * label._pop
	label.visible = true
	label.process_mode = Node.PROCESS_MODE_INHERIT


## Tamanho (vezes o final) em [param seconds] desde o nascimento, partindo de [param pop]: vai até 1 com um passo
## além (ease-out "back") e termina exatamente em 1.
static func pop_scale(seconds: float, pop: float) -> float:
	var t: float = clampf(seconds / POP_SECONDS, 0.0, 1.0)
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	var eased: float = 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)
	return lerpf(pop, 1.0, eased)


static func _take(parent: Node) -> FloatingText:
	while not _pool.is_empty():
		# Variant primeiro: o texto pode ter sido apagado junto com a cena (não dá para pôr em variável tipada).
		var item: Variant = _pool.pop_back()
		if not is_instance_valid(item):
			continue
		var reused: FloatingText = item as FloatingText
		if reused.get_parent() == parent:
			return reused
		reused.queue_free()
	var label: FloatingText = FloatingText.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.pixel_size = 0.0065
	label.font_size = 64
	label.outline_size = 16
	parent.add_child(label)
	return label


func _process(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / _lifetime, 0.0, 1.0)
	# Sobe e anda para o lado desacelerando (ease-out).
	var eased: float = 1.0 - (1.0 - t) * (1.0 - t)
	global_position = _start + Vector3.UP * RISE * eased + _drift * eased
	scale = Vector3.ONE * _rest_scale * pop_scale(_age, _pop)
	var fade: float = clampf((t - FADE_FROM) / (1.0 - FADE_FROM), 0.0, 1.0)
	modulate = Color(_color.r, _color.g, _color.b, _color.a * (1.0 - fade * fade))
	if _age >= _lifetime:
		_retire()


## Fim da vida: esconde e guarda na reserva (ou apaga, se a reserva estiver cheia).
func _retire() -> void:
	if _pool.size() >= POOL_MAX:
		queue_free()
		return
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	_pool.append(self)
