class_name ChatPanel
extends PanelContainer
## Painel do **chat** ([SOC-09]): metade de baixo da tela, feito por código; o campo de digitar fica no topo do painel
## (o teclado do celular sobe por baixo e cobriria um campo no fim). Abre pelo botão do chat (balões) da HUD ([Hud]).
##
## ```
## ┌ [Tudo][Geral][Grupo][Guilda][Privado][Global]  [X]┐
## │ (aviso de recusa)                                  │
## │ (Para: [nome] só no Privado)                       │
## │ [ mensagem…                         ] [Enviar]     │  em cima: o teclado do celular cobre a parte de baixo
## │ [Geral] [ODL][12] Ana: oi                          │  últimas 100; tocar no nome = privado para ele
## │ [Privado] para Beto: segredo                       │
## └────────────────────────────────────────────────────┘
## ```
## **Admin** ([JOGO-43]): quem tem a flag admin, ao digitar "/", vê acima do campo a lista de comandos e, em cada parte
## do comando, o exemplo e as sugestões (jogador, item...). Setas escolhem, **Tab** completa SÓ a parte atual (a sugestão
## aparece apagada no fim do texto), Enter completa quando falta terminar a parte, Esc fecha; no celular, tocar na linha.
## Quem sabe o que existe é o servidor ([constant Protocol.MSG_ADMIN_HINT]); aqui só se desenha.
##
## Na aba **Tudo** o envio vai para o Geral. O servidor limpa o texto, confere os limites (anti-spam, Global a cada
## 10 min) e devolve a própria mensagem (é ela que aparece aqui) ou a recusa ([method show_refused]).

## Mandar [param text] no [param channel] (para [param to], só no privado).
signal send_requested(channel: String, text: String, to: String)
## Fechar.
signal close_pressed

## Canais na ordem das abas ("all" = Tudo). ATENÇÃO: canais = CHAT_CHANNELS em mmo-server/src/social/chat.ts.
const TABS: Array[String] = ["all", "zone", "group", "guild", "private", "global"]
const TAB_TITLES: Dictionary[String, String] = {"all": "chat.tab.all", "zone": "chat.tab.zone", "group": "chat.tab.group", "guild": "chat.tab.guild", "private": "chat.tab.private", "global": "chat.tab.global"}
## Ícone pixel art de cada aba (`assets/ui/pixel/`, de `tools/ui/make_pixel_ui.gd`).
const TAB_ICONS: Dictionary[String, String] = {"all": "icon_chat", "zone": "icon_zone", "group": "icon_group", "guild": "icon_guild", "private": "icon_private", "global": "icon_global"}
## Cor de cada canal (Geral branco, Grupo verde, Guilda azul, Privado rosa, Global dourado).
const COLORS: Dictionary[String, Color] = {
	"zone": Color(1, 1, 1),
	"group": Color(0.55, 1.0, 0.55),
	"guild": Color(0.55, 0.75, 1.0),
	"private": Color(1.0, 0.6, 0.85),
	"global": Color(1.0, 0.84, 0.3),
}
## Mensagens guardadas (todas as abas juntas).
const MAX_MESSAGES: int = 100
## Tamanho máximo da mensagem. ATENÇÃO: = CHAT_MAX_LENGTH em mmo-server/src/social/chat.ts.
const MAX_LENGTH: int = 200
## Folga de linhas no log antes de redesenhar só as últimas [constant MAX_MESSAGES] (redesenhar a cada mensagem
## custaria mais que deixar crescer um pouco).
const LOG_SLACK: int = 25
## Linhas de sugestão que a lista do admin mostra ([JOGO-43]). ATENÇÃO: o servidor manda no máximo ADMIN_HINT_MAX_OPTIONS
## (mmo-server/src/items/adminHints.ts).
const HINT_ROWS: int = 8
## Altura (px) de cada linha da lista do admin.
const HINT_ROW_PX: float = 44.0
## Cor da parte do comando que está sendo digitada, na linha de uso.
const HINT_ACTIVE_COLOR: Color = Color(1.0, 0.84, 0.3)

