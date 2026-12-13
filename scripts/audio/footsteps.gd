class_name Footsteps
extends RefCounted
## Passos de um personagem ([CLI-17]): um passo a cada [constant STRIDE_M] m andados. O som depende do CHÃO onde o pé
## pisa, não do mapa: **grama** (`step_grass`) ou **pedra** (`step_stone`), igual em todos os mapas ([method surface_at]).
## Um por personagem (jogador local e outros jogadores; monstros não fazem passo), atualizado pelo _process dele.
## Bem baixinho: é um som de fundo, tipo ASMR.

## Distância (m) andada entre dois passos.
const STRIDE_M: float = 1.5
## Abaixo desta velocidade (m/s) não há passo (parado, ou só o deslize de uma correção).
const MIN_SPEED: float = 0.6
## Volume (dB) do passo do próprio jogador e dos outros (soma ao volume base do [SoundPlayer]).
const LOCAL_DB: float = -4.0
const REMOTE_DB: float = -6.0
## Chão pedra: pixel do mapa da zona com saturação abaixo disto (cinza). Qualquer outra cor (verde, terra) é grama.
const STONE_MAX_SATURATION: float = 0.16
const GRASS: String = "grass"
const STONE: String = "stone"
## Som de cada chão ([CLI-17]). Pedra: `step_rock` (skill `game-sfx`, 2026-12-13); os `step_stone*` antigos ficam na pasta para voltar atrás.
const SOUND_OF: Dictionary[String, String] = {GRASS: "step_grass", STONE: "step_rock"}

## Onde está quem ouve (o jogador local), atualizado por ele a cada quadro: os passos dos outros perdem volume
## com a distância ([method SoundPlayer.play_at]).
static var listener: Vector3 = Vector3.ZERO

## Imagem do mapa da zona ([method ZoneMap.build_image]) e de qual zona ela é (refeita ao trocar de zona).
static var _image: Image = null
static var _image_zone: String = ""

var _travelled: float = STRIDE_M * 0.5


## Chão em ([param x], [param z]): [constant STONE] se o pixel do mapa da zona é cinza, senão [constant GRASS]. No Coliseu
## (sem mapa próprio) e fora do mapa, grama.
static func surface_at(x: float, z: float) -> String:
	if Network.instance != null and Network.instance.zone_kind == Network.ZONE_KIND_ARENA:
		return GRASS
	var zone_id: String = ZoneCatalog.current_id()
	if _image == null or _image_zone != zone_id:
		_image = ZoneMap.build_image()
		_image_zone = zone_id
	var half: float = ZoneMap.show_half()
	var step: float = ZoneMap.meters_per_pixel()
	if step <= 0.0:
		return GRASS
	var i: int = int(floorf((x + half) / step))
	var j: int = int(floorf((z + half) / step))
	if i < 0 or j < 0 or i >= _image.get_width() or j >= _image.get_height():
		return GRASS
	return STONE if _image.get_pixel(i, j).s < STONE_MAX_SATURATION else GRASS


## Chamado a cada quadro: [param speed] = velocidade (m/s), [param position] = onde pisa. [param is_local] = é o
## jogador local (volume cheio; os outros caem com a distância).
func update(delta: float, speed: float, position: Vector3, is_local: bool) -> void:
	if speed < MIN_SPEED:
		_travelled = STRIDE_M * 0.5
		return
	_travelled += speed * delta
	if _travelled < STRIDE_M:
		return
	_travelled -= STRIDE_M
	var sound_name: String = SOUND_OF[surface_at(position.x, position.z)]
	if is_local:
		SoundPlayer.play(sound_name, LOCAL_DB)
	else:
		SoundPlayer.play_at(sound_name, position.distance_to(listener), REMOTE_DB)
