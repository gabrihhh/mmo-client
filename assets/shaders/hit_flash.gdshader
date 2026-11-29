// Clarão de golpe ([JOGO-30], HitFeedback): passada extra por cima da malha (material_overlay) que clareia o
// personagem por ~0,1 s. Sem luz; mistura (blend_mix) a cor do clarão com o que já foi desenhado, na força "amount".
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_disabled;

// Cor do clarão (branco; vermelho fraco com "Reduzir clarões").
uniform vec4 flash_color : source_color = vec4(1.0);
// Força atual (0 = invisível, 1 = cor do clarão por inteiro).
uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	ALBEDO = flash_color.rgb;
	ALPHA = amount;
}
