class_name ItemDetailPanel
extends PanelContainer
## Ficha de um item ([CLI-10]): abre ao tocar num item do inventário. Mostra o ícone, nome, conjunto, slot e a
## descrição; depois o ataque simples (armas) e cada habilidade com a imagem dela e os números: dano, cura,
## escudo e quanto dura, alcance, raio, tempo de lançamento, recarga e mana ([method AbilityView.stats]).
## Embaixo: "Vestir" (item da mochila) ou "Tirar" (item vestido), "Destruir" e "Voltar". "Destruir" troca os botões
## pela pergunta "Você deseja destruir…?" com Sim / Não ([JOGO-24]). Item melhorado ([JOGO-16]): nome com "+N"
## e uma etiqueta por atributo com os pontos e o efeito (valem para o personagem enquanto o item está vestido).
## Material ou poção ([JOGO-34]): "Material · 12 de 99" e, no lugar de "Vestir", "Dividir" (com 2+ unidades: metade
## vai para uma vaga nova, para vender, trocar ou guardar só uma parte). Poção: "Consumível 1" / "Consumível 2" põem
## ela numa das cartas de consumível da HUD.
##
## Montada em código a cada [method show_item]; os números vêm do servidor (só exibição, [JOGO-04]).

## Apertou "Vestir" ([param equipped] false: item da mochila) ou "Tirar" ([param equipped] true).
signal action_pressed(item: InventoryState.Item, equipped: bool)
## Confirmou "Sim" em "Você deseja destruir…?" ([JOGO-24]): o item some para sempre.
signal destroy_confirmed(item: InventoryState.Item)
## Apertou "Voltar" (volta para o inventário).
signal back_pressed
## Apertou "Dividir" numa pilha ([JOGO-34]): [param amount] unidades vão para uma vaga nova.
signal split_requested(item: InventoryState.Item, amount: int)
## Apertou "Consumível 1"/"Consumível 2" numa poção ([JOGO-34]): [param card] = 0 ou 1.
signal consumable_card_requested(item: InventoryState.Item, card: int)
## Apertou "Abrir" numa Sacola de horda ([JOGO-42]): o servidor sorteia 5 prêmios (só fora da arena da Horda).
signal bag_open_requested(item: InventoryState.Item)

## Rótulo do tipo de empilhável na ficha ([JOGO-34]).
const KIND_LABELS: Dictionary[String, String] = {"material": "detail.kind_material", "potion": "detail.kind_potion", "bag": "detail.kind_bag"}

## Cor da etiqueta de cada tipo de número.
const STAT_COLORS: Dictionary[AbilityView.StatKind, Color] = {
	AbilityView.StatKind.DAMAGE: Color(0.62, 0.18, 0.14),
	AbilityView.StatKind.HEAL: Color(0.18, 0.5, 0.2),
	AbilityView.StatKind.SHIELD: Color(0.2, 0.36, 0.62),
	AbilityView.StatKind.MANA: Color(0.22, 0.3, 0.7),
	AbilityView.StatKind.TIME: Color(0.32, 0.3, 0.28),
	AbilityView.StatKind.OTHER: Color(0.38, 0.27, 0.16),
}
## Perfil do conjunto na ficha ([JOGO-09]): chave → rótulo.
## ATENÇÃO: chaves de SetProfile em mmo-server/src/items/catalog.ts.
const PROFILE_LABELS: Dictionary[String, String] = {"damage": "attr.damage", "health": "attr.health", "healing": "attr.healing", "cooldown": "attr.cooldown"}
## Nível → texto ("zero" aparece como traço).
const TIER_LABELS: Dictionary[String, String] = {"zero": "detail.tier_zero", "low": "detail.tier_low", "medium": "detail.tier_medium", "high": "detail.tier_high"}
## Nível → cor da etiqueta (mais forte = mais quente).
const TIER_COLORS: Dictionary[String, Color] = {
	"zero": Color(0.3, 0.3, 0.3),
	"low": Color(0.35, 0.42, 0.3),
	"medium": Color(0.55, 0.45, 0.15),
	"high": Color(0.6, 0.22, 0.14),
}
## Tamanho (px) da imagem da habilidade na ficha.
const ABILITY_ICON_PX: float = 84.0

var _item: InventoryState.Item = null
## O vestido no mesmo slot (aviso "troca com"), para refazer a ficha na troca de idioma.
var _replaces: InventoryState.Item = null
var _equipped: bool = false
var _content: VBoxContainer = null
## Linha de baixo (botões ou a pergunta de destruir), trocada sem refazer a ficha.
var _footer: VBoxContainer = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	I18n.changed().connect(func() -> void:
		if _item != null:
			show_item(_item, _equipped, _replaces))


