class_name ChestPanel
extends PixelMenuPanel
## Janela do **baú do acampamento** ([JOGO-19]): abre pelo botão "Abrir baú" que aparece perto de um baú aberto
## ([Hud]). Mostra o que sobrou para você (o sorteio é só seu): uma linha por item (ícone, nome, "+nível", classe) e as
## moedas. Tocar = pegar ([signal take_requested]); **Pegar tudo** pega as moedas e o que couber na mochila de uma vez
## ([signal take_all_requested], 2026-12-09). O servidor confere, põe na mochila e manda a lista atualizada.
##
## ```
## ┌──────── Baú (nv 7) ──────── [X]┐
## │ [ícone] Capuz do Atirador +3 · Atirador │
## │ [ícone] Túnica Arcana · Mago            │
## │ (●) 245 moedas                          │
## │ Toque para pegar.                       │
## │ [Pegar tudo]                            │
## │ [Fechar]                                │
## └─────────────────────────────────────────┘
## ```

## Tocou numa linha: pegar [param loot_id] do baú [param chest_id].
signal take_requested(chest_id: String, loot_id: String)
## Tocou em "Pegar tudo" do baú [param chest_id].
signal take_all_requested(chest_id: String)

## Altura do painel (px): cabe ~5 linhas; mais que isso a lista rola.
const HEIGHT_PX: float = 860.0
## Lado (px) do ícone do item na linha.
const ICON_PX: int = 72
const GOLD_COLOR: Color = Color(1.0, 0.84, 0.3)

var _chest_id: String = ""
var _list: VBoxContainer = null
var _hint: Label = null
## "Pegar tudo": só aparece com algo no baú.
var _take_all: Button = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("chest.title")
	I18n.bind(back_button, "common.close")
	var scroll: ScrollContainer = ScrollContainer.new()
	# Toque um pouco torto não vira rolagem ([constant PixelMenuPanel.SCROLL_DEADZONE_PX]).
	scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_list)
	_hint = PixelMenuPanel.make_label("", Color(1, 1, 1, 0.7))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_hint)
	_take_all = PixelMenuPanel.make_button(I18n.t("chest.take_all"))
	_take_all.add_theme_color_override("font_color", GOLD_COLOR)
	# Vai ao servidor: toque duplo não manda o pedido duas vezes.
	UiFx.guard(_take_all)
	_take_all.pressed.connect(func() -> void: take_all_requested.emit(_chest_id))
	body.add_child(_take_all)


## Baú cuja janela está aberta ("" = nenhum).
func chest_id() -> String:
	return _chest_id if visible else ""


## Mostra o que sobrou no baú [param chest] ([param entries]: itens e moedas).
func show_loot(chest: ChestInfo, entries: Array[LootEntry]) -> void:
	_chest_id = chest.id
	set_title(I18n.t("chest.boss_title" if chest.boss else "chest.level_title", {"n": chest.level}))
	for child: Node in _list.get_children():
		child.queue_free()
	for entry: LootEntry in entries:
		var button: Button = PixelMenuPanel.make_button(_entry_text(entry), true)
		# Deixa o arrasto chegar ao ScrollContainer (lista grande rola).
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.expand_icon = false
		if entry.item != null:
			button.icon = _small_icon(ItemIcons.item(entry.item.item_id))
			button.add_theme_color_override("font_color", ItemIcons.set_color(entry.item.set_name).lightened(0.35))
		else:
			button.add_theme_color_override("font_color", GOLD_COLOR)
		# Pegar vai ao servidor: toque duplo não manda o pedido duas vezes.
		UiFx.guard(button)
		button.pressed.connect(take_requested.emit.bind(chest.id, entry.loot_id))
		_list.add_child(button)
	_hint.text = I18n.t("chest.empty") if entries.is_empty() else I18n.t("chest.tap")
	_take_all.visible = not entries.is_empty()


func _entry_text(entry: LootEntry) -> String:
	if entry.item == null:
		return "  " + I18n.t("trade.gold", {"n": InventoryView.format_gold(entry.gold)})
	var level: String = " +%d" % entry.item.level if entry.item.level > 0 else ""
	return "  %s%s · %s" % [entry.item.name, level, I18n.set_name(entry.item.set_name)]


## Ícone reduzido para caber na linha (o original é pixel art grande).
func _small_icon(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var image: Image = texture.get_image()
	if image == null:
		return texture
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	image.resize(ICON_PX, ICON_PX, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)