var _messages: Array[ChatMessage] = []
var _tab: String = "all"
var _tab_buttons: Dictionary[String, Button] = {}
var _log: RichTextLabel = null
var _to_field: LineEdit = null
var _text_field: LineEdit = null
var _notice: Label = null
## Quantas linhas o log mostra agora (ver [constant LOG_SLACK]).
var _log_count: int = 0
## Lista do admin (acima do campo): linha de uso + sugestões. Solta da hierarquia ([member Control.top_level]).
var _hint_popup: PanelContainer = null
var _hint_usage: RichTextLabel = null
var _hint_rows: VBoxContainer = null
## Sugestão apagada no fim do texto (o que o Tab completaria).
var _ghost: Label = null
## Última ajuda do servidor ([constant Protocol.MSG_ADMIN_HINT]) para o texto atual do campo; vazio = sem ajuda.
var _hint: Dictionary = {}
## Sugestões da ajuda atual ({ value, label }) e qual está marcada.
var _hint_options: Array[Dictionary] = []
var _hint_selected: int = 0


func _init() -> void:
	theme_type_variation = &"PixelPanel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	anchor_left = 0.0
	anchor_right = 1.0
	anchor_top = 0.42
	anchor_bottom = 1.0


func _ready() -> void:
	I18n.changed().connect(func() -> void: _set_tab(_tab))
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	column.add_child(top)
	var tabs: HFlowContainer = HFlowContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("h_separation", 6)
	tabs.add_theme_constant_override("v_separation", 6)
	top.add_child(tabs)
	for tab: String in TABS:
		var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(I18n.t(TAB_TITLES[tab])), TAB_ICONS[tab], 32)
		I18n.bind(button, TAB_TITLES[tab])
		button.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
		button.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
		# No HFlowContainer: largura do texto + folga (antes sobrava só o ícone com o texto escondido).
		PixelMenuPanel.fit_text_width(button)
		button.pressed.connect(_set_tab.bind(tab))
		tabs.add_child(button)
		_tab_buttons[tab] = button
	var close: Button = PixelMenuPanel.make_close_button()
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(close_pressed.emit)
	top.add_child(close)

	_notice = Label.new()
	_notice.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	_notice.add_theme_color_override("font_color", Color(1.0, 0.5, 0.45))
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_notice)

	_to_field = LineEdit.new()
	_to_field.theme_type_variation = &"PixelLineEdit"
	_to_field.placeholder_text = "chat.to_placeholder"
	_to_field.max_length = 16
	_to_field.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	column.add_child(_to_field)

	var input: HBoxContainer = HBoxContainer.new()
	input.add_theme_constant_override("separation", 8)
	column.add_child(input)
	_text_field = LineEdit.new()
	_text_field.theme_type_variation = &"PixelLineEdit"
	_text_field.placeholder_text = "chat.message_placeholder"
	_text_field.max_length = MAX_LENGTH
	_text_field.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	_text_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text_field.text_submitted.connect(func(_text: String) -> void: _send())
	_text_field.text_changed.connect(_on_text_changed)
	_text_field.gui_input.connect(_on_field_input)
	_build_hint_ui()
	input.add_child(_text_field)
	var send: Button = PixelMenuPanel.make_button(I18n.t("tickets.send"))
	I18n.bind(send, "tickets.send")
	send.custom_minimum_size = Vector2(160.0, PixelMenuPanel.TOUCH_MIN_PX)
	send.pressed.connect(_send)
	input.add_child(send)

	_log = RichTextLabel.new()
	# Texto de jogadores: nunca traduzido ([I18n.player_text]).
	I18n.player_text(_log)
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 24)
	_log.meta_clicked.connect(_on_name_clicked)
	column.add_child(_log)
	_set_tab("all")
	visibility_changed.connect(_clear_hint)
	if Network.instance != null:
		Network.instance.admin_hint_received.connect(_on_admin_hint)


## Chegou uma mensagem (inclusive a sua de volta). Guarda as últimas [constant MAX_MESSAGES].
func add_message(message: ChatMessage) -> void:
	_messages.append(message)
	if _messages.size() > MAX_MESSAGES:
		_messages.pop_front()
	if is_node_ready() and (_tab == "all" or _tab == message.channel):
		_log_count += 1
		# O log não pode crescer para sempre (memória e custo de desenho numa sessão longa): passou do limite com
		# folga, redesenha só as últimas [constant MAX_MESSAGES].
		if _log_count > MAX_MESSAGES + LOG_SLACK:
			_render_log()
		else:
			_log.append_text(_line(message) + "\n")


