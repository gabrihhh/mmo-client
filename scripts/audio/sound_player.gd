class_name SoundPlayer
extends Node
## Sons do jogo ([CLI-17]): `SoundPlayer.play("ui_click")` toca `res://assets/sounds/**/ui_click.ogg`. Se o arquivo não
## existe, não faz nada (sem erro): dá para ligar o som no código antes de o arquivo existir. Estilo: suave e relaxante
## (tipo ASMR), nada estourado: volume base baixo e variação mínima de tom para não cansar.
## Variações: `ui_click.ogg`, `ui_click_2.ogg`, `ui_click_3.ogg`... o jogo sorteia uma delas a cada vez.
## Barramentos: [method play] usa [constant AudioBuses.SFX]; [method play_notification] usa [constant AudioBuses.NOTIFICATION].
## Criado pelo [GameBoot] (não é autoload, [INFRA-08]).

## Pasta dos sons (pode ter subpastas por grupo: ui/, combate/, passos/...).
const DIR: String = "res://assets/sounds"
## Extensões aceitas.
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
## Quantos sons podem tocar ao mesmo tempo (o mais antigo é cortado).
const VOICES: int = 8
## Volume base (dB) de todo som: macio (era −14; o dono pediu −40% em 2026-12-13 = 60% do volume).
const BASE_DB: float = -18.44
## Variação aleatória do tom (±): 0,04 = ±4%.
const PITCH_JITTER: float = 0.04

## Distância máxima (m) em que se ouve um som do mundo ([method play_at]) e quanto ele perde por metro (dB).
const HEAR_RADIUS_M: float = 22.0
const FALLOFF_DB_PER_M: float = 0.6

static var instance: SoundPlayer = null

var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
## nome do som → caminhos das variações (montado uma vez, lendo a pasta).
var _catalog: Dictionary[String, PackedStringArray] = {}
var _scanned: bool = false


func _ready() -> void:
	instance = self
	for i: int in VOICES:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func _exit_tree() -> void:
	if instance == self:
		instance = null


## Toca o som [param sound_name] no barramento SFX; [param volume_db] soma ao volume base.
static func play(sound_name: String, volume_db: float = 0.0) -> void:
	if instance != null:
		instance._play(sound_name, AudioBuses.SFX, volume_db)


## Som de algo que acontece no mundo a [param distance_m] metros de quem ouve: o volume cai com a distância
## ([constant FALLOFF_DB_PER_M]) e, além de [constant HEAR_RADIUS_M], não toca (a luta dos outros fica bem baixinha).
static func play_at(sound_name: String, distance_m: float, volume_db: float = 0.0) -> void:
	if distance_m <= HEAR_RADIUS_M:
		play(sound_name, volume_db - distance_m * FALLOFF_DB_PER_M)


## Toca o som [param sound_name] no barramento Notification (mensagem, convite, ticket...).
static func play_notification(sound_name: String, volume_db: float = 0.0) -> void:
	if instance != null:
		instance._play(sound_name, AudioBuses.NOTIFICATION, volume_db)


## true se existe arquivo para [param sound_name].
static func has_sound(sound_name: String) -> bool:
	return instance != null and instance._variants(sound_name).size() > 0


func _play(sound_name: String, bus: String, volume_db: float) -> void:
	var variants: PackedStringArray = _variants(sound_name)
	if variants.is_empty():
		return
	var stream: AudioStream = load(variants[randi() % variants.size()]) as AudioStream
	if stream == null:
		return
	var voice: AudioStreamPlayer = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = stream
	voice.bus = bus
	voice.volume_db = BASE_DB + volume_db
	voice.pitch_scale = 1.0 + randf_range(-PITCH_JITTER, PITCH_JITTER)
	voice.play()


func _variants(sound_name: String) -> PackedStringArray:
	if not _scanned:
		_scanned = true
		_scan(DIR)
	return _catalog.get(sound_name, PackedStringArray())


## Lê a pasta (com subpastas) e agrupa as variações: `nome_2.ogg` entra em `nome`. No jogo exportado os arquivos
## aparecem como `.import`/`.remap`: tira o sufixo.
func _scan(dir_path: String) -> void:
	for sub: String in DirAccess.get_directories_at(dir_path):
		_scan("%s/%s" % [dir_path, sub])
	for file: String in DirAccess.get_files_at(dir_path):
		var clean: String = file.trim_suffix(".import").trim_suffix(".remap")
		if not EXTENSIONS.has(clean.get_extension()):
			continue
		var base: String = clean.get_basename()
		var split: int = base.rfind("_")
		if split > 0 and base.substr(split + 1).is_valid_int():
			base = base.substr(0, split)
		var list: PackedStringArray = _catalog.get(base, PackedStringArray())
		list.append("%s/%s" % [dir_path, clean])
		_catalog[base] = list