## Mostra o item [param item]. [param equipped] true = está vestido (botão "Tirar"); [param replaces] = o que
## está vestido no mesmo slot (aviso "troca com"), ou null.
func show_item(item: InventoryState.Item, equipped: bool, replaces: InventoryState.Item = null) -> void:
	_item = item
	_equipped = equipped
	_replaces = replaces
	if _content != null:
		_content.queue_free()
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 14)
	add_child(_content)

	_content.add_child(_header(item))
	var scroll: ScrollContainer = ScrollContainer.new()
	# Toque um pouco torto não vira rolagem ([constant PixelMenuPanel.SCROLL_DEADZONE_PX]).
	scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	_content.add_child(scroll)
	if item.basic_attack != null:
		list.add_child(_ability_block(item.basic_attack, I18n.t("detail.basic_attack")))
	for i: int in range(item.abilities.size()):
		list.add_child(_ability_block(item.abilities[i], I18n.t("detail.card_n", {"n": i + 1}) if item.slot == "hand" else I18n.t("detail.card")))

	if not equipped and replaces != null:
		_content.add_child(_label(I18n.t("detail.replaces", {"item": replaces.name}), 20, Color(1, 0.9, 0.7, 0.8)))
	_footer = VBoxContainer.new()
	_footer.add_theme_constant_override("separation", 12)
	_content.add_child(_footer)
	_show_buttons()


## Botões normais: Vestir/Tirar, Destruir e Voltar.
func _show_buttons() -> void:
	_clear_footer()
	if _item.kind == "potion":
		var cards: HBoxContainer = HBoxContainer.new()
		cards.add_theme_constant_override("separation", 16)
		for card: int in range(2):
			var to_card: Button = _button(I18n.t("keys.consumable_%d" % (card + 1)))
			to_card.pressed.connect(func() -> void: consumable_card_requested.emit(_item, card))
			cards.add_child(to_card)
		_footer.add_child(cards)
	if _item.kind == "bag":
		# Sacola de horda: abre fora da arena (dentro da partida o servidor recusa; o botão já sai desligado).
		var open: Button = _button(I18n.t("detail.open_bag"))
		open.disabled = Network.instance != null and Network.instance.is_horde()
		open.pressed.connect(func() -> void: bag_open_requested.emit(_item))
		_footer.add_child(open)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	var action: Button = null
	if _item.is_stackable():
		# Pilha: "Dividir" ao meio (só com 2+ unidades); não se veste.
		if _item.count > 1:
			action = _button(I18n.t("detail.split"))
			action.pressed.connect(func() -> void: split_requested.emit(_item, _item.count / 2))
	else:
		action = _button(I18n.t("detail.unequip") if _equipped else I18n.t("detail.equip"))
		action.pressed.connect(func() -> void: action_pressed.emit(_item, _equipped))
	var destroy: Button = _button(I18n.t("detail.destroy"))
	destroy.add_theme_color_override("font_color", Color(1, 0.45, 0.4))
	destroy.add_theme_color_override("font_hover_color", Color(1, 0.55, 0.5))
	destroy.pressed.connect(_ask_destroy)
	var back: Button = _button(I18n.t("common.back"))
	back.pressed.connect(back_pressed.emit)
	if action != null:
		buttons.add_child(action)
	buttons.add_child(destroy)
	buttons.add_child(back)
	_footer.add_child(buttons)


## Troca os botões pela pergunta "Você deseja destruir X?" com Sim / Não ([JOGO-24]).
func _ask_destroy() -> void:
	_clear_footer()
	var question: Label = _label(I18n.t("detail.destroy_confirm", {"item": _item.display_name()}), 26, Color(1, 0.75, 0.7))
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer.add_child(question)
	if _item.level > 0:
		var warning: Label = _label(I18n.t("detail.destroy_warning", {"level": _item.level}), 20, Color(1, 1, 1, 0.7))
		warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_footer.add_child(warning)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	var yes: Button = _button(I18n.t("common.yes"))
	yes.add_theme_color_override("font_color", Color(1, 0.45, 0.4))
	# Aparece onde estava o "Destruir": o 2º toque de um toque duplo não pode destruir o item para sempre.
	UiFx.hold_off(yes)
	UiFx.guard(yes)
	yes.pressed.connect(func() -> void: destroy_confirmed.emit(_item))
	var no: Button = _button(I18n.t("common.no"))
	no.pressed.connect(_show_buttons)
	buttons.add_child(yes)
	buttons.add_child(no)
	_footer.add_child(buttons)


