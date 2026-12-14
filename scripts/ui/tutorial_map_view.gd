class_name TutorialMapView
extends Control
## Pedaço do mapa 2D da Campina dos Novatos (o mesmo do Menu → Mapa, [ZoneMap]) usado como figura nas dicas do tutorial
## ([JOGO-40], [TutorialDialog]): a imagem do mapa de verdade com marcadores desenhados por cima, para o jogador reconhecer
## o que verá no mapa. Só desenha (não pega toque). O que aparece depende do [enum Mode].

## O que o mapa de exemplo destaca.
enum Mode {
	## Monstros soltos (pontos vermelhos com anel), sem acampamentos.
	SOLO,
	## Acampamentos (círculos com o número de monstros: pequeno 4, médio 8, grande 15).
	CAMPS,
	## Um acampamento médio de perto, com o baú aberto no centro (todos os monstros mortos).
	CHEST,
	## Soltos em verde (vá nestes) e acampamentos em vermelho riscados (deixe para depois).
	CHOICE,
}

## Monstros soltos da Campina (x, z em m). ATENÇÃO: = `SIDE_WANDERERS` em `world.ts` do servidor (a Campina é o lado sul, sem giro).
const WANDERERS: Array[Vector2] = [
	Vector2(-22.0, -55.0), Vector2(22.0, -55.0), Vector2(-64.0, -38.0), Vector2(64.0, -38.0), Vector2(-34.0, 2.0),
	Vector2(34.0, 2.0), Vector2(-64.0, 8.0), Vector2(64.0, 8.0), Vector2(-26.0, 54.0), Vector2(26.0, 54.0),
]
## Monstros por acampamento pequeno/médio/grande. ATENÇÃO: = `CAMP_MONSTERS` em `world.ts` (grande: 15 + o chefe).
const CAMP_COUNTS: Array[int] = [4, 8, 15]
## Acampamento com raio de chão menor que estes valores (m) é pequeno / médio; o resto é grande ([ZoneInfo.Fire]).
const SMALL_BELOW: float = 9.0
const MEDIUM_BELOW: float = 12.0
## Campo de visão do modo [constant Mode.CHEST]: lado (m) do pedaço do mapa e o acampamento médio mostrado (x, z em m).
const CHEST_VIEW_SIDE: float = 44.0
const CHEST_CAMP: Vector2 = Vector2(-48.0, 28.0)

const COLOR_MONSTER: Color = Color(0.92, 0.25, 0.2)
const COLOR_GOOD: Color = Color(0.4, 0.9, 0.4)
const COLOR_RING: Color = Color(1.0, 1.0, 1.0)
const COLOR_GOLD: Color = Color(1.0, 0.82, 0.25)
const OUTLINE: Color = Color8(24, 16, 12)

var _mode: Mode = Mode.SOLO
var _texture: ImageTexture = null
## Pedaço do mapa mostrado (x, z em m).
var _view: Rect2 = Rect2()


## Cria o mapa de exemplo no modo [param mode], com [param side] px de lado.
static func make(mode: Mode, side: float) -> TutorialMapView:
	var view: TutorialMapView = TutorialMapView.new()
	view._mode = mode
	view.custom_minimum_size = Vector2(side, side)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	view._texture = ImageTexture.create_from_image(ZoneMap.build_image())
	var half: float = ZoneMap.show_half()
	view._view = Rect2(-half, -half, half * 2.0, half * 2.0)
	if mode == Mode.CHEST:
		view._view = Rect2(CHEST_CAMP - Vector2.ONE * CHEST_VIEW_SIDE / 2.0, Vector2.ONE * CHEST_VIEW_SIDE)
	return view


## Ponto da tela (local) do ponto (x, z) do mundo: norte (−Z) para cima, como o mapa do Menu.
func _to_screen(point: Vector2) -> Vector2:
	return (point - _view.position) / _view.size * size


## Quantos px da tela vale 1 m.
func _px_per_meter() -> float:
	return size.x / _view.size.x


