class_name CraftView
extends VBoxContainer
## Receitas de uma estação ([JOGO-34]): a aba **Fornalha** do Ferreiro ([BlacksmithPanel]) e a **Bancada de alquimia**
## ([AlchemyPanel]). Uma linha por receita:
##
## ```
## [ícone] Vidro                       2 Areia → 1 Vidro · você tem 7 Areia
##         [−]  3  [+]  [Máx]  [ Fazer 3 ]
## ```
## A quantidade começa em 1 (ou 0 sem materiais); "Máx" usa tudo o que dá. O cliente só limita a tela: quem confere
## materiais, espaço e distância é o servidor (resposta = inventory novo + [signal Network.craft_result]). Sem custo em
## moedas: sai na hora.

## Apertou "Fazer": [param times] vezes a receita [param recipe].
signal craft_requested(recipe: String, times: int)

## Lado (px) do ícone do que sai.
const ICON_PX: float = 104.0
## Lado (px) dos botões −/+.
const STEP_PX: float = 88.0
const DIM: Color = Color(1, 1, 1, 0.7)
const MISSING: Color = Color(1.0, 0.55, 0.45)

## Estação desta tela: "furnace" ou "alchemy" ([member CraftRecipe.station]).
var station: String = ""
var _recipes: Array[CraftRecipe] = []
var _inventory: InventoryState = null
## Quantidade escolhida por receita (id → vezes).
var _times: Dictionary[String, int] = {}
## Esperando a resposta de um "Fazer" (botões desligados, evita toque duplo).
var _waiting: bool = false


func _init() -> void:
	add_theme_constant_override("separation", 14)


## Receitas do welcome ([member Network.recipes]): mostra só as desta [member station].
func set_recipes(recipes: Array[CraftRecipe]) -> void:
	_recipes.clear()
	for recipe: CraftRecipe in recipes:
		if recipe.station == station:
			_recipes.append(recipe)
	_rebuild()


## Inventário novo (craft feito, coleta, troca): refaz as quantidades.
func show_inventory(inventory: InventoryState) -> void:
	_inventory = inventory
	_waiting = false
	_rebuild()


## Recusa do servidor (longe, faltou material): libera os botões.
func stop_waiting() -> void:
	_waiting = false
	_rebuild()


func _rebuild() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if _recipes.is_empty():
		add_child(PixelMenuPanel.make_empty_state(I18n.t("craft.no_recipes")))
		return
	for recipe: CraftRecipe in _recipes:
		add_child(_recipe_row(recipe))


func _recipe_row(recipe: CraftRecipe) -> Control:
	var can: int = recipe.max_times(_inventory)
	var times: int = clampi(_times.get(recipe.id, 1), 0 if can == 0 else 1, maxi(can, 0))
	_times[recipe.id] = times
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"PixelPanel"
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	var icon: ItemSlot = ItemSlot.new()
	icon.custom_minimum_size = Vector2(ICON_PX, ICON_PX)
	icon.disabled = true
	icon.show_item(_output_item(recipe))
	top.add_child(icon)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_child(_label(I18n.item_name(recipe.output, recipe.output_name), 30, Color.WHITE))
	texts.add_child(_label("%s → %d %s" % [recipe.ingredients_text(), recipe.amount, I18n.item_name(recipe.output, recipe.output_name)], 20, DIM))
	texts.add_child(_label(_have_text(recipe), 20, DIM if can > 0 else MISSING))
	top.add_child(texts)
	box.add_child(top)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var minus: Button = _step_button("−")
	minus.disabled = _waiting or times <= 1
	minus.pressed.connect(_change.bind(recipe.id, times - 1))
	row.add_child(minus)
	var amount: Label = _label(str(times), 32, Color.WHITE)
	amount.custom_minimum_size = Vector2(70.0, 0.0)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(amount)
	var plus: Button = _step_button("+")
	plus.disabled = _waiting or times >= can
	plus.pressed.connect(_change.bind(recipe.id, times + 1))
	row.add_child(plus)
	var most: Button = PixelMenuPanel.make_button(I18n.t("colosseum.max"))
	most.custom_minimum_size = Vector2(120.0, STEP_PX)
	most.disabled = _waiting or can <= 1 or times == can
	most.pressed.connect(_change.bind(recipe.id, can))
	row.add_child(most)
	var make: Button = PixelMenuPanel.make_button(I18n.t("craft.make", {"n": times}) if times > 0 else I18n.t("craft.missing"))
	make.custom_minimum_size = Vector2(0.0, STEP_PX)
	make.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	make.disabled = _waiting or times <= 0
	UiFx.guard(make)
	make.pressed.connect(_on_make.bind(recipe.id))
	row.add_child(make)
	box.add_child(row)
	return panel


## "Você tem 7 Areia" (ou "Você tem 2 Cogumelo vermelho · 0 Vidro").
func _have_text(recipe: CraftRecipe) -> String:
	var parts: Array[String] = []
	for item_id: String in recipe.ingredient_ids:
		var have: int = _inventory.count_of(item_id) if _inventory != null else 0
		parts.append("%d %s" % [have, I18n.item_name(item_id, recipe.ingredient_names[item_id])])
	return I18n.t("craft.you_have", {"list": " · ".join(parts)})


## Item de mentira para o ícone do que sai (empilhável, sem quantidade).
func _output_item(recipe: CraftRecipe) -> InventoryState.Item:
	var item: InventoryState.Item = InventoryState.Item.new()
	item.item_id = recipe.output
	item.name = recipe.output_name
	item.kind = "potion" if recipe.station == "alchemy" else "material"
	return item


func _change(recipe_id: String, times: int) -> void:
	_times[recipe_id] = times
	_rebuild()


func _on_make(recipe_id: String) -> void:
	var times: int = _times.get(recipe_id, 0)
	if times <= 0 or _waiting:
		return
	_waiting = true
	_rebuild()
	craft_requested.emit(recipe_id, times)


func _step_button(text: String) -> Button:
	var button: Button = PixelMenuPanel.make_button(text)
	button.custom_minimum_size = Vector2(STEP_PX, STEP_PX)
	button.add_theme_font_size_override("font_size", 40)
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
