extends SceneTree
## Gera `assets/ui/pixel/icon_check.png` (12×12, o "certo" verde da tela de troca [SOC-05]) no estilo do `icon_close.png`
## (mesmo contorno escuro). Rodar da pasta mmo-client:
##   godot --headless --path . --script res://tools/placeholders/make_check_icon.gd

const FILL: Array[Vector2i] = [
	Vector2i(9, 3), Vector2i(10, 3), Vector2i(8, 4), Vector2i(9, 4), Vector2i(7, 5), Vector2i(8, 5), Vector2i(2, 5), Vector2i(3, 5),
	Vector2i(6, 6), Vector2i(7, 6), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 7), Vector2i(6, 7), Vector2i(4, 7), Vector2i(5, 7),
	Vector2i(4, 8), Vector2i(5, 8),
]
const GREEN: Color = Color(0.3, 0.8, 0.35)


func _init() -> void:
	var outline: Color = (load("res://assets/ui/pixel/icon_close.png") as Texture2D).get_image().get_pixel(0, 1)
	var image: Image = Image.create(12, 12, false, Image.FORMAT_RGBA8)
	for cell: Vector2i in FILL:
		image.set_pixelv(cell, GREEN)
	for cell: Vector2i in FILL:
		for dx: int in [-1, 0, 1]:
			for dy: int in [-1, 0, 1]:
				var near: Vector2i = cell + Vector2i(dx, dy)
				if near.x >= 0 and near.y >= 0 and near.x < 12 and near.y < 12 and not FILL.has(near):
					image.set_pixelv(near, outline)
	image.save_png("res://assets/ui/pixel/icon_check.png")
	quit()
