extends SceneTree
## Desenha os ícones (pixel art 48×48) dos itens empilháveis da alquimia ([JOGO-34]): areia, vidro, cogumelo
## vermelho, cogumelo azul, poção de vida, poção de mana e os rubis ([JOGO-39]: fragmento, vermelho, azul, amarelo, branco). Cada um é um mapa de letras 16×16 (uma letra = uma cor de
## [constant PALETTE]) com contorno escuro automático, aumentado 3× sem filtro. Saída: `assets/icons/items/<itemId>.png`
## (lidos por [ItemIcons]).
##
## Uso: godot --headless --path . --script res://tools/icons/make_stackable_icons.gd
## Os outros ícones de item vieram do Meshy + pixelate.py ([MESHY-07]); estes são desenhados à mão aqui (o Meshy não é
## necessário para formas simples). ATENÇÃO: ids de mmo-server/src/items/stackables.ts.

## Pasta de saída.
const OUT_DIR: String = "res://assets/icons/items/"
## Aumento (16 px → 48 px).
const SCALE: int = 3

## Cores (claro / meio / escuro de cada material).
const PALETTE: Dictionary[String, Color] = {
	"k": Color8(24, 16, 12),
	# Areia.
	"a": Color8(246, 230, 180),
	"A": Color8(226, 201, 138),
	"d": Color8(196, 168, 104),
	# Vidro (frasco vazio): azul-esverdeado claro e o reflexo.
	"g": Color8(196, 236, 240),
	"G": Color8(132, 196, 210),
	"h": Color8(250, 255, 255),
	# Rolha.
	"b": Color8(150, 98, 56),
	"B": Color8(98, 62, 34),
	# Cogumelo: cabo creme e pintas brancas.
	"m": Color8(244, 236, 214),
	"M": Color8(204, 190, 158),
	"w": Color8(252, 248, 240),
	# Vermelho (vida) e azul (mana).
	"r": Color8(236, 74, 62),
	"R": Color8(170, 34, 28),
	"o": Color8(255, 150, 130),
	"u": Color8(80, 140, 250),
	"U": Color8(30, 70, 170),
	"c": Color8(160, 205, 255),
	# Rubi amarelo (claro / escuro / brilho) e rubi branco (claro / escuro).
	"e": Color8(255, 214, 72),
	"E": Color8(196, 140, 16),
	"f": Color8(255, 244, 176),
	"V": Color8(160, 168, 200),
}

## Montinho de areia com uma conchinha.
const SAND: Array[String] = [
	"................",
	"................",
	"................",
	"................",
	"................",
	"................",
	"......aaa.......",
	"....aaaaAaa.....",
	"...aaaAAAAAa....",
	"..aaAAAAAAAAA...",
	"..aAAAAdAAAAAA..",
	".aAAAdAAAAAdAAA.",
	".AAAAAAAAAAAAwA.",
	".dAAAdAAAAdAwwd.",
	"..ddddddddddddd.",
	"................",
]

## Frasco de vidro vazio com rolha.
const GLASS: Array[String] = [
	"................",
	"................",
	"......bbbb......",
	"......BBBB......",
	".......gg.......",
	".......hG.......",
	"......ghgG......",
	"....gghggggg....",
	"...ghhggggggG...",
	"...hgggggggGG...",
	"..ghggggggggGG..",
	"..ghggggggggGG..",
	"..gggggggggGGG..",
	"...GgggggggGG...",
	"....GGGGGGGG....",
	"................",
]

## Cogumelo (o chapéu usa "X"/"Y" trocados pela cor de cada um em [method _mushroom]).
const MUSHROOM: Array[String] = [
	"................",
	"................",
	"......XXXX......",
	"....XXwXXXXX....",
	"...XXXXXXwwXX...",
	"..XwwXXXXXXXXX..",
	"..XXXXXwXXXXwX..",
	".XXXXXXXXXXXXXX.",
	".YYYYYYYYYYYYYY.",
	"......mmmM......",
	"......mmmM......",
	"......mmmM......",
	".....mmmmMM.....",
	".....MMMMMM.....",
	"................",
	"................",
]

## Poção: frasco com líquido ("X" claro, "Y" escuro, "Z" brilho) e rolha.
const POTION: Array[String] = [
	"................",
	"................",
	"......bbbb......",
	"......BBBB......",
	".......gg.......",
	".......hG.......",
	"......ghgG......",
	"....gghggggg....",
	"...ghXXXXXXXG...",
	"...hXZXXXXXYG...",
	"..ghZXXXXXXXYG..",
	"..gXXXXXXXXXYG..",
	"..gXXXXXXXXYYG..",
	"...GYXXXXXYYG...",
	"....GGGGGGGG....",
	"................",
]

