// Troca a cor da roupa (tabelas e a mesma conta em scripts/cores.gd). Entra e sai em sRGB, sem alfa multiplicado.
uniform int cor_n = 0;
uniform vec4 cor_a[3];   // tom de, tom ate, saturacao de, ate
uniform vec4 cor_b[3];   // brilho de, ate, tom novo, saturacao x
uniform vec4 cor_c[3];   // saturacao +, brilho x

const float SUAVE = 0.035;

float cor_faixa(float x, float de, float ate) {
	return (de <= 0.0 ? 1.0 : smoothstep(de - SUAVE, de + SUAVE, x)) * (ate >= 1.0 ? 1.0 : 1.0 - smoothstep(ate - SUAVE, ate + SUAVE, x));
}

// Quinta cor (cor_n = -1): o corpo todo em tons escuros e frios, claros em azul de gelo e enfeites vivos em ciano.
vec3 reflexo(vec3 c) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 g = mix(vec3(0.03, 0.03, 0.09), vec3(0.13, 0.15, 0.36), smoothstep(0.0, 0.35, l));
	g = mix(g, vec3(0.27, 0.43, 0.70), smoothstep(0.35, 0.68, l));
	g = mix(g, vec3(0.80, 0.96, 1.0), smoothstep(0.68, 0.97, l));
	float v = max(c.r, max(c.g, c.b));
	float s = (v - min(c.r, min(c.g, c.b))) / max(v, 0.0001);
	g = mix(g, vec3(0.25, 0.92, 1.0), smoothstep(0.62, 0.85, s) * smoothstep(0.55, 0.9, v) * 0.6);
	return mix(g, c, 0.1);
}

vec3 veste(vec3 c) {
	if (cor_n == 0) { return c; }
	if (cor_n < 0) { return reflexo(c); }
	float v = max(c.r, max(c.g, c.b));
	float d = v - min(c.r, min(c.g, c.b));
	float s = d / max(v, 0.0001);
	float h = 0.0;
	if (d > 0.0001) {
		if (v == c.r) { h = (c.g - c.b) / d; }
		else if (v == c.g) { h = 2.0 + (c.b - c.r) / d; }
		else { h = 4.0 + (c.r - c.g) / d; }
		h = fract(h / 6.0 + 1.0);
	}
	for (int i = 0; i < cor_n; i++) {
		vec4 a = cor_a[i];
		vec4 b = cor_b[i];
		if (a.y - a.x < 1.0 && fract(h - a.x + 1.0) > fract(a.y - a.x + 1.0)) { continue; }
		float q = cor_faixa(s, a.z, a.w) * cor_faixa(v, b.x, b.y);
		if (q <= 0.0) { continue; }
		vec3 k = clamp(abs(fract(b.z + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		vec3 novo = clamp(v * cor_c[i].y, 0.0, 1.0) * mix(vec3(1.0), k, clamp(s * b.w + cor_c[i].x, 0.0, 1.0));
		return mix(c, novo, q);
	}
	return c;
}
