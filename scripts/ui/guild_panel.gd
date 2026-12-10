class_name GuildPanel
extends PixelMenuPanel
## Menu → "Guilda" ([SOC-06]; o botão está sempre no Menu). Telas dentro do mesmo painel ("Voltar" volta uma tela;
## da primeira, volta ao Menu — a [Hud] chama [method go_back]):
## - **Sem guilda:** "Criar guilda" e "Procurar guilda".
##   - **Criar:** Nome (3 a 20), Tag (3 letras/números), Descrição breve (até 120) e "Criar guilda · 1.000 moedas".
##   - **Procurar:** campo de busca (nome ou tag; acha também as cheias, marcadas "(cheia)") e a lista — sem busca, as
##     guildas que não estão cheias, da mais cheia para a mais vazia ("[TAG] Nome · 12/50"). Tocar
##     numa abre a **ficha** (descrição, líder, membros, criada em, XP de monstros e jogadores mortos somados) com
##     **Enviar solicitação** — não entra direto: líder/oficial aceita.
## - **Com guilda:** "[TAG] Nome", a descrição, "N de 50 membros", **Solicitações (N)** (só líder/oficiais),
##   **Editar descrição** (só o líder), a lista "Cargo · [nível] nome · online/offline" (tocar = [signal member_chosen])
##   e **Sair da guilda** (pede um segundo toque: sair dá 1 h sem entrar em outra).
##   - **Solicitações:** cada pedido com Aceitar / Recusar.
## A [Hud] chama [method show_guild] a cada mudança, [method show_list] e [method show_info] com as respostas.

## Tocou em "Criar guilda" com [param guild_name] / [param tag] / [param description] (como digitados).
signal create_pressed(guild_name: String, tag: String, description: String)
## Abriu o Procurar guilda ou buscou: pedir a lista ([param query] vazia = as que aceitam gente).
signal list_requested(query: String)
## Tocou numa guilda da lista: pedir a ficha.
signal info_requested(guild_id: String)
## Tocou em "Enviar solicitação" na ficha.
signal join_requested(guild_id: String)
## Líder/oficial respondeu ao pedido de [param player_id].
signal request_answered(player_id: String, accept: bool)
## Líder salvou a descrição nova.
signal description_saved(description: String)
## Tocou no membro [param player_id] ([param title] = "[nível] nome", para o título das opções).
signal member_chosen(player_id: String, title: String)
## Confirmou "Sair da guilda" (segundo toque).
signal leave_pressed

## Altura do painel (px).
const HEIGHT_PX: float = 1100.0
const OFFLINE_COLOR: Color = Color(1, 1, 1, 0.55)
const KEY_COLOR: Color = Color(1, 1, 1, 0.7)
const VALUE_COLOR: Color = Color(1, 0.85, 0.6)
const LEAVE_TEXT: String = "guild.leave"
const LEAVE_CONFIRM_TEXT: String = "guild.leave_confirm"

## Telas.
enum Screen { CHOICE, CREATE, BROWSE, INFO, GUILD, REQUESTS, EDIT }

var _screen: Screen = Screen.CHOICE
var _guild: GuildState = null
var _own_id: String = ""
## Guilda da ficha aberta.
var _info_id: String = ""
var _leave_armed: bool = false
var _content: VBoxContainer = null
## Campos da tela atual (criar/editar).
var _name_field: LineEdit = null
var _tag_field: LineEdit = null
var _description_field: LineEdit = null
## Busca do Procurar guilda (fica entre as telas: voltar da ficha refaz a mesma busca) e onde vai a lista.
var _query: String = ""
var _search_field: LineEdit = null
var _results: VBoxContainer = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title(I18n.t("guild.title"))
	# Idioma trocado: refaz a tela, menos os formulários (não perde o que já foi digitado).
	I18n.changed().connect(func() -> void:
		if _screen not in [Screen.CREATE, Screen.EDIT, Screen.BROWSE]:
			_render())
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	body.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_content)
	_render()
	visibility_changed.connect(func() -> void:
		if visible:
			_screen = Screen.GUILD if _guild != null else Screen.CHOICE
			_render())


