class_name GameBoot
extends Node
## Ponto de entrada do JOGO (a primeira cena que vem dentro do pacote .pck). Ver mmo-docs [INFRA-08].
##
## O atualizador (no APK) só conhece o caminho [constant SCENE]: carrega o pacote e abre esta cena.
## Daqui em diante tudo é código do pacote, que pode ser atualizado: cria o [Network] (que antes era
## autoload) na raiz da árvore, para sobreviver às trocas de cena, e abre a tela de login.

## Caminho desta cena. ATENÇÃO: o atualizador (scripts/boot/updater.gd) usa este caminho fixo.
const SCENE: String = "res://scenes/boot/game_boot.tscn"
## Primeira tela do jogo.
const LOGIN_SCENE: String = "res://scenes/ui/login.tscn"
## Script do [LiveUpdater] (atualização com o jogo aberto, [INFRA-08]).
const LIVE_UPDATER_SCRIPT: String = "res://scripts/boot/live_updater.gd"


func _ready() -> void:
	# Depois de uma atualização com o jogo aberto, o LiveUpdater relê todo o código do pacote novo, menos ele mesmo
	# (não dá para recompilar o script que está rodando): faz isso agora, para a próxima atualização usar o novo.
	if ResourceLoader.has_cached(LIVE_UPDATER_SCRIPT):
		ResourceLoader.load(LIVE_UPDATER_SCRIPT, "", ResourceLoader.CACHE_MODE_IGNORE)
	if Network.instance == null:
		var network: Network = Network.new()
		network.name = "Network"
		get_tree().root.add_child.call_deferred(network)
	# Interface no tamanho certo para a tela física (tablet: menor; [UiScale], [CLI-08]).
	UiScale.apply(get_tree().root)
	# PC: tela cheia ou a janela escolhida na Configuração; teclas escolhidas ([CLI-15]).
	WindowSettings.apply_saved()
	InputActions.register_defaults()
	# PC: cursor pixel art que muda enquanto o botão está apertado ([CursorSkin]).
	CursorSkin.attach_if_desktop(get_tree())
	# Áudio ([CLI-17]): barramentos e volumes salvos; música por mapa e sons (silenciosos se não há arquivo).
	LocalSettings.apply_volume()
	if MusicPlayer.instance == null:
		var music: MusicPlayer = MusicPlayer.new()
		music.name = "MusicPlayer"
		get_tree().root.add_child.call_deferred(music)
	if SoundPlayer.instance == null:
		var sounds: SoundPlayer = SoundPlayer.new()
		sounds.name = "SoundPlayer"
		get_tree().root.add_child.call_deferred(sounds)
	# Idiomas ([CLI-16]): textos por chave e idioma salvo ou o do aparelho, antes da primeira tela.
	I18n.setup()
	# Dev: `--dev-window=LxA` e `--screenshot=` ([DevScreenshot]).
	DevScreenshot.attach_if_requested(get_tree())
	get_tree().change_scene_to_file.call_deferred(LOGIN_SCENE)
