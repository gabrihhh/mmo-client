class_name WardrobeView
extends VBoxContainer
## Guarda-roupa ([JOGO-37]): a aba **Visual** do Inventário. O próprio personagem em 3D girando ([CharacterPreview];
## arrastar gira) e, embaixo, o que escolher:
## - por conjunto (Cavaleiro, Assassino, Atirador, Curandeiro, Mago): a skin do conjunto e a da arma ("Padrão" + as
##   que tem);
## - a aura e o rastro ("Nenhum" + os que tem).
## O que não tem aparece com o selo "na Loja" e leva ao item na Loja ([signal shop_requested]). Escolher manda o pedido
## ao servidor ([signal wardrobe_set_requested]); quem confere posse, conjunto e "Em combate" é o servidor. A skin do
## conjunto só aparece no jogo com cabeça, peito e pés do conjunto vestidos (regra do servidor; a dica avisa).
## No Coliseu vale o visual da entrada na fila; mudar aqui vale na próxima partida.

## Escolheu [param cosmetic_id] ("" = Padrão/Nenhum) para [param kind] ("set", "weapon", "aura", "trail") no conjunto
## [param set_name] ("" em aura/rastro).
signal wardrobe_set_requested(kind: String, set_name: String, cosmetic_id: String)
## Tocou num visual que não tem: abrir o produto [param product_id] na Loja.
signal shop_requested(product_id: String)

## Os conjuntos, na ordem da tela. ATENÇÃO: COSMETIC_SETS em mmo-server/src/premium/cosmetics.ts.
const SETS: Array[String] = ["Cavaleiro", "Assassino", "Atirador", "Curandeiro", "Mago"]
## Altura (px) do personagem 3D.
const PREVIEW_HEIGHT_PX: float = 420.0
const DIM_COLOR: Color = Color(1, 1, 1, 0.7)
const NAME_COLOR: Color = Color(1.0, 0.84, 0.3)

var _preview: CharacterPreview = null
var _hint: Label = null
var _options: VBoxContainer = null
var _premium: PremiumState = null
## O jogador mostrado (para refazer a tela na troca de idioma).
var _me: PlayerState = null


func _init() -> void:
	I18n.changed().connect(func() -> void:
		if _premium != null:
			show_state(_premium, _me))
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview = CharacterPreview.new()
	_preview.name = "WardrobePreview"
	_preview.custom_minimum_size = Vector2(0.0, PREVIEW_HEIGHT_PX)
	add_child(_preview)
	_hint = PixelMenuPanel.make_label(I18n.t("wardrobe.hint"), DIM_COLOR)
	I18n.bind(_hint, "wardrobe.hint")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	add_child(scroll)
	_options = VBoxContainer.new()
	_options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_options.add_theme_constant_override("separation", 10)
	scroll.add_child(_options)


## Mostra o Guarda-roupa de [param premium] com o personagem [param me] (o jogador local; null = ainda não entrou).
func show_state(premium: PremiumState, me: PlayerState) -> void:
	_premium = premium
	_me = me
	if me != null:
		_preview.show_state(me)
	for child: Node in _options.get_children():
		child.queue_free()
	if premium == null:
		_options.add_child(SkeletonLoader.new(SkeletonLoader.Layout.LIST, 3))
		return
	if premium.guest:
		_options.add_child(PixelMenuPanel.make_empty_state(I18n.t("wardrobe.guest"), "icon_armor"))
		return
	var any: bool = false
	for set_name: String in SETS:
		var skins: Array[PremiumState.Product] = _cosmetic_products("set", set_name)
		var weapons: Array[PremiumState.Product] = _cosmetic_products("weapon", set_name)
		if skins.is_empty() and weapons.is_empty():
			continue
		any = true
		_options.add_child(PixelMenuPanel.make_section(set_name))
		if not skins.is_empty():
			_add_row(I18n.t("wardrobe.set_row", {"set": I18n.set_name(set_name)}), "set", set_name, skins, String(premium.wardrobe_sets.get(set_name, "")), I18n.t("wardrobe.default"))
		if not weapons.is_empty():
			_add_row(I18n.t("wardrobe.weapon_row", {"set": I18n.set_name(set_name)}), "weapon", set_name, weapons, String(premium.wardrobe_weapons.get(set_name, "")), I18n.t("wardrobe.default"))
	var auras: Array[PremiumState.Product] = _cosmetic_products("aura", "")
	if not auras.is_empty():
		any = true
		_options.add_child(PixelMenuPanel.make_section(I18n.t("wardrobe.aura")))
		_add_row("", "aura", "", auras, premium.wardrobe_aura, I18n.t("wardrobe.none_f"))
	var trails: Array[PremiumState.Product] = _cosmetic_products("trail", "")
	if not trails.is_empty():
		any = true
		_options.add_child(PixelMenuPanel.make_section(I18n.t("wardrobe.trail")))
		_add_row("", "trail", "", trails, premium.wardrobe_trail, I18n.t("wardrobe.none_m"))
	if not any:
		_options.add_child(PixelMenuPanel.make_empty_state(I18n.t("wardrobe.coming_soon"), "icon_armor"))


## Produtos da Loja do tipo [param kind] (e do conjunto [param set_name], nas skins).
func _cosmetic_products(kind: String, set_name: String) -> Array[PremiumState.Product]:
	var found: Array[PremiumState.Product] = []
	for product: PremiumState.Product in _premium.products:
		if product.cosmetic_kind == kind and (set_name.is_empty() or product.set_name == set_name):
			found.append(product)
	return found


## Uma linha de escolhas: [param none_text] (Padrão/Nenhum) + cada produto; o escolhido marcado ([param chosen]);
## o que não tem leva à Loja.
func _add_row(label: String, kind: String, set_name: String, products: Array[PremiumState.Product], chosen: String, none_text: String) -> void:
	if not label.is_empty():
		_options.add_child(PixelMenuPanel.make_label(label, NAME_COLOR))
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_options.add_child(row)
	var none: Button = PixelMenuPanel.make_tab(none_text)
	none.name = "Choice_%s_%s_none" % [kind, set_name]
	PixelMenuPanel.mark_tab(none, chosen.is_empty())
	none.pressed.connect(wardrobe_set_requested.emit.bind(kind, set_name, ""))
	row.add_child(none)
	for product: PremiumState.Product in products:
		var owned: bool = _premium.owns(product.cosmetic_id)
		var button: Button = PixelMenuPanel.make_tab(product.name if owned else I18n.t("wardrobe.in_shop", {"item": product.name}))
		button.name = "Choice_%s" % product.cosmetic_id
		if owned:
			PixelMenuPanel.mark_tab(button, chosen == product.cosmetic_id)
			button.pressed.connect(wardrobe_set_requested.emit.bind(kind, set_name, product.cosmetic_id))
		else:
			PixelMenuPanel.set_icon(button, "icon_diamond", 32)
			PixelMenuPanel.mark_tab(button, false)
			button.pressed.connect(shop_requested.emit.bind(product.id))
		row.add_child(button)