## Minha guilda mudou ([param guild] null = sem guilda; [param own_id] = meu id).
func show_guild(guild: GuildState, own_id: String) -> void:
	var had: bool = _guild != null
	_guild = guild
	_own_id = own_id
	if guild != null and not had:
		_screen = Screen.GUILD
	elif guild == null and had:
		_screen = Screen.CHOICE
	elif guild != null and _screen == Screen.REQUESTS and not _can_manage():
		_screen = Screen.GUILD
	if _screen in [Screen.GUILD, Screen.REQUESTS, Screen.CHOICE]:
		_render()


## Chegou a lista do Procurar guilda (resposta da busca [param query]; resposta de outra busca é ignorada).
func show_list(query: String, guilds: Array[GuildState.Summary]) -> void:
	if _screen != Screen.BROWSE or query != _query or _results == null:
		return
	for child: Node in _results.get_children():
		child.queue_free()
	var hint: String = I18n.t("guild.list_hint") if query.is_empty() else I18n.t("guild.search_result")
	_results.add_child(_wrap(PixelMenuPanel.make_label(hint, KEY_COLOR)))
	if guilds.is_empty():
		var empty: String = I18n.t("guild.none_open") if query.is_empty() else I18n.t("guild.none_found")
		_results.add_child(_wrap(PixelMenuPanel.make_label(empty, KEY_COLOR)))
	for item: GuildState.Summary in guilds:
		var full: String = " " + I18n.t("guild.full_tag") if item.members >= GuildState.MAX_MEMBERS else ""
		var button: Button = PixelMenuPanel.make_button("[%s] %s · %d/%d%s" % [item.tag, item.name, item.members, GuildState.MAX_MEMBERS, full], true)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.pressed.connect(_open_info.bind(item.id))
		_results.add_child(button)


## Chegou a ficha de uma guilda.
func show_info(info: GuildState.Info) -> void:
	if _screen != Screen.INFO or info.id != _info_id:
		return
	_clear()
	set_title("[%s] %s" % [info.tag, info.name])
	I18n.player_text(_add_label(info.description if not info.description.is_empty() else I18n.t("guild.no_description")))
	_add_row(I18n.t("guild.role.leader"), info.leader_name)
	_add_row(I18n.t("guild.members"), "%d/%d" % [info.members, GuildState.MAX_MEMBERS])
	_add_row(I18n.t("guild.created_at"), _date_text(info.created_at))
	_add_row(I18n.t("guild.monster_xp"), InventoryView.format_gold(floori(info.monster_xp)))
	_add_row(I18n.t("guild.kills"), InventoryView.format_gold(info.kills))
	var full: bool = info.members >= GuildState.MAX_MEMBERS
	var send: Button = _add_button(I18n.t("guild.request_sent") if info.requested else (I18n.t("guild.full") if full else I18n.t("guild.send_request")), Callable())
	send.disabled = info.requested or full
	send.pressed.connect(func() -> void:
		# Recusa (ex.: espera de 1 h) chega como aviso; o botão fica desligado até abrir a ficha de novo.
		send.disabled = true
		send.text = I18n.t("guild.request_sent")
		join_requested.emit(info.id))


## "Voltar": uma tela para trás; `false` = já estava na primeira (a [Hud] volta ao Menu).
func go_back() -> bool:
	match _screen:
		Screen.CREATE, Screen.BROWSE:
			_screen = Screen.CHOICE
		Screen.INFO:
			_screen = Screen.BROWSE
			_render()
			list_requested.emit(_query)
			return true
		Screen.REQUESTS, Screen.EDIT:
			_screen = Screen.GUILD
		_:
			return false
	_render()
	return true


