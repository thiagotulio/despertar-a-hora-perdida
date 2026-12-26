shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
// Camada entre a pintura e os lutadores: nevoa em degraus de pixel e chuva ao longe, presas ao mundo (paralaxe).
uniform vec4 cor : source_color = vec4(1.0, 1.0, 1.0, 0.3);
uniform float altura = 2.5;   // ate onde a nevoa sobe, em metros
uniform float vento = 0.2;
uniform float chuva = 0.0;
uniform float tempo = 0.0;
uniform float tom_f = 0.0;
uniform vec3 tom : source_color = vec3(1.0);
varying vec3 wp;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = floor(wp.xy / 0.0387) * 0.0387 + vec2(300.0, 0.0);
	float a = 0.0;
	if (cor.a > 0.0 && p.y < altura) {
		float n = ruido(vec2(p.x * 0.32 - tempo * vento, p.y * 0.9 + tempo * 0.05)) * 0.62 + ruido(vec2(p.x * 0.85 - tempo * vento * 1.7, p.y * 2.1)) * 0.38;
		a = floor(smoothstep(0.25, 0.8, n + 0.25 * (1.0 - p.y / altura)) * 6.0) / 6.0 * smoothstep(altura, altura * 0.25, p.y) * smoothstep(0.0, 0.25, p.y) * cor.a;
	}
	vec3 c = mix(cor.rgb, tom, tom_f * 0.6);
	if (chuva > 0.0) {
		float x = p.x - p.y * 0.22;
		float col = floor(x / 0.0774);
		float h = hash(vec2(col, 3.0));
		float y = p.y * 0.42 + tempo * (3.2 + h) + h * 17.0;
		float g = step(hash(vec2(col, floor(y))), chuva * 0.22) * step(0.72, fract(y));
		a = max(a, g * 0.30);
		c = mix(c, vec3(0.45, 0.58, 0.75), g);
	}
	ALBEDO = c;
	ALPHA = a;
}
