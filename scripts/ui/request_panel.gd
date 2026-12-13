class_name RequestPanel
extends PanelContainer
## Janela dos pedidos recebidos que esperam resposta: **convite de grupo** ([SOC-03], "X convidou você para o grupo")
## e **pedido de amizade** ([SOC-04], "X quer ser seu amigo"), com o tempo que falta e os botões **Aceitar** /
## **Recusar**, na moldura pixel art dos painéis (`PixelPanel`, [CLI-07]). Fica no alto da tela, logo abaixo da linha
## de XP (e **convite de guilda**, [SOC-06], "X convidou você para a guilda [TAG] Nome"), e **não pausa o jogo** (o joystick e as cartas continuam: o pedido pode chegar no meio de uma luta). Vários
## pedidos ao mesmo tempo (de qualquer tipo; também **pedido de troca**, [SOC-05], "X quer trocar com você"): um por vez, na ordem em que chegaram.
##
## Expirou (o servidor dá ~30 s, `expiresIn`): some sozinho, sem mandar nada — o servidor avisa quem pediu que não
## houve resposta. A [Hud] cria e repassa a resposta ([signal answered]) para o [Network].
## > mudança (2026-11-14): era o `GroupInvitePanel` (só grupo); generalizado para a amizade na etapa 3.

## Respondeu ao pedido do tipo [param kind] ([constant KIND_GROUP] / [constant KIND_FRIEND]) de [param from_id]
## ([param accept] = Aceitar).
signal answered(kind: String, from_id: String, accept: bool)

## Tipos de pedido.
const KIND_GROUP: String = "group"
const KIND_FRIEND: String = "friend"
const KIND_GUILD: String = "guild"
## Pedido de troca ([SOC-05]).
const KIND_TRADE: String = "trade"
## Largura (px no espaço de referência 720×1280).
const WIDTH_PX: float = 640.0
## Distância do topo da tela (px): logo abaixo da moldura de vida/mana e da linha de XP ([CLI-08]).
const TOP_PX: float = 230.0
## Chave do texto de cada tipo ([I18n]; `{name}` = quem pediu).
const _TEXTS: Dictionary[String, String] = {
	KIND_GROUP: "request.group",
	KIND_FRIEND: "request.friend",
	KIND_GUILD: "request.guild",
	KIND_TRADE: "request.trade",
}


## Um pedido esperando resposta.
class Request:
	extends RefCounted
	## [constant RequestPanel.KIND_GROUP] ou [constant RequestPanel.KIND_FRIEND].
	var kind: String = ""
	var from_id: String = ""
	var from_name: String = ""
	## Segundos até expirar.
	var seconds_left: float = 0.0
	## Texto extra no fim da frase (ex.: "[TAG] Nome" da guilda); vazio = nada.
	var detail: String = ""
	## Prazo total (s) quando chegou ou foi renovado (a barra mostra quanto sobra dele).
	var total: float = 1.0


## Ícone pixel art de cada tipo (`assets/ui/pixel/<nome>.png`).
const _ICONS: Dictionary[String, String] = {
	KIND_GROUP: "icon_group", KIND_FRIEND: "icon_players", KIND_GUILD: "icon_guild", KIND_TRADE: "icon_coin",
}
## Cor da barra do tempo: cheia (calma) → vazia (acabando).
const TIME_FULL_COLOR: Color = Color(0.95, 0.78, 0.35)
const TIME_LOW_COLOR: Color = Color(0.9, 0.3, 0.25)
## Trava (s) depois de responder, nos dois botões (ver [method _answer]).
const ANSWER_LOCK_SECONDS: float = 0.6

var _queue: Array[Request] = []
var _label: Label = null
var _icon: TextureRect = null
var _time_bar: ProgressBar = null
var _time_fill: StyleBoxFlat = null
## Segundos que faltam da trava depois de uma resposta ([method _answer]).
var _lock_left: float = 0.0
## Pedido que está na tela (troca = anima a entrada de novo).
var _shown: Request = null


