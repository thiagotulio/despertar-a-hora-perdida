shader_type canvas_item;
// Quadro da pagina de manhwa: a foto da luta vira impressao, com nanquim nas sombras e reticula nos meios-tons.
// chave = 1: a foto foi tirada no quadro de impacto (lutadores cinza sobre verde); o verde vira riscos de velocidade.
uniform float chave = 0.0;
uniform vec3 cor : source_color = vec3(1.0, 0.2, 0.2);
uniform vec2 foco = vec2(0.5);
uniform float semente = 0.0;
uniform float pontos = 92.0;   // linhas de reticula na altura da foto
uniform float riscos = 0.0;    // riscos leves por cima da foto colorida

const vec3 NANQUIM = vec3(0.016, 0.018, 0.045);
const vec3 PAPEL = vec3(0.985, 0.97, 0.93);

float acaso(float n) { return fract(sin(n * 91.17 + semente) * 43758.55); }

// 1 dentro do ponto; o ponto cresce com a sombra (0 a 1)
float reticula(vec2 uv, float sombra) {
	vec2 p = uv * vec2(1.7778, 1.0) * pontos;
	p = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p;
	float d = length(fract(p) - 0.5);
	float r = sqrt(clamp(sombra, 0.0, 1.0)) * 0.72;
	float w = max(fwidth(p.x) + fwidth(p.y), 0.02) * 0.7;
	return smoothstep(r + w, r - w, d) * step(0.01, sombra);
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec2 d = (UV - foco) * vec2(1.7778, 1.0);
	float r = length(d);
	float a = (atan(d.y, d.x) / 6.28318 + 0.5) * 130.0;
	float n = acaso(floor(a));
	float fino = abs(fract(a) - 0.5) * 2.0;
	vec3 x;
	if (chave > 0.5) {
		float risco = step(0.3, n) * step(fino, clamp((r - 0.16 - n * 0.22) * 2.1, 0.0, 0.92));
		float brilho = smoothstep(0.1, 0.62, r);
		vec3 fundo = mix(PAPEL, cor, brilho * 0.55 + 0.45 * reticula(UV, brilho * 0.9));
		fundo = mix(fundo, NANQUIM, risco);
		float k = smoothstep(0.12, 0.3, c.g - max(c.r, c.b));
		float l = min(c.r, c.b);
		float s = 1.0 - smoothstep(0.17, 0.5, l);
		vec3 corpo = mix(PAPEL, NANQUIM, max(reticula(UV, s * 0.62), 1.0 - smoothstep(0.14, 0.2, l)));
		x = mix(corpo, fundo, k);
	} else {
		c = pow(c, vec3(0.84)) * 1.04;
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		vec3 tinta = mix(vec3(l), c, 0.92);
		tinta = mix(tinta, floor(tinta * 6.0 + 0.5) / 6.0, 0.55);   // poucas cores, como impressao
		tinta = mix(tinta, PAPEL, smoothstep(0.86, 1.05, l) * 0.8);
		float s = 1.0 - smoothstep(0.08, 0.5, l);
		x = mix(tinta * 1.08, NANQUIM, reticula(UV, s * 0.55) * 0.8);
		x = mix(x, NANQUIM, 1.0 - smoothstep(0.05, 0.13, l));
		float risco = step(0.45, n) * step(fino, clamp((r - 0.3 - n * 0.2) * 1.5, 0.0, 0.7));
		x = mix(x, mix(PAPEL, cor, 0.25), risco * riscos);
	}
	COLOR = vec4(x, COLOR.a);
}
