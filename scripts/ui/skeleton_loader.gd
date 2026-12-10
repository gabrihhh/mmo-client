class_name SkeletonLoader
extends VBoxContainer
## Esqueleto de carregamento dos painéis ([CLI-07]): enquanto a resposta do servidor não chega, mostra o "formato" do
## que vai aparecer (linhas de lista, pares "nome ..... valor" ou blocos) em blocos escuros pixel art com um brilho
## que passa da esquerda para a direita — no lugar do antigo "Carregando…" solto.
##
## **Tempo limite:** se nada chegar em [member timeout_seconds] (resposta perdida, servidor lento, conexão caiu), troca
## o esqueleto por "Não foi possível carregar." + **Tentar de novo** ([signal retry_pressed]); antes o painel ficava
## em "Carregando…" para sempre. Quem usa cria um novo a cada pedido (é barato) e o tira quando a resposta chega.
##
## Desempenho: um só nó desenha todas as linhas (`_draw`, retângulos lisos, sem textura) e só redesenha a ~20 Hz
## enquanto está visível; escondido ou fora da árvore não gasta nada.

## Tocou em "Tentar de novo" depois do tempo limite: refazer o pedido (o esqueleto volta sozinho).
signal retry_pressed

## Formatos do esqueleto.
enum Layout {
	## Linhas da altura dos botões de lista (Jogadores Próximos, guildas, amigos).
	LIST,
	## Pares "nome ........ valor" (Atributos, ficha da guilda, ranking).
	KEY_VALUE,
	## Blocos altos (produtos da Loja).
	CARDS,
}

## Segundos sem resposta até oferecer "Tentar de novo".
const DEFAULT_TIMEOUT: float = 8.0
## Cores: bloco apagado, contorno e o brilho (mesmos tons do [PixelLoader]).
const BLOCK: Color = Color8(60, 54, 62)
const OUTLINE: Color = Color8(24, 16, 12, 160)
const SHINE: Color = Color8(118, 104, 88)
## Largura do brilho (fração da largura) e quantas passadas por segundo.
const SHINE_WIDTH: float = 0.35
const SHINE_SPEED: float = 0.7
## Redesenhos por segundo do brilho (o desenho é em degraus, como pixel art: não precisa de 60).
const REDRAW_HZ: float = 20.0

## Segundos até o "Tentar de novo" (0 = nunca: espera para sempre).
var timeout_seconds: float = DEFAULT_TIMEOUT

var _bars: SkeletonBars = null
var _failed: VBoxContainer = null
var _message: Label = null
var _elapsed: float = 0.0
var _redraw_left: float = 0.0


## [param layout] = formato, [param rows] = quantas linhas/blocos.
func _init(layout: Layout = Layout.LIST, rows: int = 5) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 16)
	_bars = SkeletonBars.new()
	_bars.layout = layout
	_bars.rows = rows
	add_child(_bars)
	_failed = VBoxContainer.new()
	_failed.add_theme_constant_override("separation", 16)
	_failed.visible = false
	add_child(_failed)
	_message = PixelMenuPanel.make_label(I18n.t("loader.failed"), Color(1, 0.7, 0.6))
	I18n.bind(_message, "loader.failed")
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_failed.add_child(_message)
	var retry: Button = PixelMenuPanel.make_button(I18n.t("common.retry"))
	I18n.bind(retry, "common.retry")
	UiFx.guard(retry)
	retry.pressed.connect(_on_retry)
	_failed.add_child(retry)


## Volta a mostrar o esqueleto e zera o relógio do tempo limite.
func restart() -> void:
	_elapsed = 0.0
	_bars.visible = true
	_failed.visible = false


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not _bars.visible:
		return
	_elapsed += delta
	if timeout_seconds > 0.0 and _elapsed >= timeout_seconds:
		_bars.visible = false
		_failed.visible = true
		return
	_bars.phase = fmod(_bars.phase + delta * SHINE_SPEED, 1.0 + SHINE_WIDTH * 2.0)
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = 1.0 / REDRAW_HZ
		_bars.queue_redraw()


func _on_retry() -> void:
	restart()
	retry_pressed.emit()


## As linhas do esqueleto (um nó desenha todas).
class SkeletonBars:
	extends Control

	var layout: Layout = Layout.LIST
	var rows: int = 5
	## Posição do brilho: 0 = antes da borda esquerda, 1 + 2×largura = depois da direita.
	var phase: float = 0.0

	const ROW_PX: Dictionary[Layout, float] = {Layout.LIST: 96.0, Layout.KEY_VALUE: 40.0, Layout.CARDS: 150.0}
	const GAP_PX: Dictionary[Layout, float] = {Layout.LIST: 12.0, Layout.KEY_VALUE: 14.0, Layout.CARDS: 18.0}
	## Larguras "aleatórias" fixas (fração) para as linhas não ficarem todas iguais.
	const WIDTHS: Array[float] = [0.62, 0.48, 0.7, 0.55, 0.42, 0.66, 0.5, 0.58]
	## Lado do "pixel" do desenho (px): bordas e degraus do brilho.
	const PIXEL: float = 4.0
	## Largura (px) de cada degrau do brilho.
	const SHINE_STEP: float = 8.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row: float = ROW_PX[layout]
		custom_minimum_size = Vector2(0.0, rows * row + maxi(rows - 1, 0) * GAP_PX[layout])

	func _draw() -> void:
		var row_h: float = ROW_PX[layout]
		var gap: float = GAP_PX[layout]
		for i: int in range(rows):
			var top: float = i * (row_h + gap)
			var width_ratio: float = WIDTHS[i % WIDTHS.size()]
			match layout:
				Layout.LIST:
					_block(Rect2(0.0, top, size.x, row_h))
				Layout.KEY_VALUE:
					_block(Rect2(0.0, top + 6.0, size.x * width_ratio * 0.7, row_h - 12.0))
					var value_w: float = size.x * 0.18
					_block(Rect2(size.x - value_w, top + 6.0, value_w, row_h - 12.0))
				Layout.CARDS:
					_block(Rect2(0.0, top, size.x, row_h))

	## Um bloco: contorno, miolo e o brilho em degraus de [constant PIXEL] px por cima.
	func _block(rect: Rect2) -> void:
		draw_rect(rect, OUTLINE)
		var inner: Rect2 = rect.grow(-PIXEL)
		draw_rect(inner, BLOCK)
		# Brilho: faixa diagonal que anda com a fase; desenhada em colunas de PIXEL px (aspecto pixel art).
		var center: float = (phase - SHINE_WIDTH) * size.x
		var half: float = SHINE_WIDTH * size.x * 0.5
		var start: float = maxf(inner.position.x, center - half)
		var finish: float = minf(inner.end.x, center + half)
		var x: float = maxf(inner.position.x, snappedf(start, SHINE_STEP))
		while x < finish:
			var strength: float = 1.0 - absf(x - center) / half
			if strength > 0.0:
				var column: Rect2 = Rect2(x, inner.position.y, minf(SHINE_STEP, inner.end.x - x), inner.size.y)
				draw_rect(column, BLOCK.lerp(SHINE, snappedf(strength, 0.25)))
			x += SHINE_STEP
