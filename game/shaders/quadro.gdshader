shader_type canvas_item;
// Quadro de impacto dos manhwas: a cena vira nanquim por um instante, com riscos saindo do golpe.
uniform sampler2D tela : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 foco = vec2(0.5);
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.2);
uniform float forca = 0.0;     // 0 a 1; negativa = versao leve
uniform float aspecto = 1.78;
uniform float semente = 0.0;

float acaso(float n) { return fract(sin(n * 91.17 + semente) * 43758.55); }

void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	vec2 d = (SCREEN_UV - foco) * vec2(aspecto, 1.0);
	float r = length(d);
	float a = (atan(d.y, d.x) / 6.28318 + 0.5) * 120.0;
	float n = acaso(floor(a));
	float fino = abs(fract(a) - 0.5) * 2.0;
	float risco = step(0.3, n) * step(fino, clamp((r - 0.2 - n * 0.25) * 1.9, 0.0, 0.92));
	vec3 nanq = vec3(0.012, 0.02, 0.055);
	vec3 papel = mix(vec3(1.0), cor, smoothstep(0.12, 0.6, r));
	vec3 fundo = mix(papel, nanq, risco);
	// no quadro cheio o fundo da cena e verde puro e os lutadores sao cinza
	float chave = smoothstep(0.12, 0.3, c.g - max(c.r, c.b));
	float l = min(c.r, c.b);
	vec3 corpo = mix(nanq, vec3(1.0), smoothstep(0.16, 0.22, l) * 0.45 + smoothstep(0.42, 0.48, l) * 0.55);
	vec3 cheio = mix(corpo, fundo, chave);
	vec3 leve = mix(c, nanq, risco * 0.45);  // claroes reduzidos: so os riscos
	COLOR = vec4(mix(c, forca < 0.0 ? leve : cheio, min(1.0, abs(forca))), 1.0);
}