func _render() -> void:
	_clear()
	_leave_armed = false
	match _screen:
		Screen.CHOICE:
			_render_choice()
		Screen.CREATE:
			_render_create()
		Screen.BROWSE:
			_render_browse()
		Screen.INFO:
			_add_loader(SkeletonLoader.Layout.KEY_VALUE, 7, _content, func() -> void: info_requested.emit(_info_id))
		Screen.GUILD:
			_render_guild()
		Screen.REQUESTS:
			_render_requests()
		Screen.EDIT:
			_render_edit()


func _render_choice() -> void:
	if _guild != null:
		_screen = Screen.GUILD
		_render_guild()
		return
	set_title(I18n.t("guild.title"))
	_add_label(I18n.t("guild.not_in_guild"), KEY_COLOR)
	_add_button(I18n.t("guild.create"), func() -> void:
		_screen = Screen.CREATE
		_render())
	_add_button(I18n.t("guild.browse"), func() -> void:
		_query = ""
		_screen = Screen.BROWSE
		_render()
		list_requested.emit(_query))


## Procurar guilda: campo de busca + "Buscar" e, embaixo, a lista (esqueleto de carregamento até chegar).
func _render_browse() -> void:
	set_title(I18n.t("guild.browse"))
	_search_field = _make_field(I18n.t("guild.search_placeholder"), 20)
	_search_field.text = _query
	_search_field.text_submitted.connect(func(_text: String) -> void: _search())
	_add_button(I18n.t("guild.search"), _search)
	_results = VBoxContainer.new()
	_results.add_theme_constant_override("separation", 12)
	_content.add_child(_results)
	_add_loader(SkeletonLoader.Layout.LIST, 4, _results, func() -> void: list_requested.emit(_query))


## Busca o texto do campo (vazio = lista normal).
func _search() -> void:
	_query = _search_field.text.strip_edges()
	for child: Node in _results.get_children():
		child.queue_free()
	_add_loader(SkeletonLoader.Layout.LIST, 4, _results, func() -> void: list_requested.emit(_query))
	list_requested.emit(_query)