func _init() -> void:
	theme_type_variation = &"PixelPanel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.0
	anchor_bottom = 0.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = TOP_PX
	custom_minimum_size = Vector2(WIDTH_PX, 0.0)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	column.add_child(top)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(56.0, 56.0)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_icon)
	_label = PixelMenuPanel.make_label("")
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_label)
	# Barra do tempo que falta: esvazia até o pedido expirar (dourada → vermelha no fim).
	_time_bar = ProgressBar.new()
	_time_bar.show_percentage = false
	_time_bar.custom_minimum_size = Vector2(0.0, 10.0)
	_time_bar.max_value = 1.0
	_time_fill = StyleBoxFlat.new()
	_time_fill.bg_color = TIME_FULL_COLOR
	_time_bar.add_theme_stylebox_override("fill", _time_fill)
	column.add_child(_time_bar)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var accept: Button = PixelMenuPanel.make_button(I18n.t("common.accept"))
	accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	accept.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	accept.pressed.connect(_answer.bind(true))
	row.add_child(accept)
	var reject: Button = PixelMenuPanel.make_button(I18n.t("common.decline"))
	reject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reject.add_theme_color_override("font_color", Color(1, 0.65, 0.6))
	reject.pressed.connect(_answer.bind(false))
	row.add_child(reject)


## Chegou um pedido do tipo [param kind] de [param from_name] que expira em [param expires_in] s. Um novo pedido do
## mesmo tipo e da mesma pessoa substitui o anterior (renova o prazo).
func add_request(kind: String, from_id: String, from_name: String, expires_in: float, detail: String = "") -> void:
	for existing: Request in _queue:
		if existing.kind == kind and existing.from_id == from_id:
			existing.seconds_left = expires_in
			existing.total = expires_in
			_refresh()
			return
	var request: Request = Request.new()
	request.kind = kind
	request.from_id = from_id
	request.from_name = from_name
	request.seconds_left = expires_in
	request.total = expires_in
	request.detail = detail
	_queue.append(request)
	SoundPlayer.play_notification("notify_request")
	_refresh()


## Esquece os pedidos do tipo [param kind] (ex.: entrei num grupo; os outros convites de grupo não servem mais).
func clear_kind(kind: String) -> void:
	var kept: Array[Request] = []
	for request: Request in _queue:
		if request.kind != kind:
			kept.append(request)
	_queue = kept
	_refresh()


func _process(delta: float) -> void:
	if _queue.is_empty():
		return
	_lock_left = maxf(0.0, _lock_left - delta)
	var expired: bool = false
	for request: Request in _queue:
		request.seconds_left -= delta
		expired = expired or request.seconds_left <= 0.0
	if expired:
		var alive: Array[Request] = []
		for request: Request in _queue:
			if request.seconds_left > 0.0:
				alive.append(request)
		_queue = alive
	_refresh()


func _answer(accept: bool) -> void:
	# Trava curta depois de cada resposta (vale para os dois botões): o segundo toque rápido de um toque duplo — ou
	# Aceitar logo depois de Recusar — respondia, sem querer, o PRÓXIMO pedido da fila.
	if _queue.is_empty() or _lock_left > 0.0:
		return
	var request: Request = _queue.pop_front()
	answered.emit(request.kind, request.from_id, accept)
	_lock_left = ANSWER_LOCK_SECONDS
	_refresh()


## Mostra o primeiro pedido da fila (ou esconde, sem nenhum): ícone do tipo, frase, tempo e a barra que esvazia.
func _refresh() -> void:
	var was_visible: bool = visible
	visible = not _queue.is_empty()
	if not visible:
		_shown = null
		return
	var request: Request = _queue[0]
	if request != _shown:
		_shown = request
		_icon.texture = _icon_texture(request.kind)
		# Pedido novo na tela: entra com a animação curta (também quando o anterior foi respondido).
		if was_visible:
			UiFx.fade_in(self, 0.12)
		else:
			UiFx.pop_in(self)
	var more: String = "" if _queue.size() == 1 else "\n" + I18n.tn("request.queue", _queue.size() - 1)
	var sentence: String = I18n.t(_TEXTS[request.kind], {"name": request.from_name}) if _TEXTS.has(request.kind) else request.from_name
	if not request.detail.is_empty():
		sentence += " " + request.detail
	_label.text = "%s (%d s)%s" % [sentence, ceili(request.seconds_left), more]
	var ratio: float = clampf(request.seconds_left / maxf(request.total, 0.001), 0.0, 1.0)
	_time_bar.value = ratio
	_time_fill.bg_color = TIME_LOW_COLOR.lerp(TIME_FULL_COLOR, clampf(ratio * 2.0, 0.0, 1.0))


## Ícone do tipo de pedido, ampliado pixel a pixel.
static func _icon_texture(kind: String) -> Texture2D:
	return PixelMenuPanel.icon_texture(_ICONS.get(kind, "icon_players"), 56)
