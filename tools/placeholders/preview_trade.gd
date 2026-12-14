extends SceneTree
## Foto de conferência da tela de troca ([SOC-05]) sem servidor: o [TradePanel] de verdade com uma oferta de exemplo.
## Rodar da pasta mmo-client (precisa de tela, não roda com --headless):
##   godot --path . --resolution 720x1280 --script res://tools/placeholders/preview_trade.gd -- saida.png [bolsa]
## `bolsa` = com a mochila aberta.

var _frames: int = 0
var _output: String = ""
var _panel: TradePanel = null


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_build()
	if _frames < 12:
		return false
	get_root().get_texture().get_image().save_png(_output)
	print("prévia: %s" % _output)
	return true


func _build() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_output = args[0] if args.size() > 0 else "user://preview_trade.png"
	var holder: Control = Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_root().add_child(holder)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.1, 0.12, 0.16)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(back)
	_panel = TradePanel.new()
	holder.add_child(_panel)
	_panel.visible = true
	var bag: Array = []
	for i: int in 7:
		bag.append({"uid": "b%d" % i, "itemId": "wooden_sword", "name": "Espada %d" % i, "slot": "weapon", "kind": "equipment"})
	_panel.show_inventory(InventoryState.from_dict({"bag": bag}))
	_panel.set_gold(1500)
	var mine: Array = [{"uid": "m1", "itemId": "wooden_sword", "name": "Espada de Madeira", "slot": "weapon", "kind": "equipment"}]
	var theirs: Array = [{"uid": "t1", "itemId": "wooden_sword", "name": "Espada Longa", "slot": "weapon", "kind": "equipment", "level": 3}]
	_panel.show_state(TradeState.from_dict({"partnerId": "b", "partnerName": "Fulano", "mine": {"items": mine, "gold": 200}, "theirs": {"items": theirs, "gold": 350}, "myConfirmed": false, "theirConfirmed": true, "confirmIn": 0.0}))
	if args.size() > 1 and args[1] == "bolsa":
		_panel._set_picker_visible(true)