## Sua mensagem foi recusada ([param reason] do servidor; [param seconds] = espera).
func show_refused(channel: String, reason: String, seconds: int) -> void:
	_notice.text = refused_text(channel, reason, seconds)


## Texto da recusa, também usado no aviso da HUD com o painel fechado.
static func refused_text(_channel: String, reason: String, seconds: int) -> String:
	match reason:
		"spam":
			return I18n.t("chat.spam", {"n": seconds})
		"repeat":
			return I18n.t("chat.repeat", {"n": seconds})
		"cooldown":
			return I18n.t("chat.global_cooldown", {"m": seconds / 60, "s": "%02d" % (seconds % 60)})
		"not_in_group":
			return I18n.t("chat.not_in_group")
		"not_in_guild":
			return I18n.t("guild.not_in_guild")
		"player_not_found":
			return I18n.t("chat.player_not_found")
	return I18n.t("chat.invalid", {"max": MAX_LENGTH})


## Linha de uma mensagem curta, sem o nome do canal (o resumo em cima do joystick com o painel fechado).
static func short_line(message: ChatMessage) -> String:
	var who: String = I18n.t("chat.to", {"name": message.to}) if message.channel == "private" and message.from_id == Network.instance.player_id else message.from
	return "%s: %s" % [who, message.text]


## Põe o cursor no campo da mensagem (PC: o Enter abre o chat já pronto para digitar, [CLI-15]).
func focus_input() -> void:
	_text_field.grab_focus()


## Abre o privado para [param player_name] (opções do jogador → "Mandar mensagem", ou tocar no nome).
func start_private(player_name: String) -> void:
	_set_tab("private")
	_to_field.text = player_name
	_text_field.grab_focus()


func _set_tab(tab: String) -> void:
	_tab = tab
	_notice.text = ""
	for key: String in _tab_buttons.keys():
		PixelMenuPanel.mark_tab(_tab_buttons[key], key == tab)
	_to_field.visible = tab == "private"
	_text_field.placeholder_text = I18n.t("chat.message_in", {"channel": I18n.t(TAB_TITLES["zone" if tab == "all" else tab])})
	_render_log()


## Redesenha o log com as mensagens guardadas da aba atual.
func _render_log() -> void:
	_log.clear()
	_log_count = 0
	for message: ChatMessage in _messages:
		if _tab == "all" or _tab == message.channel:
			_log.append_text(_line(message) + "\n")
			_log_count += 1


func _send() -> void:
	var text: String = _text_field.text.strip_edges()
	if text.is_empty():
		return
	var channel: String = "zone" if _tab == "all" else _tab
	var to: String = _to_field.text.strip_edges() if channel == "private" else ""
	if channel == "private" and to.is_empty():
		_notice.text = I18n.t("chat.need_to")
		return
	_notice.text = ""
	send_requested.emit(channel, text, to)
	_text_field.text = ""
	_clear_hint()


## "[Geral] [TAG][nível] Nome: texto" na cor do canal; o nome é um link (tocar = privado para ele).
func _line(message: ChatMessage) -> String:
	var color: Color = COLORS.get(message.channel, Color.WHITE)
	var mine: bool = message.from_id == Network.instance.player_id
	var who: String = ""
	if message.channel == "private" and mine:
		who = I18n.t("chat.to", {"name": "[url=%s]%s[/url]" % [_escape(message.to), _escape(message.to)]})
	else:
		var tag: String = ("[lb]%s[rb]" % _escape(message.guild_tag)) if not message.guild_tag.is_empty() else ""
		who = "%s[lb]%s[rb] [url=%s]%s[/url]" % [tag, LevelText.short(message.level), _escape(message.from), _escape(message.from)]
	return "[color=#%s][lb]%s[rb] %s: %s[/color]" % [color.to_html(false), I18n.t(TAB_TITLES.get(message.channel, "chat.tab.zone")), who, _escape(message.text)]


func _on_name_clicked(meta: Variant) -> void:
	var player_name: String = str(meta)
	if player_name != Network.instance.username:
		start_private(player_name)