func _draw() -> void:
	if _texture == null:
		return
	var step: float = ZoneMap.meters_per_pixel()
	var half: float = ZoneMap.show_half()
	var source: Rect2 = Rect2((_view.position + Vector2.ONE * half) / step, _view.size / step)
	draw_rect(Rect2(Vector2(-3.0, -3.0), size + Vector2(6.0, 6.0)), OUTLINE)
	draw_texture_rect_region(_texture, Rect2(Vector2.ZERO, size), source)
	match _mode:
		Mode.SOLO:
			for spot: Vector2 in WANDERERS:
				_draw_dot(_to_screen(spot), COLOR_MONSTER, true)
		Mode.CAMPS:
			_draw_camps(false)
		Mode.CHEST:
			_draw_open_chest(_to_screen(CHEST_CAMP))
		Mode.CHOICE:
			_draw_camps(true)
			for spot: Vector2 in WANDERERS:
				_draw_dot(_to_screen(spot), COLOR_GOOD, true)


## Todos os acampamentos da zona ([ZoneInfo.fires]): círculo + número de monstros; [param crossed] = vermelho com um X.
func _draw_camps(crossed: bool) -> void:
	var font: Font = ThemeDB.fallback_font
	for fire: ZoneInfo.Fire in ZoneInfo.fires():
		if fire.clear_radius <= 0.0:
			continue
		var at: Vector2 = _to_screen(Vector2(fire.position.x, fire.position.z))
		var radius: float = fire.clear_radius * _px_per_meter()
		var count: int = CAMP_COUNTS[0] if fire.clear_radius < SMALL_BELOW else (CAMP_COUNTS[1] if fire.clear_radius < MEDIUM_BELOW else CAMP_COUNTS[2])
		draw_circle(at, radius, Color(COLOR_MONSTER.r, COLOR_MONSTER.g, COLOR_MONSTER.b, 0.30))
		draw_arc(at, radius, 0.0, TAU, 40, COLOR_MONSTER, 3.0, true)
		if crossed:
			var r: float = radius * 0.6
			draw_line(at + Vector2(-r, -r), at + Vector2(r, r), COLOR_RING, 4.0, true)
			draw_line(at + Vector2(-r, r), at + Vector2(r, -r), COLOR_RING, 4.0, true)
		else:
			var text: String = str(count)
			var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
			draw_string_outline(font, at + Vector2(-text_size.x / 2.0, text_size.y / 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, OUTLINE)
			draw_string(font, at + Vector2(-text_size.x / 2.0, text_size.y / 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, COLOR_RING)


## Marcador de monstro: quadrado de [param color] com contorno escuro; [param ring] = anel branco em volta (destaque).
func _draw_dot(at: Vector2, color: Color, ring: bool) -> void:
	if ring:
		draw_arc(at, 12.0, 0.0, TAU, 24, COLOR_RING, 2.5, true)
	draw_rect(Rect2(at - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), OUTLINE)
	draw_rect(Rect2(at - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), color)


## O acampamento limpo: o chão do círculo em volta e o baú dourado com a tampa aberta no centro.
func _draw_open_chest(at: Vector2) -> void:
	var radius: float = CAMP_RADIUS_MEDIUM * _px_per_meter()
	draw_circle(at, radius, Color(COLOR_GOOD.r, COLOR_GOOD.g, COLOR_GOOD.b, 0.25))
	draw_arc(at, radius, 0.0, TAU, 48, COLOR_GOOD, 3.0, true)
	draw_circle(at, 34.0, Color(1.0, 0.9, 0.4, 0.35))
	draw_rect(Rect2(at + Vector2(-22.0, -4.0), Vector2(44.0, 24.0)), Color(0.45, 0.28, 0.12))
	draw_rect(Rect2(at + Vector2(-22.0, -20.0), Vector2(44.0, 14.0)), Color(0.62, 0.40, 0.18))
	draw_rect(Rect2(at + Vector2(-5.0, -20.0), Vector2(10.0, 40.0)), COLOR_GOLD)
	draw_rect(Rect2(at + Vector2(-22.0, -8.0), Vector2(44.0, 4.0)), Color(1.0, 0.9, 0.4))


## Raio (m) do chão de um acampamento médio ([ZoneInfo.Fire.clear_radius]).
const CAMP_RADIUS_MEDIUM: float = 11.0
