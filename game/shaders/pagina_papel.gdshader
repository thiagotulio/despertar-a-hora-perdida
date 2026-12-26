shader_type canvas_item;
// Folha da pagina de manhwa: papel claro com reticula da cor do vencedor subindo do canto.
uniform vec3 cor : source_color = vec3(0.4, 0.7, 1.0);

void fragment() {
	vec2 p = FRAGCOORD.xy * SCREEN_PIXEL_SIZE.y * 64.0;   // sempre 64 linhas de pontos na altura da tela
	p = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p;
	float s = smoothstep(0.35, 1.5, UV.y + UV.x * 0.4) * 0.9;
	float r = sqrt(s) * 0.6;
	float w = 0.09;
	float k = smoothstep(r + w, r - w, length(fract(p) - 0.5)) * step(0.01, s);
	COLOR = vec4(mix(vec3(0.965, 0.95, 0.91), cor, k * 0.55), COLOR.a);
}
