class_name UiFx
extends RefCounted
## Efeitos curtos e baratos da interface ([CLI-07]): abrir painel (aparece crescendo um pouco), fundo que escurece
## suave, "pulso" do botão no toque e a trava contra toque duplo. Tudo por [Tween] (nada roda quando parado) e só em
## `modulate`/`scale` — não muda o layout, então não refaz os contêineres a cada quadro.
##
## Os efeitos são visuais: o painel já está aberto e tocável desde o primeiro quadro (a animação não atrasa o jogo).

## Duração (s) da entrada de um painel e do fundo escurecido.
const OPEN_SECONDS: float = 0.14
## Escala de onde o painel parte ao abrir (1 = tamanho final).
const OPEN_FROM_SCALE: float = 0.94
## Escala do botão no meio do pulso do toque e a duração (s) de ida + volta.
const PRESS_SCALE: float = 0.95
const PRESS_SECONDS: float = 0.12
## Tempo padrão (s) em que um botão protegido por [method guard] ignora toques depois de um toque.
const GUARD_SECONDS: float = 0.6

## Chave do metadado onde fica o tween em andamento de cada controle (um por vez: o novo mata o antigo).
const _TWEEN_META: StringName = &"_ui_fx_tween"
const _GUARD_META: StringName = &"_ui_fx_guard"
## Metadado com a escala "parada" do painel (PC encolhe a janela alta para caber na tela, [method Hud._fit_desktop_panel]).
## [method pop_in] termina nela em vez de 1.
const REST_SCALE_META: StringName = &"_ui_fx_rest_scale"


## Painel apareceu: sobe de [constant OPEN_FROM_SCALE] e de transparente até o normal (ou até a escala guardada em
## [constant REST_SCALE_META]), a partir do centro.
static func pop_in(control: Control) -> void:
	# Centro pela proporção (não em px): continua no meio se o painel mudar de tamanho depois de aberto.
	control.pivot_offset = Vector2.ZERO
	control.pivot_offset_ratio = Vector2(0.5, 0.5)
	var rest: Vector2 = control.get_meta(REST_SCALE_META, Vector2.ONE)
	var tween: Tween = _new_tween(control)
	if tween == null:
		control.scale = rest
		control.modulate.a = 1.0
		return
	control.scale = rest * OPEN_FROM_SCALE
	control.modulate.a = 0.0
	tween.set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", rest, OPEN_SECONDS)
	tween.tween_property(control, "modulate:a", 1.0, OPEN_SECONDS * 0.8).set_trans(Tween.TRANS_LINEAR)


## Pula para o fim da entrada do painel: para a animação e põe a escala guardada em [constant REST_SCALE_META] e a
## opacidade cheia (a escala certa mudou no meio da animação, [method Hud._fit_desktop_panel]).
static func settle(control: Control) -> void:
	if control.has_meta(_TWEEN_META):
		var old: Variant = control.get_meta(_TWEEN_META)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	control.scale = control.get_meta(REST_SCALE_META, Vector2.ONE)
	control.modulate.a = 1.0


## Só o fade de entrada (fundo escurecido, avisos).
static func fade_in(control: Control, seconds: float = OPEN_SECONDS) -> void:
	var tween: Tween = _new_tween(control)
	if tween == null:
		control.modulate.a = 1.0
		return
	control.modulate.a = 0.0
	tween.tween_property(control, "modulate:a", 1.0, seconds)


## Dá ao [param button] o pulso de toque (encolhe um pouco e volta sozinho). Volta sozinho de propósito: numa lista
## que rola, o "soltar" pode nunca chegar ao botão e ele ficaria preso pequeno.
static func add_press_feedback(button: BaseButton) -> void:
	# Toque macio ([SoundPlayer], [CLI-17]); só quando o clique vale (soltar em cima do botão), não ao rolar a lista.
	button.pressed.connect(func() -> void: SoundPlayer.play("ui_click"))
	button.button_down.connect(func() -> void:
		var tween: Tween = _new_tween(button)
		if tween == null:
			return
		button.pivot_offset = button.size / 2.0
		tween.tween_property(button, "scale", Vector2.ONE * PRESS_SCALE, PRESS_SECONDS * 0.4)
		tween.tween_property(button, "scale", Vector2.ONE, PRESS_SECONDS * 0.6))


## Trava contra toque duplo: depois de um toque, o [param button] ignora toques por [param seconds] (sem mudar
## `disabled`, que é do painel — ex.: "Solicitação enviada" fica desligado de vez). Usar em botão que manda pedido ao
## servidor (aceitar convite, comprar, criar): dois toques rápidos não viram dois pedidos — nem aceitam, sem querer, o
## próximo convite da fila.
static func guard(button: BaseButton, seconds: float = GUARD_SECONDS) -> void:
	button.pressed.connect(func() -> void:
		var tree: SceneTree = button.get_tree()
		if tree == null or button.has_meta(_GUARD_META):
			return
		button.set_meta(_GUARD_META, int(button.mouse_filter))
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_release_later(tree, button, seconds))


## O [param button] acabou de aparecer no lugar de outro (ex.: "Comprar" virou "Confirmar"): ignora toques por
## [param seconds]. Sem isso, o segundo toque de um toque duplo no primeiro botão confirmava sem querer.
static func hold_off(button: BaseButton, seconds: float = GUARD_SECONDS) -> void:
	# Já travado (por aqui ou por [method guard]): a trava em andamento solta sozinha; guardar o filtro de agora
	# (IGNORE) deixaria o botão preso para sempre.
	if button.has_meta(_GUARD_META):
		return
	button.set_meta(_GUARD_META, int(button.mouse_filter))
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if button.is_inside_tree():
		_release_later(button.get_tree(), button, seconds)
	else:
		# Ainda fora da árvore (acabou de ser criado): conta a partir de quando entrar. Este lambda é do próprio
		# botão (sinal dele): some junto com ele.
		button.tree_entered.connect(func() -> void:
			_release_later(button.get_tree(), button, seconds), CONNECT_ONE_SHOT)


## Solta a trava do [param button] (devolve o filtro de toque guardado) depois de [param seconds]. O timer guarda só
## uma referência fraca: o botão pode ser apagado antes (ex.: a lista do baú é refeita quando o servidor responde ao
## "pegar") e um lambda que capturasse o botão direto soltaria "Lambda capture at index 0 was freed" no log.
static func _release_later(tree: SceneTree, button: BaseButton, seconds: float) -> void:
	var button_ref: WeakRef = weakref(button)
	tree.create_timer(seconds).timeout.connect(func() -> void:
		var alive: BaseButton = button_ref.get_ref() as BaseButton
		if alive != null and alive.has_meta(_GUARD_META):
			var previous: int = int(alive.get_meta(_GUARD_META))
			alive.mouse_filter = previous as Control.MouseFilter
			alive.remove_meta(_GUARD_META))


## Tween novo do [param control], matando o anterior (abrir de novo no meio da animação não briga com ela).
## null fora da árvore (sem animação: quem chama já deixou o valor final ou o restaura).
static func _new_tween(control: Control) -> Tween:
	if control.has_meta(_TWEEN_META):
		var old: Variant = control.get_meta(_TWEEN_META)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	if not control.is_inside_tree():
		return null
	var tween: Tween = control.create_tween()
	control.set_meta(_TWEEN_META, tween)
	return tween
