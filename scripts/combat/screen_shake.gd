class_name ScreenShake
extends RefCounted
## Tremor de tela por "trauma" ([JOGO-30], skill game-feel): cada golpe SOMA trauma (0..1), que cai sozinho com o
## tempo; o tremor é trauma² (golpe leve quase não mexe, golpe pesado sacode) feito de senos em ritmos diferentes
## (suave, sem o "chiado" de um sorteio por quadro). Só calcula: quem aplica é a [IsometricCamera], POR CIMA do
## acompanhamento suave (o tremor nunca entra na posição seguida). Só visual: nada aqui toca simulação ou rede.

## Trauma perdido por segundo. Trauma 1 some em 1/DECAY s (~0,6 s).
const DECAY: float = 1.6
## Deslocamento máximo da câmera (m), para a direita (x) e para cima (y) da própria câmera, com trauma 1.
const MAX_OFFSET_M: Vector2 = Vector2(0.28, 0.2)
## Giro máximo da câmera no próprio eixo (rad), com trauma 1 (~1,1°).
const MAX_ROLL_RAD: float = 0.02
## Ritmo base das ondas (rad/s); cada eixo usa um múltiplo diferente para não repetir junto.
const _WAVE_SPEED: float = 30.0

## Trauma atual (0..1).
var trauma: float = 0.0
## Força escolhida pelo jogador (0 = sem tremor, 1 = normal; [LocalSettings.shake_strength]).
var strength: float = 1.0
## Deslocamento deste quadro (m): x = direita da câmera, y = cima da câmera. Zero em repouso.
var offset: Vector2 = Vector2.ZERO
## Giro deste quadro (rad). Zero em repouso.
var roll: float = 0.0

var _time: float = 0.0


## Soma [param amount] ao trauma (golpes seguidos acumulam até 1; não reiniciam).
func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## Avança [param delta] segundos: o trauma cai e [member offset]/[member roll] são recalculados. Em repouso, zero exato.
func step(delta: float) -> void:
	if trauma <= 0.0:
		offset = Vector2.ZERO
		roll = 0.0
		return
	trauma = maxf(trauma - DECAY * delta, 0.0)
	var shake: float = trauma * trauma * strength
	_time += delta * _WAVE_SPEED
	offset = Vector2(MAX_OFFSET_M.x * shake * sin(_time * 1.7), MAX_OFFSET_M.y * shake * sin(_time * 2.3))
	roll = MAX_ROLL_RAD * shake * sin(_time * 1.1)
	if trauma == 0.0:
		offset = Vector2.ZERO
		roll = 0.0


## true se não há tremor (trauma zero).
func is_resting() -> bool:
	return trauma <= 0.0
