extends SceneTree
## Gera o ícone do atlas (globo sobre suporte, 16x16 pixel art) em assets/ui/pixel/icon_atlas.png ([CLI-11]).
## Rodar da pasta mmo-client: godot --headless --path . --script res://tools/placeholders/make_icon_atlas.gd

const OUTPUT: String = "res://assets/ui/pixel/icon_atlas.png"
## Cada letra = uma cor ('.' = transparente).
const ROWS: Array[String] = [
	"................",
	".....oooooo.....",
	"...ooBBBGBBoo...",
	"..oBBGGBBBBBBo..",
	"..oBGGGBBBGGBo..",
	".oBBGGBBBBGGGBo.",
	".oBBBBBBBBBGGBo.",
	".oBBBGGGBBBBBBo.",
	".oBBGGGGGBBBBBo.",
	".oBBBGGGBBBBGBo.",
	"..oBBBBBBBBGGo..",
	"..oBBBBBBBBBBo..",
	"...ooBBBBBBoo...",
	".....oooooo.....",
	"....wwwwwwww....",
	"...wwwwwwwwww...",
]
const PALETTE: Dictionary[String, Color] = {
	"o": Color8(24, 16, 12),
	"B": Color8(70, 140, 210),
	"G": Color8(110, 190, 90),
	"w": Color8(150, 100, 55),
}


func _init() -> void:
	var image: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y: int in range(16):
		for x: int in range(16):
			var key: String = ROWS[y][x]
			if PALETTE.has(key):
				image.set_pixel(x, y, PALETTE[key])
	var error: int = image.save_png(OUTPUT)
	print("icon_atlas: ", "ok" if error == OK else "erro %d" % error)
	quit()
