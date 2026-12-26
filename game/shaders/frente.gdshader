shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
// Primeiro plano discreto: silhuetas baixas, sempre abaixo da linha dos pes dos lutadores.
uniform int estilo = 1;        // 1 mato, 2 pedras e entulho, 4 cabos no chao
uniform vec3 cor : source_color = vec3(0.05);
uniform vec3 luz : source_color = vec3(0.3);
uniform float vento = 1.0;
uniform float tempo = 0.0;
varying vec3 wp;

float hash(float x) {
	return fract(sin(x * 91.17 + 4.7) * 4375.85);
}

float ruido(float x) {
	float f = fract(x);
	return mix(hash(floor(x)), hash(floor(x) + 1.0), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = floor(wp.xy / 0.022);  // pixel um pouco mais fino que o do fundo: esta mais perto
	float tufo = smoothstep(0.45, 0.8, ruido(p.x * 0.012 + 40.0));  // deixa vaos
	float h = 0.0;
	float topo = 0.0;
	if (estilo == 1) {
		float x = p.x - round(sin(tempo * vento * 1.6 + p.x * 0.03) * p.y * p.y * 0.02);
		float b = floor(x / 3.0);
		h = (4.0 + 13.0 * hash(b)) * tufo - abs(mod(x, 3.0) - 1.0) * 3.0;
		topo = 0.6 * hash(b + 3.0);
	} else if (estilo == 2) {
		h = 0.0;
		for (float i = 0.0; i < 2.0; i++) {
			float w = 17.0 + i * 12.0;
			float z = floor(p.x / w);
			float a = 4.0 + 12.0 * hash(z + i * 31.0);
			h = max(h, min(a, (w * 0.5 - abs(mod(p.x, w) - w * 0.5)) * (0.8 + hash(z))) * step(0.45, hash(z * 1.7 + i)));
		}
		h *= tufo;
	} else {
		float y = 3.0 + 3.0 * sin(p.x * 0.05) + 2.5 * sin(p.x * 0.021 + 1.0);
		h = abs(p.y - y) < 1.2 || abs(p.y - 2.0 - 2.0 * sin(p.x * 0.033 + 2.0)) < 1.0 ? 99.0 : 0.0;
	}
	if (p.y >= h || h < 2.5) discard;
	ALBEDO = mix(cor, luz, step(h - 1.6, p.y) * (0.35 + topo));
	ALPHA = 0.85;
}
