// Círculo de PvP livre em volta da bolsa do castelo ([JOGO-29], CastleController): faixa vermelha com miolo claro e
// bordas macias, mistura normal (o neon aditivo das zonas de nível ficava amarelo sobre a grama) e uma pulsação leve
// correndo pela linha. Entrada: COLOR = cor; UV.x = 0..1 atravessando a faixa; UV.y = metros ao longo do anel.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float core = 0.35;
uniform float pulse_amount = 0.25;
uniform float pulse_speed = 2.6;
uniform float pulse_length = 8.0;

void fragment() {
	float d = abs(UV.x - 0.5) * 2.0;
	float core_mask = 1.0 - smoothstep(core * 0.6, core, d);
	float edge = 1.0 - smoothstep(0.55, 1.0, d);
	float pulse = 1.0 - pulse_amount + pulse_amount * sin(TIME * pulse_speed - UV.y * 6.2831 / pulse_length);
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.85, 0.8), core_mask * 0.7);
	ALPHA = edge * pulse * 0.92;
}
