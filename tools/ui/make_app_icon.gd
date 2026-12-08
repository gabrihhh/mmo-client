extends SceneTree
## Gera o ícone do app ([CLI-06], [CLI-15]) em pixel art, no estilo das peças da HUD ([CLI-08]): escudo vermelho com
## aro dourado e uma espada na frente, com contorno escuro, sobre um quadrado azul-noite de cantos arredondados.
## Desenhado em 32×32 pixels e ampliado sem filtro.
##
## Saídas em `assets/app_icon/`:
## - `app_icon.png` (512 px): ícone completo, com o fundo. É o `application/config/icon` (Windows, Linux, Mac e o ícone
##   antigo do Android).
## - `app_icon_foreground.png` / `app_icon_background.png` (432 px): ícone adaptável do Android (o sistema recorta
##   círculo/gota/quadrado); o emblema fica dentro da área segura (66% do meio).
##
## Rodar: `godot --headless --path . --script res://tools/ui/make_app_icon.gd` e depois importar
## (`godot --path . --headless --editor --quit`).

const OUT_DIR: String = "res://assets/app_icon/"
## Lado do desenho (px do desenho).
const SIDE: int = 32
## Raio dos cantos do fundo (px do desenho).
const CORNER: int = 4

const NAVY_TOP: Color = Color8(44, 58, 102)
const NAVY_BOTTOM: Color = Color8(24, 30, 58)
const OUTLINE: Color = Color8(24, 16, 12)
const GOLD: Color = Color8(246, 196, 82)
const GOLD_DARK: Color = Color8(170, 110, 34)
const RED: Color = Color8(200, 56, 48)
const RED_DARK: Color = Color8(130, 30, 30)
const WHITE: Color = Color8(240, 242, 247)
const SILVER: Color = Color8(150, 160, 180)
const BROWN: Color = Color8(120, 72, 36)
const BROWN_DARK: Color = Color8(74, 42, 18)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var emblem: Image = _outlined(_emblem())
	var background: Image = _background()
	var full: Image = background.duplicate() as Image
	_stamp(full, emblem, Vector2i.ZERO)
	_save(_scaled(full, 16), "app_icon")
	_save_ico(_scaled(full, 8), "app_icon")
	# Adaptável: emblema reduzido para a área segura (o desenho de 32 px no meio de 48 px → 66%).
	var foreground: Image = Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	_stamp(foreground, emblem, Vector2i(8, 8))
	_save(_scaled(foreground, 9), "app_icon_foreground")
	var solid: Image = Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	for y: int in range(48):
		for x: int in range(48):
			solid.set_pixel(x, y, NAVY_TOP.lerp(NAVY_BOTTOM, float(y) / 47.0))
	_save(_scaled(solid, 9), "app_icon_background")
	quit()


## Fundo: quadrado azul-noite (claro em cima, escuro embaixo) com cantos arredondados.
func _background() -> Image:
	var image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			if _inside_rounded(x, y):
				image.set_pixel(x, y, NAVY_TOP.lerp(NAVY_BOTTOM, float(y) / float(SIDE - 1)))
	return image


func _inside_rounded(x: int, y: int) -> bool:
	var cx: float = clampf(float(x), CORNER, SIDE - 1 - CORNER)
	var cy: float = clampf(float(y), CORNER, SIDE - 1 - CORNER)
	return Vector2(x - cx, y - cy).length() <= CORNER + 0.25


## Escudo (linhas 8..28, ponta embaixo) e a espada por cima, em transparente.
func _emblem() -> Image:
	var image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y: int in range(8, 29):
		var half: int = 8 if y <= 20 else 8 - (y - 20)
		var left: int = 16 - half
		var right: int = 15 + half
		for x: int in range(left, right + 1):
			var rim: bool = y == 8 or x == left or x == right or (y > 20 and (x == left + 1 or x == right - 1))
			if rim:
				image.set_pixel(x, y, GOLD if x < 16 else GOLD_DARK)
			else:
				image.set_pixel(x, y, RED if x < 16 else RED_DARK)
	# Lâmina (clara à esquerda, prata à direita), da ponta (linha 2) até a guarda.
	for y: int in range(2, 20):
		image.set_pixel(15, y, WHITE)
		if y > 2:
			image.set_pixel(16, y, SILVER)
	# Guarda dourada (com a sombra embaixo), cabo marrom e pomo.
	for x: int in range(10, 22):
		image.set_pixel(x, 20, GOLD)
		image.set_pixel(x, 21, GOLD_DARK)
	for y: int in range(22, 26):
		image.set_pixel(15, y, BROWN)
		image.set_pixel(16, y, BROWN_DARK)
	for x: int in range(14, 18):
		image.set_pixel(x, 26, GOLD if x < 16 else GOLD_DARK)
	return image


## Contorno escuro: todo pixel vazio encostado num cheio.
func _outlined(image: Image) -> Image:
	var out: Image = image.duplicate() as Image
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.0:
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var n: Vector2i = Vector2i(x, y) + step
				if n.x >= 0 and n.y >= 0 and n.x < image.get_width() and n.y < image.get_height() and image.get_pixelv(n).a > 0.0:
					out.set_pixel(x, y, OUTLINE)
					break
	return out


## Copia os pixels cheios de [param top] para [param base] a partir de [param at].
func _stamp(base: Image, top: Image, at: Vector2i) -> void:
	for y: int in range(top.get_height()):
		for x: int in range(top.get_width()):
			if top.get_pixel(x, y).a > 0.0:
				base.set_pixel(at.x + x, at.y + y, top.get_pixel(x, y))


## Ampliado [param factor]× sem filtro (pixels nítidos).
func _scaled(image: Image, factor: int) -> Image:
	var out: Image = image.duplicate() as Image
	out.resize(image.get_width() * factor, image.get_height() * factor, Image.INTERPOLATE_NEAREST)
	return out


## `.ico` do Windows (atalho na Área de Trabalho, [CLI-15]): um ícone só, de 256 px, com o PNG dentro (o formato
## aceita PNG desde o Windows Vista).
func _save_ico(image: Image, file_name: String) -> void:
	var png: PackedByteArray = image.save_png_to_buffer()
	var ico: PackedByteArray = PackedByteArray()
	ico.resize(22)
	ico.encode_u16(0, 0)   # reservado
	ico.encode_u16(2, 1)   # tipo: ícone
	ico.encode_u16(4, 1)   # quantos ícones
	ico.encode_u8(6, 0)    # largura (0 = 256)
	ico.encode_u8(7, 0)    # altura (0 = 256)
	ico.encode_u8(8, 0)    # cores da paleta
	ico.encode_u8(9, 0)    # reservado
	ico.encode_u16(10, 1)  # planos
	ico.encode_u16(12, 32) # bits por pixel
	ico.encode_u32(14, png.size())
	ico.encode_u32(18, 22) # onde começa a imagem
	ico.append_array(png)
	var path: String = OUT_DIR + file_name + ".ico"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("falhou salvar %s" % path)
		return
	file.store_buffer(ico)
	file.close()
	print("ícone: %s" % path)


func _save(image: Image, file_name: String) -> void:
	var path: String = OUT_DIR + file_name + ".png"
	var error: Error = image.save_png(path)
	if error != OK:
		push_error("falhou salvar %s: %s" % [path, error_string(error)])
	else:
		print("ícone: %s" % path)