## Tira o poder de BBCode do texto do jogador ("[" vira o caractere literal).
static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")


# ---------------------------------------------------------------------------------------------------------------------
# Ajuda dos comandos do admin ([JOGO-43])
# ---------------------------------------------------------------------------------------------------------------------

## Monta a lista (acima do campo) e a sugestão apagada. Ficam escondidas até o servidor mandar a ajuda.
func _build_hint_ui() -> void:
	_ghost = Label.new()
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.modulate = Color(1.0, 1.0, 1.0, 0.4)
	_ghost.visible = false
	_text_field.add_child(_ghost)

	_hint_popup = PanelContainer.new()
	_hint_popup.theme_type_variation = &"PixelPanel"
	_hint_popup.top_level = true
	_hint_popup.visible = false
	_hint_popup.z_index = 50
	add_child(_hint_popup)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	_hint_popup.add_child(column)
	_hint_usage = RichTextLabel.new()
	I18n.player_text(_hint_usage)
	_hint_usage.bbcode_enabled = true
	_hint_usage.fit_content = true
	_hint_usage.scroll_active = false
	_hint_usage.add_theme_font_size_override("normal_font_size", 24)
	column.add_child(_hint_usage)
	_hint_rows = VBoxContainer.new()
	_hint_rows.add_theme_constant_override("separation", 2)
	column.add_child(_hint_rows)
	set_process(false)


## O texto mudou: admin que começou com "/" pede a ajuda ao servidor; senão some tudo.
func _on_text_changed(text: String) -> void:
	if Network.instance != null and Network.instance.is_admin and text.begins_with("/"):
		Network.instance.send_admin_hint(text)
	else:
		_clear_hint()


## Chegou a ajuda. Descarta se o campo já mudou (a resposta demora um pouco) ou se o painel está fechado.
func _on_admin_hint(hint: Dictionary) -> void:
	if not visible or Protocol.read_string(hint, "text") != _text_field.text:
		return
	_hint = hint
	_hint_options.clear()
	for option: Dictionary in Protocol.read_dict_array(hint, "options"):
		_hint_options.append(option)
	_hint_selected = 0
	_render_hint()


## Esconde a lista e a sugestão apagada.
func _clear_hint() -> void:
	_hint = {}
	_hint_options.clear()
	_hint_selected = 0
	if _hint_popup != null:
		_hint_popup.visible = false
		_ghost.visible = false
		set_process(false)


## Desenha a linha de uso (a parte atual em destaque + exemplo), as sugestões e a sugestão apagada.
func _render_hint() -> void:
	if _hint.is_empty():
		_clear_hint()
		return
	var params: Array = _hint.get("params", []) as Array
	var active: int = Protocol.read_int(_hint, "active", -1)
	var parts: PackedStringArray = PackedStringArray()
	for index: int in params.size():
		var label: String = _escape(str(params[index]))
		parts.append("[color=#%s]%s[/color]" % [HINT_ACTIVE_COLOR.to_html(false), label] if index == active else label)
	var example: String = Protocol.read_string(_hint, "example")
	var usage: String = " ".join(parts) if not params.is_empty() else I18n.t("chat.admin_unknown")
	_hint_usage.text = ""
	_hint_usage.append_text(usage + ("   [color=#9a9a9a]%s[/color]" % _escape(I18n.t("chat.admin_example", {"example": example})) if not example.is_empty() else ""))

	for child: Node in _hint_rows.get_children():
		_hint_rows.remove_child(child)
		child.queue_free()
	for index: int in mini(_hint_options.size(), HINT_ROWS):
		var option: Dictionary = _hint_options[index]
		var row: Button = Button.new()
		row.theme_type_variation = &"PixelButton"
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.focus_mode = Control.FOCUS_NONE
		row.custom_minimum_size = Vector2(0.0, HINT_ROW_PX)
		row.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
		var detail: String = Protocol.read_string(option, "label")
		row.text = "%s    %s" % [Protocol.read_string(option, "value"), detail] if not detail.is_empty() else Protocol.read_string(option, "value")
		PixelMenuPanel.mark_tab(row, index == _hint_selected)
		row.pressed.connect(_accept_option.bind(index))
		_hint_rows.add_child(row)
	_hint_popup.visible = true
	set_process(true)
	_place_hint()
	_update_ghost()


