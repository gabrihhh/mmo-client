class_name RenderStats
extends RefCounted
## Estatística de desenho para o resumo do log no aparelho (mmo-docs [CLI-13], [INFRA-12]): a cada quadro guarda o
## tempo do quadro, o tempo de GPU do desenho, draw calls e triângulos; [method take_summary] devolve a linha
## "Desenho: ..." dos últimos segundos e zera. Ver no celular com `adb logcat | grep -E "Perf|Desenho"`.
##
## Chamado pelo [Network] (que já grava a linha "Perf:" a cada 10 s). Tudo estático: um só por jogo.
## Medir o tempo de GPU liga as marcas de tempo do viewport (custo desprezível).

## Tempo de cada quadro (ms) desde o último resumo (para média e p95).
static var _frame_ms: PackedFloat32Array = PackedFloat32Array()
static var _gpu_ms_sum: float = 0.0
static var _draw_calls_sum: float = 0.0
static var _primitives_sum: float = 0.0
## Viewport cujo tempo de GPU já está sendo medido (liga uma vez).
static var _measured_viewport: RID = RID()


## Registra um quadro de [param delta] segundos do [param viewport] principal.
static func sample(viewport: Viewport, delta: float) -> void:
	var rid: RID = viewport.get_viewport_rid()
	if rid != _measured_viewport:
		RenderingServer.viewport_set_measure_render_time(rid, true)
		_measured_viewport = rid
	_frame_ms.append(delta * 1000.0)
	_gpu_ms_sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	_draw_calls_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_primitives_sum += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)


## Linha do resumo desde a última chamada (médias por quadro) e zera. [param tree] serve para contar os
## personagens acordados (na tela + margem, [CharacterModel]), que dizem quão cheio estava.
static func take_summary(tree: SceneTree) -> String:
	var frames: int = _frame_ms.size()
	if frames == 0:
		return "Desenho: sem quadros"
	var total_ms: float = 0.0
	for ms: float in _frame_ms:
		total_ms += ms
	var sorted: PackedFloat32Array = _frame_ms.duplicate()
	sorted.sort()
	var p95: float = sorted[mini(frames - 1, int(float(frames) * 0.95))]
	var awake: int = 0
	for node: Node in tree.get_nodes_in_group(CharacterModel.GROUP):
		if (node as CharacterModel).is_awake():
			awake += 1
	var line: String = "Desenho: %d FPS · quadro %.1f ms (p95 %.1f, pior %.1f) · GPU %.1f ms · %d draw calls · %dk triângulos · %d personagens acordados" % [
		roundi(1000.0 * float(frames) / maxf(total_ms, 0.001)), total_ms / float(frames), p95, sorted[frames - 1],
		_gpu_ms_sum / float(frames), roundi(_draw_calls_sum / float(frames)), roundi(_primitives_sum / float(frames) / 1000.0), awake]
	_frame_ms.clear()
	_gpu_ms_sum = 0.0
	_draw_calls_sum = 0.0
	_primitives_sum = 0.0
	return line
