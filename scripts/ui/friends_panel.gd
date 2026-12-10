class_name FriendsPanel
extends PixelMenuPanel
## Menu → "Amigos" ([SOC-04]): lista dos meus amigos, um botão por amigo com o nome e "online"/"offline" (online
## primeiro, como o servidor manda). Tocar num amigo = [signal friend_chosen] (a [Hud] abre as opções: Atributos e
## Convidar para o grupo quando ele está na minha zona, e Remover amigo). A [Hud] chama [method show_friends] a cada
## mudança da lista (amigo novo, removido, entrou ou saiu do servidor). Mais de ~6 amigos: a lista rola.

## Tocou no amigo [param player_id] ([param title] = nome dele, para o título das opções).
signal friend_chosen(player_id: String, title: String)

## Altura do painel (px), igual à de Jogadores Próximos.
const HEIGHT_PX: float = 980.0
## Cor do texto de amigo offline (apagado).
const OFFLINE_COLOR: Color = Color(1, 1, 1, 0.55)

var _empty_label: Control = null
var _count_label: Label = null
var _list: VBoxContainer = null


## Última lista mostrada (para refazer na troca de idioma).
var _last_list: FriendList = null


func _init() -> void:
	I18n.changed().connect(func() -> void:
		if _last_list != null:
			show_friends(_last_list))
	super(HEIGHT_PX)
	set_title("Amigos")
	_count_label = PixelMenuPanel.make_label("", PixelMenuPanel.MUTED_COLOR)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.visible = false
	body.add_child(_count_label)
	_empty_label = PixelMenuPanel.make_empty_state(
		I18n.t("friends.empty"), "icon_players")
	I18n.bind(_empty_label.get_child(_empty_label.get_child_count() - 1), "friends.empty")
	body.add_child(_empty_label)
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	# Começa vazia: só o aviso de lista vazia aparece (centralizado).
	scroll.visible = false
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_list)


## Mostra [param list] (na ordem do servidor).
func show_friends(list: FriendList) -> void:
	_last_list = list
	for child: Node in _list.get_children():
		child.queue_free()
	var online: int = 0
	for friend: FriendList.Friend in list.friends:
		var button: Button = PixelMenuPanel.make_button(
			"%s · %s" % [friend.name, I18n.t("guild.online") if friend.online else I18n.t("guild.offline")], true)
		# Quadradinho verde/cinza na frente: dá para ver quem está online sem ler.
		PixelMenuPanel.set_presence(button, friend.online)
		button.add_theme_constant_override("h_separation", 16)
		if friend.online:
			online += 1
		else:
			button.add_theme_color_override("font_color", OFFLINE_COLOR)
		# Deixa o arrasto chegar ao ScrollContainer (lista grande rola).
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.pressed.connect(friend_chosen.emit.bind(friend.id, friend.name))
		_list.add_child(button)
	_empty_label.visible = list.friends.is_empty()
	(_list.get_parent() as Control).visible = not _empty_label.visible
	_count_label.visible = not list.friends.is_empty()
	_count_label.text = I18n.t("friends.online_count", {"n": online, "max": list.friends.size()})