## Põe a lista logo acima do campo, da mesma largura (a lista é solta da hierarquia, então vale a posição na tela).
func _place_hint() -> void:
	_hint_popup.reset_size()
	var height: float = _hint_popup.get_combined_minimum_size().y
	_hint_popup.size = Vector2(_text_field.size.x, height)
	_hint_popup.global_position = _text_field.global_position - Vector2(0.0, height + 6.0)


func _process(_delta: float) -> void:
	if _hint_popup != null and _hint_popup.visible:
		_place_hint()
		_update_ghost()


## A parte que está sendo digitada (do `start` do servidor até o fim do texto).
func _hint_token() -> String:
	var start: int = Protocol.read_int(_hint, "start")
	return _text_field.text.substr(start)


## Mostra, apagado, o que falta da sugestão marcada no fim do texto — só quando ela COMEÇA com o que foi digitado e o
## cursor está no fim. O Tab completa isso.
func _update_ghost() -> void:
	_ghost.visible = false
	if _hint.is_empty() or _hint_options.is_empty() or _text_field.caret_column != _text_field.text.length():
		return
	var value: String = Protocol.read_string(_hint_options[_hint_selected], "value")
	var token: String = _hint_token()
	if value.length() <= token.length() or not value.to_lower().begins_with(token.to_lower()):
		return
	var font: Font = _text_field.get_theme_font("font")
	var font_size: int = _text_field.get_theme_font_size("font_size")
	var box: StyleBox = _text_field.get_theme_stylebox("normal")
	var typed: float = font.get_string_size(_text_field.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var left: float = box.get_margin(SIDE_LEFT) + typed
	if left > _text_field.size.x - box.get_margin(SIDE_RIGHT) - 20.0:
		return
	_ghost.text = value.substr(token.length())
	_ghost.add_theme_font_override("font", font)
	_ghost.add_theme_font_size_override("font_size", font_size)
	_ghost.position = Vector2(left, (_text_field.size.y - _ghost.get_combined_minimum_size().y) * 0.5)
	_ghost.visible = true


## Troca SÓ a parte atual pela sugestão [param index] e deixa um espaço para a próxima parte (nunca o comando todo).
func _accept_option(index: int) -> void:
	if index < 0 or index >= _hint_options.size():
		return
	var start: int = Protocol.read_int(_hint, "start")
	var value: String = Protocol.read_string(_hint_options[index], "value")
	_text_field.text = _text_field.text.substr(0, start) + value + " "
	_text_field.caret_column = _text_field.text.length()
	_text_field.grab_focus()
	_on_text_changed(_text_field.text)


## Teclas do campo com a lista aberta: setas escolhem, Tab completa a parte, Enter completa se ainda falta terminar a
## parte (ou se vem outra parte obrigatória), Esc fecha. Fora isso, o campo age normal (Enter envia).
func _on_field_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or _hint.is_empty() or not _hint_popup.visible:
		return
	var count: int = mini(_hint_options.size(), HINT_ROWS)
	match key.keycode:
		KEY_DOWN, KEY_UP:
			if count > 0:
				_hint_selected = posmod(_hint_selected + (1 if key.keycode == KEY_DOWN else -1), count)
				_render_hint()
			_text_field.accept_event()
		KEY_TAB:
			_accept_option(_hint_selected)
			_text_field.accept_event()
		KEY_ENTER, KEY_KP_ENTER:
			if count > 0 and _enter_completes():
				_accept_option(_hint_selected)
				_text_field.accept_event()
		KEY_ESCAPE:
			_clear_hint()
			_text_field.accept_event()


## O Enter completa (em vez de enviar) quando a sugestão marcada ainda não é o que está escrito, ou quando é, mas vem
## outra parte obrigatória (`<...>`) depois dela.
func _enter_completes() -> bool:
	var value: String = Protocol.read_string(_hint_options[_hint_selected], "value")
	if value.to_lower() != _hint_token().to_lower():
		return true
	var params: Array = _hint.get("params", []) as Array
	var next: int = Protocol.read_int(_hint, "active", -1) + 1
	return next > 0 and next < params.size() and str(params[next]).begins_with("<")
