class_name DevScreenshot
extends Node
## Desenvolvimento: tira um print da tela do jogo e fecha (conferir a interface sem olhar a tela, [CLI-12]).
##
## `godot --path . -- --dev-user=Teste --dev-window=1600x900 --screenshot=C:/pasta/print.png --screenshot-delay=12`
## - `--dev-window=LxA`: abre numa janela desse tamanho (PC; testar telas deitadas, [CLI-15]).
## - `--screenshot=<arquivo.png>`: depois de `--screenshot-delay` segundos (padrão 10) salva o print e fecha o jogo.
## Criado pelo [GameBoot] na raiz da árvore (sobrevive às trocas de cena) só quando um desses argumentos existe.

const WINDOW_ARG: String = "--dev-window="
const SHOT_ARG: String = "--screenshot="
const DELAY_ARG: String = "--screenshot-delay="
## Espera padrão (s) antes do print.
const DEFAULT_DELAY_S: float = 10.0

var _path: String = ""
var _left: float = DEFAULT_DELAY_S


## Lê os argumentos; com algum deles, cria o nó na raiz de [param tree].
static func attach_if_requested(tree: SceneTree) -> void:
	var node: DevScreenshot = DevScreenshot.new()
	var wanted: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(WINDOW_ARG):
			var parts: PackedStringArray = arg.trim_prefix(WINDOW_ARG).split("x")
			if parts.size() == 2:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_size(Vector2i(parts[0].to_int(), parts[1].to_int()))
		elif arg.begins_with(SHOT_ARG):
			node._path = arg.trim_prefix(SHOT_ARG)
			wanted = true
		elif arg.begins_with(DELAY_ARG):
			node._left = maxf(0.5, arg.trim_prefix(DELAY_ARG).to_float())
	if wanted:
		node.name = "DevScreenshot"
		tree.root.add_child.call_deferred(node)
	else:
		node.free()


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	set_process(false)
	var error: Error = get_viewport().get_texture().get_image().save_png(_path)
	print("DevScreenshot: %s (%s)" % [_path, error_string(error)])
	get_tree().quit()