func _clear_footer() -> void:
	for child: Node in _footer.get_children():
		_footer.remove_child(child)
		child.queue_free()


## Ícone grande + nome, "Conjunto · Slot" na cor do conjunto e a descrição.
func _header(item: InventoryState.Item) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var slot_view: ItemSlot = ItemSlot.new()
	slot_view.custom_minimum_size = Vector2(132, 132)
	slot_view.disabled = true
	slot_view.show_item(item)
	row.add_child(slot_view)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	# Raridade ([JOGO-31]): nome na cor dela e, se não for comum, "Raro"/"Épico"... embaixo.
	texts.add_child(_label(item.display_name(), 34, ItemRarity.color(item.rarity) if not ItemRarity.is_common(item.rarity) else Color.WHITE))
	if not ItemRarity.is_common(item.rarity):
		texts.add_child(_label(ItemRarity.title(item.rarity), 24, ItemRarity.color(item.rarity)))
	if item.is_stackable():
		texts.add_child(_label(I18n.t("detail.stack", {"kind": I18n.t(KIND_LABELS.get(item.kind, "common.item")), "n": item.count, "max": item.max_stack}), 22, Color(0.85, 0.95, 0.75)))
	else:
		texts.add_child(_label("%s · %s" % [I18n.set_name(item.set_name), AbilityView.slot_name(item.slot)], 22, ItemIcons.set_color(item.set_name).lightened(0.25)))
	texts.add_child(_label(item.description, 19, Color(1, 1, 1, 0.75)))
	# Perfil do conjunto (baixo/médio/alto) e vida extra da peça ([JOGO-09]).
	var chips: HFlowContainer = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	for key: String in PROFILE_LABELS:
		if item.profile.has(key):
			var tier: String = item.profile[key]
			chips.add_child(_chip("%s: %s" % [I18n.t(PROFILE_LABELS[key]), I18n.t(TIER_LABELS.get(tier, "detail.tier_zero"))], TIER_COLORS.get(tier, STAT_COLORS[AbilityView.StatKind.OTHER])))
	if item.bonus_hp > 0.0:
		chips.add_child(_chip(I18n.t("detail.bonus_hp", {"n": AbilityView.number(item.bonus_hp)}), STAT_COLORS[AbilityView.StatKind.HEAL]))
	# Atributos de melhoria do ferreiro ([JOGO-16]): "Dano 5 · +5% de dano".
	for id: String in ItemAttributes.IDS:
		if item.attrs.has(id):
			chips.add_child(_chip("%s %d · %s" % [ItemAttributes.title(id), item.attrs[id], ItemAttributes.effect_text(id, item.attrs[id])], ItemAttributes.COLORS[id]))
	if chips.get_child_count() > 0:
		texts.add_child(chips)
	row.add_child(texts)
	return row


## Bloco de uma habilidade: imagem, nome (com [param tag], ex. "Ataque simples"), descrição e as etiquetas.
func _ability_block(ability: AbilityView, tag: String) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	# Não segura o arrasto: rolar a ficha começando em cima de um bloco também funciona.
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	# Fundo pixel art das cartas (variação de tema `PixelCard`, [CLI-07]).
	panel.theme_type_variation = &"PixelCard"
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	var picture: TextureRect = TextureRect.new()
	picture.custom_minimum_size = Vector2(ABILITY_ICON_PX, ABILITY_ICON_PX)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	picture.texture = ItemIcons.ability(ability.id)
	row.add_child(picture)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 6)
	texts.add_child(_label("%s  ·  %s" % [ability.title, tag], 26, Color(1, 0.92, 0.75)))
	if not ability.description.is_empty():
		texts.add_child(_label(ability.description, 19, Color(1, 1, 1, 0.75)))
	var chips: HFlowContainer = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	for stat: Array in ability.stats():
		var text: String = stat[0]
		var kind: AbilityView.StatKind = stat[1]
		chips.add_child(_chip(text, STAT_COLORS[kind]))
	texts.add_child(chips)
	row.add_child(texts)
	return panel


## Etiqueta de cantos retos (combina com o pixel art) com [param text] em fundo [param color].
func _chip(text: String, color: Color) -> Control:
	var label: Label = _label(text, 18, Color.WHITE)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	label.add_theme_stylebox_override("normal", box)
	return label


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.theme_type_variation = &"PixelButton"
	button.custom_minimum_size = Vector2(0, 92)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 32)
	return button
