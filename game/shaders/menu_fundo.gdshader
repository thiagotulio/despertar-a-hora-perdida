shader_type canvas_item;
// Fundo dos menus: pintura de arena com leve desfoque, troca em mancha de tinta, brasas subindo
// e uma faixa escura inclinada a esquerda para a lista ficar legivel.
uniform sampler2D tex_a : source_color, filter_linear, repeat_disable;
uniform sampler2D tex_b : source_color, filter_linear, repeat_disable;
uniform float mistura = 1.0;             // 0 = a, 1 = b
uniform vec2 tela = vec2(1600.0, 900.0); // tamanho do fundo em pixels virtuais
uniform vec3 cor = vec3(0.35, 0.85, 1.0);
uniform float faixa = 1.0;               // 1 = com a faixa da lista, 0 = escuro por igual
uniform float luz = 0.8;
const vec2 ARTE = vec2(792.0, 336.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 pinta(sampler2D t, vec2 uv) {
	vec2 e = 1.3 / ARTE;
	vec3 c = texture(t, uv).rgb * 2.0;
	c += texture(t, uv + vec2(e.x, 0.0)).rgb + texture(t, uv - vec2(e.x, 0.0)).rgb;
	c += texture(t, uv + vec2(0.0, e.y)).rgb + texture(t, uv - vec2(0.0, e.y)).rgb;
	c += 0.5 * (texture(t, uv + e).rgb + texture(t, uv - e).rgb + texture(t, uv + vec2(e.x, -e.y)).rgb + texture(t, uv + vec2(-e.x, e.y)).rgb);
	return c / 8.0;
}

void fragment() {
	vec2 p = UV * tela;
	vec2 pc = p - tela * 0.5;
	// a parte interessante da pintura (centro) fica atras do lutador, a direita
	float esc = max(3.0, ceil(max(tela.x / ARTE.x, tela.y / ARTE.y)));
	float sobra = max(0.0, 0.5 - tela.x * 0.5 / (ARTE.x * esc));
	vec2 uv = pc / (ARTE * esc) + 0.5;
	uv.x += clamp(-0.1 * faixa + sin(TIME * 0.12) * 0.018, -sobra, sobra);
	uv.y += sin(TIME * 0.17) * 0.006;
	float n = ruido(p / 90.0) * 0.6 + ruido(p / 28.0) * 0.28 + ruido(p / 9.0) * 0.12;
	float corte = mistura * 1.3 - 0.15;
	float troca = smoothstep(n - 0.05, n + 0.05, corte);
	vec3 c = mix(pinta(tex_a, uv), pinta(tex_b, uv), troca);
	c += cor * 0.5 * troca * (1.0 - troca) * 4.0 * step(mistura, 0.999);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(0.35, 0.55, 0.95) * lum, c, 0.72) * luz;
	// brasas quadradas, tres camadas
	for (int k = 0; k < 3; k++) {
		float g = 150.0 + float(k) * 70.0;
		vec2 q = p + vec2(sin(TIME * 0.5 + p.y * 0.006 + float(k)) * 24.0, TIME * (26.0 + float(k) * 16.0));
		vec2 cel = floor(q / g);
		vec2 alvo = vec2(hash(cel + float(k) * 7.0), hash(cel.yx + 3.0 + float(k))) * (g - 12.0) + 6.0;
		vec2 d = abs(q - cel * g - alvo);
		float lado = 1.5 + float(k) * 0.8;
		c += cor * step(max(d.x, d.y), lado) * (0.35 + 0.35 * sin(TIME * 2.0 + hash(cel) * 40.0)) * step(0.45, hash(cel + 9.0));
	}
	float vin = smoothstep(0.35, 0.75, length(UV - 0.5));
	c *= 1.0 - 0.55 * vin;
	c *= 1.0 - 0.6 * smoothstep(0.82, 1.0, UV.y);
	vec3 tinta = vec3(0.008, 0.018, 0.05);
	if (faixa > 0.5) {
		float x = pc.x + pc.y * 0.16 + 150.0;
		c = mix(tinta, c, x < 0.0 ? 0.13 : 1.0);
		c = mix(c, tinta, (1.0 - smoothstep(0.0, 220.0, x)) * step(0.0, x) * 0.5);
		c += cor * (1.0 - smoothstep(0.8, 2.2, abs(x))) * 0.75;
		c += cor * (1.0 - smoothstep(0.4, 1.2, abs(x - 9.0))) * 0.25;
	}
	COLOR = vec4(c, 1.0);
}
