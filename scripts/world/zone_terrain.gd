class_name ZoneTerrain
extends RefCounted
## Altura do chão da zona atual ([MUN-03], [MUN-06]), vinda do mapa voxel do mmo-create ([CRIA-10]): a imagem
## `<zona>_height.png` ([ZoneCatalog]) é uma grade com um ponto a cada [member _step] m de −[member _half] a
## +[member _half] nos dois eixos (os cantos dos blocos do chão voxel), com a altura do chão em cada ponto.
## Refazer: `npm run create -- voxel <job>` no mmo-create e copiar a imagem (mmo-docs [MUN-06]).
##
## [method height_at] é a ÚNICA fonte da altura: os personagens, avisos no chão, impactos e projéteis ficam em cima
## dela. Por enquanto a altura é só VISUAL: o servidor simula em X/Z (y fixo) e não sabe de degraus nem morros
## ([INFRA-09]). Quando o servidor precisar (quedas, linha de visão), lê a mesma imagem.

## A altura vai em centímetros + este valor (para caber altura negativa) em 16 bits: vermelho = byte alto, verde =
## byte baixo. ATENÇÃO: = HEIGHT_OFFSET_CM em mmo-create/src/voxelMap.ts.
const HEIGHT_OFFSET_CM: int = 10000
## Metade do lado da área andável do mapa 0-40 (o servidor limita aqui). ATENÇÃO: = ZONE_HALF_SIZE do servidor.
const WALK_HALF: float = WorldConstants.ZONE_HALF_SIZE

## Bytes da imagem (RGB, linha a linha em z), carregados na primeira consulta e lidos direto (sem converter os
## centenas de milhares de pontos de uma vez: no celular isso travava o quadro ao entrar na zona).
static var _data: PackedByteArray = PackedByteArray()
static var _side: int = 0
## Metade do lado da grade (m), distância entre pontos (m) e imagem da zona ligada ([method use_zone]).
static var _half: float = 170.0
static var _step: float = 0.5
static var _image_path: String = ""
## Chão plano na altura 0 (arena do Coliseu, [JOGO-28]): [method height_at] ignora o mapa. Quem monta o cenário
## liga/desliga ([ArenaScenery] liga, [VoxelZoneScenery] desliga).
static var flat: bool = false


## Liga a altura da zona atual ([ZoneCatalog]); a imagem é lida na primeira consulta. Chamado pelo cenário ao montar.
static func use_zone() -> void:
	var image_path: String = ZoneCatalog.path("height")
	if image_path == _image_path and _side > 0:
		return
	_image_path = image_path
	_half = ZoneCatalog.number("half")
	_step = ZoneCatalog.number("height_step")
	_data = PackedByteArray()
	_side = 0


## Altura do chão (m) em ([param x], [param z]): interpolada entre os 4 pontos da grade em volta; fora da grade,
## a da borda.
static func height_at(x: float, z: float) -> float:
	if flat:
		return 0.0
	if _side == 0:
		_load()
		if _side == 0:
			return 0.0
	var gx: float = clampf((x + _half) / _step, 0.0, _side - 1.0)
	var gz: float = clampf((z + _half) / _step, 0.0, _side - 1.0)
	var i: int = mini(int(gx), _side - 2)
	var j: int = mini(int(gz), _side - 2)
	var fx: float = gx - i
	var fz: float = gz - j
	var top: float = lerpf(_point(i, j), _point(i + 1, j), fx)
	var bottom: float = lerpf(_point(i, j + 1), _point(i + 1, j + 1), fx)
	return lerpf(top, bottom, fz)


## Carrega a imagem das alturas (chamado sozinho na primeira consulta; o cenário chama ao montar).
static func preload_heights() -> void:
	if _side == 0:
		_load()


## Altura (m) do ponto (i, j) da grade.
static func _point(i: int, j: int) -> float:
	var k: int = (j * _side + i) * 3
	return (_data[k] * 256 + _data[k + 1] - HEIGHT_OFFSET_CM) / 100.0


static func _load() -> void:
	if _image_path.is_empty():
		use_zone()
	var image: Image = load(_image_path) as Image
	if image == null or image.get_width() != image.get_height() or image.get_width() < 2:
		push_error("ZoneTerrain: não li a altura do chão em %s" % _image_path)
		return
	if image.get_format() != Image.FORMAT_RGB8:
		image.convert(Image.FORMAT_RGB8)
	_data = image.get_data()
	_side = image.get_width()
