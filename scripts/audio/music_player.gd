class_name MusicPlayer
extends Node
## Música de fundo por mapa ([CLI-17]). Ao entrar numa zona procura `res://assets/musics/<id>.ogg` (ou `.mp3`) e toca
## em loop, com fade suave na troca; se o arquivo não existe, fica em silêncio (sem erro). O id é o da zona
## ([ZoneCatalog], ex.: `lobby`, `campina`); no Coliseu, `coliseu`. Se o mapa seguinte tem a mesma música, ela continua.
## Toca no barramento [constant AudioBuses.MUSIC]. Criado pelo [GameBoot] (não é autoload, [INFRA-08]).

## Pasta das músicas, uma por mapa.
const DIR: String = "res://assets/musics/"
## Extensões aceitas, em ordem de preferência.
const EXTENSIONS: Array[String] = ["ogg", "mp3"]
## Id da música do Coliseu (a arena não tem id de mapa em [ZoneCatalog]).
const ARENA_TRACK: String = "coliseu"
## Duração (s) do fade de entrada e de saída.
const FADE_SECONDS: float = 2.5
## Volume (dB) das faixas: bem baixo, a música é pano de fundo (era −6; o dono pediu −80% em 2026-12-13 = 20% do volume).
const TRACK_DB: float = -20.0
const _SILENT_DB: float = -60.0

static var instance: MusicPlayer = null

var _player: AudioStreamPlayer = null
var _track_id: String = ""
var _tween: Tween = null
var _connected: bool = false


func _ready() -> void:
	instance = self
	_player = AudioStreamPlayer.new()
	_player.bus = AudioBuses.MUSIC
	add_child(_player)


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _process(_delta: float) -> void:
	# O Network nasce junto (deferido): liga os sinais assim que ele existir.
	if _connected or Network.instance == null:
		return
	_connected = true
	Network.instance.joined_zone.connect(func(_player_id: String) -> void: play_track(current_track_id()))
	Network.instance.left_zone.connect(func(_code: int, _reason: String) -> void: play_track(""))


## Id da música da zona onde o jogador está agora.
static func current_track_id() -> String:
	if Network.instance == null:
		return ""
	if Network.instance.zone_kind == Network.ZONE_KIND_ARENA:
		return ARENA_TRACK
	return Network.instance.zone_id


## Caminho do arquivo da música [param track_id], ou "" se não existe na pasta.
static func find_path(track_id: String) -> String:
	if track_id.is_empty():
		return ""
	for extension: String in EXTENSIONS:
		var path: String = "%s%s.%s" % [DIR, track_id, extension]
		if ResourceLoader.exists(path):
			return path
	return ""


## Troca para a música [param track_id] (com fade); "" ou sem arquivo = silêncio. Mesma música = não mexe.
func play_track(track_id: String) -> void:
	if track_id == _track_id:
		return
	_track_id = track_id
	var path: String = find_path(track_id)
	var stream: AudioStream = null
	if not path.is_empty():
		stream = load(path) as AudioStream
	_stop_tween()
	_tween = create_tween()
	if _player.playing:
		_tween.tween_property(_player, "volume_db", _SILENT_DB, FADE_SECONDS)
	if stream == null:
		_tween.tween_callback(_player.stop)
		return
	_tween.tween_callback(_start.bind(stream))
	_tween.tween_property(_player, "volume_db", TRACK_DB, FADE_SECONDS)


func _start(stream: AudioStream) -> void:
	_enable_loop(stream)
	_player.stream = stream
	_player.volume_db = _SILENT_DB
	_player.play()


## Liga o loop na faixa (ogg e mp3 trazem a propriedade `loop`).
static func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


func _stop_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
