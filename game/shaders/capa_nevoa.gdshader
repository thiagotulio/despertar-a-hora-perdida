shader_type canvas_item;
// Nevoa pontilhada no mesmo tamanho de pixel da arte: esconde o corte dos desenhos.

uniform vec4 cor : source_color = vec4(0.02, 0.04, 0.11, 1.0);
uniform vec2 tam = vec2(1000.0, 200.0); // em pixels da arte
uniform float cheio = 0.6;              // a partir desta altura fica solida
uniform float onda = 0.22;
uniform float tempo = 0.0;

float r(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(r(i), r(i + vec2(1, 0)), f.x), mix(r(i + vec2(0, 1)), r(i + vec2(1, 1)), f.x), f.y);
}
float bayer(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 p = floor(UV * tam);
	float h = p.y / tam.y / cheio;
	float o = n(vec2(p.x * 0.016 + tempo * 0.12, p.y * 0.045)) + 0.5 * n(vec2(p.x * 0.05 - tempo * 0.2, p.y * 0.1));
	float a = clamp(h + (o - 0.75) * onda * 2.0 * (1.0 - smoothstep(0.7, 1.3, h)), 0.0, 1.0);
	a *= smoothstep(0.0, 0.25, h);
	a = floor(a * 6.0 + bayer(p)) / 6.0;
	COLOR = vec4(cor.rgb, clamp(a, 0.0, 1.0) * cor.a * COLOR.a);
}