## Rótulo que quebra linha.
static func _wrap(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _render_create() -> void:
	set_title(I18n.t("guild.create"))
	_add_label(I18n.t("guild.name_label"))
	_name_field = _make_field(I18n.t("guild.name_example"), 20)
	_add_label(I18n.t("guild.tag_label"))
	_tag_field = _make_field(I18n.t("guild.tag_example"), 3)
	_add_label(I18n.t("guild.description_label", {"max": GuildState.DESCRIPTION_MAX}))
	_description_field = _make_field(I18n.t("guild.description_example"), GuildState.DESCRIPTION_MAX)
	# Erro de preenchimento aparece aqui, na hora, sem esperar o servidor.
	var error: Label = _add_label("", Color(1, 0.55, 0.5))
	error.visible = false
	var create: Button = PixelMenuPanel.set_icon(
		_add_button(I18n.t("guild.create_for", {"n": InventoryView.format_gold(Protocol.GUILD_CREATE_COST)}), Callable()), "icon_coin", 40)
	# Custa moedas: dois toques rápidos não podem virar dois pedidos.
	UiFx.guard(create, 1.0)
	create.pressed.connect(func() -> void:
		var problem: String = validate_create(_name_field.text, _tag_field.text)
		error.text = problem
		error.visible = not problem.is_empty()
		if problem.is_empty():
			create_pressed.emit(_name_field.text, _tag_field.text, _description_field.text))


func _render_guild() -> void:
	if _guild == null:
		return
	set_title(_guild.title())
	I18n.player_text(_add_label(_guild.description if not _guild.description.is_empty() else I18n.t("guild.no_description"), KEY_COLOR))
	_add_label(I18n.t("guild.member_count", {"n": _guild.members.size(), "max": GuildState.MAX_MEMBERS}), KEY_COLOR)
	if _can_manage():
		var requests: Button = PixelMenuPanel.set_icon(_add_button(I18n.t("guild.requests_n", {"n": _guild.requests.size()}), func() -> void:
			_screen = Screen.REQUESTS
			_render()), "icon_list", 40)
		# Tem pedido esperando: botão em dourado (chama a atenção de quem pode aceitar).
		if not _guild.requests.is_empty():
			requests.add_theme_color_override("font_color", VALUE_COLOR)
	if _guild.role_of(_own_id) == GuildState.ROLE_LEADER:
		_add_button(I18n.t("guild.edit_description"), func() -> void:
			_screen = Screen.EDIT
			_render())
	var online: int = 0
	for member: GuildState.Member in _guild.members:
		if member.online:
			online += 1
	_content.add_child(PixelMenuPanel.make_section(I18n.t("guild.members_online", {"n": online})))
	for member: GuildState.Member in _guild.members:
		var level: String = "" if member.level < 0 else "[%s] " % LevelText.short(member.level)
		var role: String = GuildState.role_label(member.role)
		var me: bool = member.id == _own_id
		var text: String = "%s · %s%s · %s" % [role, level, member.name, I18n.t("guild.you") if me else (I18n.t("guild.online") if member.online else I18n.t("guild.offline"))]
		var button: Button = _add_button(text, member_chosen.emit.bind(member.id, "%s%s" % [level, member.name]), true)
		PixelMenuPanel.set_presence(button, member.online or me)
		button.add_theme_constant_override("h_separation", 16)
		if not member.online and not me:
			button.add_theme_color_override("font_color", OFFLINE_COLOR)
		button.disabled = me
	_content.add_child(PixelMenuPanel.make_divider())
	var leave: Button = PixelMenuPanel.set_icon(_add_button(I18n.t(LEAVE_TEXT), Callable()), "icon_exit", 40)
	leave.add_theme_color_override("font_color", Color(1, 0.6, 0.55))
	UiFx.guard(leave)
	leave.pressed.connect(func() -> void:
		if not _leave_armed:
			_leave_armed = true
			leave.text = I18n.t(LEAVE_CONFIRM_TEXT)
			return
		_leave_armed = false
		leave.text = I18n.t(LEAVE_TEXT)
		leave_pressed.emit())


func _render_requests() -> void:
	set_title(I18n.t("guild.requests"))
	if _guild == null or _guild.requests.is_empty():
		_content.add_child(PixelMenuPanel.make_empty_state(I18n.t("guild.no_requests"), "icon_list"))
		return
	var now: float = Time.get_unix_time_from_system()
	for request: GuildState.Request in _guild.requests:
		_add_label("%s · %s" % [request.name, _ago(now - request.at / 1000.0)])
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_content.add_child(row)
		for accept: bool in [true, false]:
			var button: Button = PixelMenuPanel.make_button(I18n.t("common.accept") if accept else I18n.t("common.decline"))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.mouse_filter = Control.MOUSE_FILTER_PASS
			button.add_theme_color_override("font_color", Color(0.6, 1, 0.6) if accept else Color(1, 0.65, 0.6))
			# Respondido: os dois botões do pedido apagam até a lista nova chegar (sem resposta dupla).
			button.pressed.connect(func() -> void:
				for sibling: Node in row.get_children():
					(sibling as Button).disabled = true
				request_answered.emit(request.id, accept))
			row.add_child(button)


func _render_edit() -> void:
	set_title(I18n.t("guild.edit_description"))
	_add_label(I18n.t("guild.description_label", {"max": GuildState.DESCRIPTION_MAX}))
	_description_field = _make_field(I18n.t("guild.description_example"), GuildState.DESCRIPTION_MAX)
	_description_field.text = _guild.description if _guild != null else ""
	_add_button(I18n.t("common.save"), func() -> void:
		description_saved.emit(_description_field.text)
		_screen = Screen.GUILD
		_render())


func _open_info(guild_id: String) -> void:
	_info_id = guild_id
	_screen = Screen.INFO
	_render()
	info_requested.emit(guild_id)


## true se sou líder ou oficial.
func _can_manage() -> bool:
	return _guild != null and _guild.can_invite(_own_id)


## "17/11/2026" de um instante em ms desde 1970.
static func _date_text(ms: float) -> String:
	return I18nFormat.date(ms)


## "há 5 min" / "há 3 h" / "há 2 d".
static func _ago(seconds: float) -> String:
	var minutes: int = maxi(0, int(seconds / 60.0))
	if minutes < 60:
		return I18n.t("time.ago_minutes", {"n": maxi(1, minutes)})
	if minutes < 60 * 24:
		return I18n.t("time.ago_hours", {"n": minutes / 60})
	return I18n.t("time.ago_days", {"n": minutes / (60 * 24)})


func _clear() -> void:
	_results = null
	for child: Node in _content.get_children():
		child.queue_free()


func _add_label(text: String, color: Color = Color(1, 1, 1)) -> Label:
	var label: Label = PixelMenuPanel.make_label(text, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(label)
	return label


## Botão na tela atual; [param on_pressed] vazio = quem chamou liga depois.
func _add_button(text: String, on_pressed: Callable, align_left: bool = false) -> Button:
	var button: Button = PixelMenuPanel.make_button(text, align_left)
	# Deixa o arrasto chegar ao ScrollContainer (lista grande rola).
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	if on_pressed.is_valid():
		button.pressed.connect(on_pressed)
	_content.add_child(button)
	return button


## Linha "Nome ........ valor".
func _add_row(key: String, value: String) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var key_label: Label = PixelMenuPanel.make_label(key, KEY_COLOR)
	key_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(key_label)
	var value_label: Label = PixelMenuPanel.make_label(value, VALUE_COLOR)
	value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(value_label)
	_content.add_child(row)


## Padrão do nome da guilda (letras com acento, números e espaços), compilado uma vez.
static var _name_pattern: RegEx = null


## Esqueleto de carregamento em [param parent] ([param on_retry] = refazer o pedido no "Tentar de novo").
func _add_loader(layout: SkeletonLoader.Layout, rows: int, parent: Container, on_retry: Callable) -> void:
	var loader: SkeletonLoader = SkeletonLoader.new(layout, rows)
	loader.retry_pressed.connect(on_retry)
	parent.add_child(loader)


## Confere os campos de "Criar guilda" antes de mandar (as mesmas regras do servidor, que continua decidindo):
## devolve o problema em português ou "" se está tudo certo. Só evita ida e volta à toa e mostra o erro na hora.
## ATENÇÃO: espelho de `normalizeGuildName`/`normalizeGuildTag` em `mmo-server/src/social/guilds.ts`.
static func validate_create(guild_name: String, tag: String) -> String:
	var clean_name: String = guild_name.strip_edges()
	if clean_name.length() < 3 or clean_name.length() > 20:
		return I18n.t("guild.name_length")
	if _name_pattern == null:
		_name_pattern = RegEx.create_from_string("^[\\p{L}\\p{N} ]+$")
	if _name_pattern.search(clean_name) == null:
		return I18n.t("guild.name_chars")
	var clean_tag: String = tag.strip_edges()
	if clean_tag.length() != 3:
		return I18n.t("guild.tag_length")
	for i: int in range(clean_tag.length()):
		var code: int = clean_tag.unicode_at(i)
		var is_digit: bool = code >= 48 and code <= 57
		var is_upper: bool = code >= 65 and code <= 90
		var is_lower: bool = code >= 97 and code <= 122
		if not (is_digit or is_upper or is_lower):
			return I18n.t("guild.tag_chars")
	return ""


## Campo de texto no estilo pixel art ([CLI-07]).
func _make_field(placeholder: String, max_chars: int) -> LineEdit:
	var field: LineEdit = LineEdit.new()
	field.theme_type_variation = &"PixelLineEdit"
	field.placeholder_text = placeholder
	field.max_length = max_chars
	field.custom_minimum_size = Vector2(0.0, PixelMenuPanel.BUTTON_HEIGHT_PX)
	_content.add_child(field)
	return field