## Rubi lapidado ("X" claro, "Y" escuro, "Z" brilho).
const RUBY: Array[String] = [
	"................",
	"................",
	"................",
	"....XXXXXXXX....",
	"...XZZXXXXXXY...",
	"..XZXXXXXXXXXY..",
	"..XXXXXXXXXXYY..",
	"...XXXXXXXXYY...",
	"....XXXXXXYY....",
	".....XXXXYY.....",
	"......XXYY......",
	".......YY.......",
	"................",
	"................",
	"................",
	"................",
]

## Sacola de horda ([JOGO-42]): saco de couro amarrado com um laço dourado e a marca da Horda.
const HORDE_BAG: Array[String] = [
	"................",
	"................",
	"...bb.bbbb.bb...",
	"....bbbbbbbb....",
	".....BeeeeB.....",
	"......bbbb......",
	"....bbbbbbbb....",
	"...bbfbbbbbbB...",
	"..bbfbbbbbbbbB..",
	"..bbbbbeEebbbB..",
	"..bbbbbEeEbbbB..",
	"..bbbbbbbbbbBB..",
	"...bbbbbbbbBB...",
	"....BBBBBBBB....",
	"................",
	"................",
]

## Fragmento de rubi (pedacinho de pedra).
const FRAGMENT: Array[String] = [
	"................",
	"................",
	"................",
	"................",
	"................",
	"................",
	".......XX.......",
	"......XZXX......",
	".....XZXXXY.....",
	".....XXXXXY.....",
	"......XXYY......",
	".......YY.......",
	"................",
	"................",
	"................",
	"................",
]


func _init() -> void:
	_save(_icon(SAND, {}), "sand")
	_save(_icon(GLASS, {}), "glass")
	_save(_icon(MUSHROOM, {"X": "r", "Y": "R"}), "red_mushroom")
	_save(_icon(MUSHROOM, {"X": "u", "Y": "U"}), "blue_mushroom")
	_save(_icon(POTION, {"X": "r", "Y": "R", "Z": "o"}), "health_potion")
	_save(_icon(POTION, {"X": "u", "Y": "U", "Z": "c"}), "mana_potion")
	_save(_icon(FRAGMENT, {"X": "r", "Y": "R", "Z": "o"}), "ruby_fragment")
	_save(_icon(RUBY, {"X": "r", "Y": "R", "Z": "o"}), "ruby_red")
	_save(_icon(RUBY, {"X": "u", "Y": "U", "Z": "c"}), "ruby_blue")
	_save(_icon(RUBY, {"X": "e", "Y": "E", "Z": "f"}), "ruby_yellow")
	_save(_icon(RUBY, {"X": "w", "Y": "V", "Z": "h"}), "ruby_white")
	# Uma imagem só para toda Sacola de horda (`horde_bag_<N>`): [ItemIcons] usa esta para qualquer N.
	_save(_icon(HORDE_BAG, {}), "horde_bag")
	print("ícones da alquimia: ok -> ", OUT_DIR)
	quit()


## Mapa [param rows] com as letras trocadas por [param swap], contorno e aumento.
func _icon(rows: Array[String], swap: Dictionary) -> Image:
	var image: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y: int in range(rows.size()):
		for x: int in range(rows[y].length()):
			var key: String = rows[y][x]
			if swap.has(key):
				key = swap[key]
			if PALETTE.has(key):
				image.set_pixel(x, y, PALETTE[key])
	image = _outlined(image)
	image.resize(16 * SCALE, 16 * SCALE, Image.INTERPOLATE_NEAREST)
	return image


## Contorno escuro automático: pixel vazio com vizinho cheio (4 direções) vira "k".
func _outlined(image: Image) -> Image:
	var out: Image = image.duplicate() as Image
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = Vector2i(x, y) + step
				if n.x >= 0 and n.y >= 0 and n.x < 16 and n.y < 16 and image.get_pixelv(n).a > 0.0:
					out.set_pixel(x, y, PALETTE["k"])
					break
	return out


func _save(image: Image, item_id: String) -> void:
	var path: String = OUT_DIR + item_id + ".png"
	var error: Error = image.save_png(path)
	if error != OK:
		push_error("falhou salvar %s: %s" % [path, error_string(error)])
