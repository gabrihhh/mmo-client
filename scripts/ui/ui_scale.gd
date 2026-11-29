class_name UiScale
extends RefCounted
## Tamanho da interface pelo tamanho FÍSICO da tela ([CLI-08]). A interface é desenhada para a referência 720×1280
## e, sem isto, ocupa sempre a mesma fração da tela: no tablet os botões ficam enormes e a HUD come quase metade da
## altura. Aqui a escala do 2D ([member Window.content_scale_factor]) diminui em telas largas (em polegadas): no
## celular fica 1; num tablet de 10" (~5,4" de largura em retrato) fica ~0,7 — os botões continuam maiores que no
## celular (bons para o dedo) e sobra mais espaço para o jogo. Só o 2D muda: a área do mundo que a câmera mostra
## não depende disto (justiça no PvP, [CLI-02]). Aplicado uma vez pelo [GameBoot].

## Largura (pol) de um celular típico em retrato: até aqui a interface fica no tamanho da referência.
const PHONE_WIDTH_IN: float = 2.9
## Menor escala aceita (tablets grandes).
const MIN_FACTOR: float = 0.7
## Argumento de desenvolvimento para testar no PC: `-- --ui-scale=0.75`.
const DEV_ARG: String = "--ui-scale="


## Escala para uma tela de [param width_px] px de largura com [param dpi] pontos por polegada: raiz de
## (celular ÷ largura), entre [constant MIN_FACTOR] e 1. Raiz para os botões crescerem um pouco no tablet, não 2×.
static func factor_for(width_px: float, dpi: float) -> float:
	if width_px <= 0.0 or dpi <= 0.0:
		return 1.0
	var inches: float = width_px / dpi
	return clampf(sqrt(PHONE_WIDTH_IN / inches), MIN_FACTOR, 1.0)


## Aplica a escala na janela [param window]: no celular/tablet pela tela de verdade; no PC só com [constant DEV_ARG].
## Devolve a escala aplicada.
static func apply(window: Window) -> float:
	var factor: float = 1.0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(DEV_ARG):
			factor = clampf(arg.trim_prefix(DEV_ARG).to_float(), 0.3, 2.0)
			window.content_scale_factor = factor
			return factor
	if OS.has_feature("mobile"):
		var screen: Vector2i = DisplayServer.screen_get_size()
		factor = factor_for(float(mini(screen.x, screen.y)), float(DisplayServer.screen_get_dpi()))
	window.content_scale_factor = factor
	return factor
