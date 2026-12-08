extends SceneTree
## Gera o cursor do mouse do PC ([CLI-15]) em pixel art, no estilo da HUD ([CLI-08]): seta dourada com contorno escuro
## e brilho claro na borda de cima. Desenhado em 12×17 pixels e ampliado [constant SCALE]× sem filtro.
##
## Saídas em `assets/ui/pixel/`:
## - `cursor.png`: seta normal.
## - `cursor_pressed.png`: botão do mouse apertado — a mesma seta em laranja (mais escura).
## A ponta da seta é o pixel (0, 0) da imagem (o ponto do clique). Quem usa: [CursorSkin].
##
## Rodar: `godot --headless --path . --script res://tools/ui/make_cursor.gd` e depois importar
## (`godot --path . --headless --editor --quit`).

const OUT_DIR: String = "res://assets/ui/pixel/"
## Ampliação do desenho (px da tela por pixel do desenho).
const SCALE: int = 2

const OUTLINE: Color = Color8(24, 16, 12)
const GOLD: Color = Color8(246, 196, 82)
const GOLD_LIGHT: Color = Color8(255, 236, 170)
const ORANGE: Color = Color8(214, 132, 40)
const ORANGE_LIGHT: Color = Color8(246, 186, 92)

## Desenho da seta: O = contorno, W = miolo, L = brilho, . = transparente.
const ARROW: Array[String] = [
	"O...........",
	"OO..........",
	"OLO.........",
	"OLWO........",
	"OLWWO.......",
	"OLWWWO......",
	"OLWWWWO.....",
	"OLWWWWWO....",
	"OLWWWWWWO...",
	"OLWWWWWWWO..",
	"OLWWWWOOOOO.",
	"OLWOWWO.....",
	"OLO.OWWO....",
	"OO..OWWO....",
	"O....OWWO...",
	".....OWWO...",
	"......OO....",
]


func _initialize() -> void:
	_save(_draw(GOLD, GOLD_LIGHT), "cursor.png")
	_save(_draw(ORANGE, ORANGE_LIGHT), "cursor_pressed.png")
	quit()


## Seta com miolo [param fill] e brilho [param light].
func _draw(fill: Color, light: Color) -> Image:
	var height: int = ARROW.size()
	var width: int = ARROW[0].length()
	var image: Image = Image.create_empty(width * SCALE, height * SCALE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y: int in range(height):
		var row: String = ARROW[y]
		for x: int in range(width):
			var color: Color = Color(0, 0, 0, 0)
			match row[x]:
				"O":
					color = OUTLINE
				"W":
					color = fill
				"L":
					color = light
			if color.a > 0.0:
				image.fill_rect(Rect2i(x * SCALE, y * SCALE, SCALE, SCALE), color)
	return image


func _save(image: Image, file_name: String) -> void:
	var path: String = OUT_DIR + file_name
	var error: Error = image.save_png(path)
	print("%s: %s" % [path, error_string(error)])
