class_name AlchemyPanel
extends PanelContainer
## Tela da **Bancada de alquimia** ([JOGO-34]), em tela inteira (`FullScreenPanel`, [CLI-07]), feita por código. Abre
## pelo botão "Alquimia" que aparece perto da bancada no lobby ([Hud], [CRIA-09]).
##
## ```
## ┌──── Bancada de alquimia ──── [X]┐
## │ Cogumelo + vidro = poção. O vidro │
## │ sai da Fornalha do Ferreiro.      │
## │ [Poção de vida]  [−] 1 [+] [Fazer]│  receitas ([CraftView])
## │ [Poção de mana]  [−] 1 [+] [Fazer]│
## │ Pronto! +3 Poção de vida          │  resultado
## │ [Voltar]                          │
## └───────────────────────────────────┘
## ```

## Apertou "Fazer" numa receita.
signal craft_requested(recipe: String, times: int)
## Apertou X ou Voltar.
signal close_pressed

const SUCCESS_COLOR: Color = Color(0.5, 1.0, 0.5)
const FAIL_COLOR: Color = Color(1.0, 0.45, 0.4)

var _craft: CraftView = null
var _result_label: Label = null
## Guardados até a tela ficar pronta (o Hud pode mandar antes do _ready).
var _recipes: Array[CraftRecipe] = []
var _inventory: InventoryState = null


func _init() -> void:
	theme_type_variation = &"FullScreenPanel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var header: Control = Control.new()
	header.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	column.add_child(header)
	var title: Label = Label.new()
	title.text = "Bancada de alquimia"
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var close: Button = PixelMenuPanel.make_close_button()
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left = -PixelMenuPanel.TOUCH_MIN_PX
	close.offset_bottom = PixelMenuPanel.TOUCH_MIN_PX
	close.pressed.connect(close_pressed.emit)
	header.add_child(close)
	var hint: Label = PixelMenuPanel.make_label("Cogumelo + vidro = poção. Cogumelos crescem pelo mapa 0-40; o vidro sai da Fornalha do Ferreiro (2 areia da praia).", Color(1, 1, 1, 0.7))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 22)
	column.add_child(hint)
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_craft = CraftView.new()
	_craft.station = "alchemy"
	_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft.craft_requested.connect(func(recipe: String, times: int) -> void:
		_result_label.text = ""
		craft_requested.emit(recipe, times))
	scroll.add_child(_craft)
	_result_label = PixelMenuPanel.make_label("", SUCCESS_COLOR)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.add_theme_font_size_override("font_size", 26)
	column.add_child(_result_label)
	var back: Button = PixelMenuPanel.make_button("Voltar")
	back.custom_minimum_size = Vector2(0.0, 88.0)
	back.pressed.connect(close_pressed.emit)
	column.add_child(back)
	_craft.set_recipes(_recipes)
	_craft.show_inventory(_inventory)


## Receitas do welcome.
func set_recipes(recipes: Array[CraftRecipe]) -> void:
	_recipes = recipes
	if _craft != null:
		_craft.set_recipes(recipes)


## Inventário novo: atualiza o que dá para fazer.
func show_inventory(inventory: InventoryState) -> void:
	_inventory = inventory
	if _craft != null:
		_craft.show_inventory(inventory)


## Craft feito ([signal Network.craft_result]).
func show_result(item_name: String, made: int) -> void:
	if _result_label == null:
		return
	_result_label.text = "Pronto! +%d %s" % [made, item_name]
	_result_label.add_theme_color_override("font_color", SUCCESS_COLOR)


## Recusa do servidor (longe, faltou material).
func show_notice(text: String) -> void:
	if _result_label == null:
		return
	_craft.stop_waiting()
	_result_label.text = text
	_result_label.add_theme_color_override("font_color", FAIL_COLOR)
