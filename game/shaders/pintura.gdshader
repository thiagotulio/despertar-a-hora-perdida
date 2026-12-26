shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// Fundo pintado da arena. Luzes quentes tremem, um ponto pode girar (portal) e cada trecho marcado no mapa
// (scripts/arena_viva.gd) ganha um movimento proprio, sempre em pixels inteiros da pintura.
uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D mapa : filter_nearest, repeat_disable, hint_default_black;  // numero do trecho em cada pixel; 0 = parado
uniform vec4 reg[32];      // trecho: x, y, largura, altura
uniform vec4 aj[32];       // tipo, forca, velocidade, extra
uniform vec2 size = vec2(792.0, 336.0);
uniform vec4 swirl = vec4(0.0);  // x, y, raio (pixels), velocidade
uniform float flicker = 0.0;
uniform float gain = 1.0;
uniform float largo = 1.0;  // largura do quadro em relacao a pintura; o que sobra e espelho
uniform float tempo = 0.0;  // relogio da arena: para junto com o jogo e corre no round decisivo
uniform float agito = 0.0;  // sobe quando alguem cai: o que esta pendurado balanca mais
uniform float pisca = 1.0;  // opcao Claroes
uniform float raio = 0.0;
uniform float qual = 0.0;   // qual relampago pintado acendeu
uniform vec3 bruma : source_color = vec3(1.0);
uniform vec3 tom : source_color = vec3(1.0);  // luz do Despertar, da suprema e do round decisivo
uniform float tom_f = 0.0;
uniform float escuro = 0.0;
uniform vec4 onda = vec4(0.0);  // centro x, y, raio (pixels) e forca do anel de luz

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

vec3 pega(vec2 p) {
	return textureLod(tex, (floor(p) + 0.5) / size, 0.0).rgb;
}

float luma(vec3 c) {
	return dot(c, vec3(0.3, 0.59, 0.11));
}

vec2 gira(vec2 v, float a) {
	return vec2(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y);
}

// o ponteiro pintado do relogio grande: escuro e perto do eixo
bool ponteiro(vec2 d, float alcance) {
	return d.x > 0.0 && d.x < alcance && abs(d.y) < 12.5 && length(d) > 3.0;
}

// moinho: as pas saem todas da pa de cima a direita; o ceu apaga as pintadas e a torre fica
vec3 moinho(vec2 p, vec4 r, float an) {
	vec2 ct = r.xy + r.zw * 0.5;
	vec2 d = p - ct;
	vec3 c = d.y < 0.0 || abs(d.x - 1.0) > r.z * 0.17 + d.y * 0.2 ? pega(vec2(r.x - 1.0, p.y)) : pega(p);
	vec2 h = gira(d, an);
	h = h.x < 0.0 ? (h.y < 0.0 ? vec2(-h.y, h.x) : -h) : (h.y < 0.0 ? h : vec2(h.y, -h.x));
	vec3 x = pega(ct + h);
	return distance(x, pega(vec2(r.x - 1.0, ct.y + h.y))) > 0.14 ? x : c;
}

vec3 vivo(vec2 p, int k) {
	vec4 r = reg[k];
	vec4 a = aj[k];
	vec2 q = p - r.xy;
	vec2 u = q / r.zw;
	float f = a.y;
	float t = a.z * tempo;
	float e = a.w;
	float bx = clamp(min(q.x, r.z - q.x) / min(10.0, r.z * 0.25), 0.0, 1.0);  // some nas bordas do trecho
	float by = clamp(min(q.y, r.w - q.y) / min(10.0, r.w * 0.25), 0.0, 1.0);
	vec3 c = pega(p);
	float l = luma(c);
	switch (int(a.x)) {
	case 1:  // pendurado: balanca preso em cima
		return pega(p - vec2(round(f * (1.0 + 3.0 * agito) * sin(t + e) * u.y * bx * min(1.0, (1.0 - u.y) * 9.0)), 0.0));
	case 2: {  // pano ao vento; extra 1 = so o que e vermelho
		vec3 n = pega(p - vec2(round((f + 2.0 * agito) * sin(t - q.y * 0.075 + p.x * 0.021) * u.y * bx * min(1.0, (1.0 - u.y) * 9.0)), round(0.5 * f * sin(t * 0.7 + q.x * 0.12) * by)));
		return e < 0.5 || (n.r - n.g > 0.12 && c.r - c.g > 0.12) ? n : c;
	}
	case 3: {  // agua; extra = brilho minimo, para nao mexer em poste e corda
		vec3 n = pega(p + round(vec2(f * sin(q.y * 0.3 + t + 2.0 * sin(p.x * 0.045)), 0.7 * f * sin(p.x * 0.07 - t * 1.3)) * by));
		c = min(luma(n), l) > e ? n : c;
		return c * (1.0 + 0.35 * step(0.8, ruido(vec2(p.x * 0.09 - t * 0.6, p.y * 0.3 + t * 0.5))) * smoothstep(0.1, 0.4, l));
	}
	case 4: {  // chama; extra = brilho minimo
		float s = (1.0 - u.y) * bx;
		vec3 n = pega(p + round(vec2(f * 2.0 * (ruido(vec2(q.y * 0.17 + t * 6.0, float(k) * 7.0 + floor(p.x / 26.0))) - 0.5), f * 1.3 * (ruido(vec2(t * 5.0, floor(p.x / 26.0) + 3.0)) - 0.5)) * s * 1.6));
		c = max(l, luma(n)) > e ? n : c;
		return c * (1.0 + 0.5 * pisca * (ruido(vec2(t * 3.5, float(k) * 3.7)) - 0.5) * smoothstep(0.12, 0.5, max(c.r, max(c.g, c.b))));
	}
	case 5: {  // queda: lava (extra 0) ou agua (extra 1)
		float q1 = e < 0.5 ? smoothstep(0.3, 0.7, c.r) * step(c.b + 0.15, c.r) : smoothstep(0.35, 0.6, c.b) * step(c.r + 0.04, c.b);
		float n = ruido(vec2(p.x * 0.33, p.y * 0.06 - t)) * 0.65 + ruido(vec2(p.x * 0.8, p.y * 0.17 - t * 1.9)) * 0.35;
		return c * (1.0 + f * q1 * (floor(n * 5.0) / 4.0 - 0.5) * min(1.0, by * 2.0));
	}
	case 6: {  // neon com mau contato; extra = semente
		float z = floor(t * 9.0);
		float cai = step(0.55, hash(vec2(floor(t * 0.45), e))) * step(0.5, hash(vec2(z, e + 9.0)));
		return c * (1.0 + smoothstep(0.12, 0.5, max(c.r, max(c.g, c.b))) * f * (0.18 * sin(t * 2.0 + e) - 0.75 * cai * pisca));
	}
	case 7: {  // roda: extra 0 gira inteira, < 0 moinho (a torre fica), > 0 vai e volta como um escapamento
		vec2 d = q - r.zw * 0.5;
		if (length(d) > r.z * 0.5) return c;
		if (e < 0.0) return moinho(p, r, t * f);
		float an = e > 0.0 ? e * smoothstep(0.0, 0.12, abs(fract(t) - 0.5) - 0.2) * f : t * f;
		return pega(r.xy + r.zw * 0.5 + gira(d, -an));
	}
	case 8: {  // relogio grande: apaga os ponteiros pintados e os desenha de novo na hora que falta
		vec2 ct = r.xy + r.zw * 0.5;
		vec2 d = p - ct;
		float n = length(d);
		if (n > 104.0) return c;
		if (n > 11.0 && ((abs(d.y) < 13.0 && d.x > 0.0) || (abs(d.x) < 13.0 && d.y < 0.0))) c = pega(ct + (d.y < -abs(d.x) ? vec2(d.y, -d.x) : -d));
		float seg = floor(t) + smoothstep(0.0, 0.16, fract(t)) + 0.12 * sin(min(fract(t), 0.4) * 47.0) * (1.0 - min(1.0, fract(t) * 2.5));
		vec2 m = gira(d, -seg * 0.10472);          // minutos: um risco a cada batida
		vec2 h = gira(d, -seg * 0.0087 - 5.9);     // horas
		if (ponteiro(m, 103.0)) { vec3 x = pega(ct + vec2(m.y, -m.x)); if (luma(x) < 0.075 && d.y < 78.0) return x; }
		if (ponteiro(h, 97.0)) { vec3 x = pega(ct + h); if (luma(x) < 0.075 && d.y < 78.0) return x; }
		return c;
	}
	case 9: {  // ponteiro fino que anda aos trancos; forca = tamanho, extra negativo = anda para tras
		vec2 d = q - r.zw * 0.5;
		float s = floor(t) + smoothstep(0.0, 0.2, fract(t));
		vec2 h = gira(d, -sign(e) * s * 0.10472 + 1.57);
		return h.x > -4.0 && h.x < f && abs(h.y) < 0.75 ? vec3(0.32, 0.02, 0.02) : c;
	}
	case 10: {  // nuvens correndo; extra > 0 = brilho minimo, < 0 = cor minima
		float ph = fract(t);
		vec3 n1 = pega(p - vec2(round(f * (ph - 0.5) * 2.0 * bx), 0.0));
		vec3 n2 = pega(p - vec2(round(f * (fract(ph + 0.5) - 0.5) * 2.0 * bx), 0.0));
		if (e > 0.0) return min(l, min(luma(n1), luma(n2))) > e ? mix(n1, n2, abs(ph - 0.5) * 2.0) : c;
		vec3 mi = min(c, min(n1, n2));
		vec3 s = vec3(max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b)), max(n1.r, max(n1.g, n1.b)) - min(n1.r, min(n1.g, n1.b)), max(n2.r, max(n2.g, n2.b)) - min(n2.r, min(n2.g, n2.b)));
		return min(s.x, min(s.y, s.z)) > -e ? mix(n1, n2, abs(ph - 0.5) * 2.0) : c;
	}
	case 11:  // pulso de luz que sobe
		return c * (1.0 + f * sin(t + q.y * 0.05 + e) * smoothstep(0.08, 0.4, max(c.r, max(c.g, c.b))));
	case 12:  // flutua e brilha
		c = pega(p - vec2(0.0, round(f * sin(t + e) * bx * by)));
		return c * (1.0 + 0.3 * sin(t * 1.7 + e) * bx * by * smoothstep(0.12, 0.5, max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))));  // so o que tem cor
	case 13: {  // telao: ondas saindo do meio
		float n = sin(length(q - r.zw * 0.5) * 0.36 - t * 4.0 + e);
		return c * (1.0 + f * (0.4 + 0.6 * pisca) * n * smoothstep(0.06, 0.3, max(c.r, c.b)));
	}
	case 14: {  // janelas que apagam e acendem; extra = brilho minimo
		vec2 z = floor(p / vec2(5.0, 6.0));
		float h = hash(z);
		float viz = min(min(luma(pega(p + vec2(4, 0))), luma(pega(p - vec2(4, 0)))), min(luma(pega(p + vec2(0, 4))), luma(pega(p - vec2(0, 4)))));
		return l > e && viz < l * 0.4 && hash(z + floor(t + h * 7.0) * 1.7) < f ? c * 0.3 : c;  // so ponto claro cercado de escuro
	}
	case 15:  // relampago pintado: quase apagado ate chegar a vez dele
		return c * mix(1.0, 0.42 + 2.1 * raio * (abs(qual - e) < 0.5 ? 1.0 : 0.1), smoothstep(0.16, 0.4, c.r) * smoothstep(-0.02, 0.1, c.r - c.b * 0.8) * bx * by);
	case 16: {  // facho do farol: acende e some enquanto a lampada gira
		float g = smoothstep(0.1, 0.85, sin(t) * 0.5 + 0.5);
		vec3 n = vec3(0.012, 0.03, 0.075) + l * vec3(0.10, 0.17, 0.24);
		return mix(c, n, (1.0 - g) * smoothstep(-0.04, 0.10, c.r - c.b) * f);
	}
	case 17: {  // tanque com bolhas
		vec2 z = floor(vec2(q.x / 5.0, 0.0));
		float h = hash(z + float(k));
		float y = fract(u.y + t * (0.5 + h) + h * 5.0) * r.w;
		float b = step(length(vec2(mod(q.x + round(sin(t * 6.0 + h * 20.0)), 5.0) - 2.5, mod(y, r.w * 0.5) - 4.0)), 0.8 + h * 1.2);
		return c * (1.0 + 0.14 * sin(t * 3.0 + q.y * 0.09)) + b * by * step(c.r + 0.1, c.g) * vec3(0.25, 0.5, 0.25) * f;
	}
	case 18: {  // nevoa baixa
		float n = ruido(vec2(p.x * 0.013 - t, p.y * 0.05)) * 0.6 + ruido(vec2(p.x * 0.031 + t * 0.6, p.y * 0.11 + t * 0.4)) * 0.4;
		return mix(c, bruma, f * floor(smoothstep(0.3, 0.75, n) * 5.0) / 5.0 * by * smoothstep(0.0, 0.5, u.y));
	}
	case 19: {  // vapor subindo
		float w = mix(0.95, 0.35, u.y);
		float n = ruido(vec2(q.x * 0.13 + sin(q.y * 0.07 + t) * 0.8, q.y * 0.07 + t * 1.4));
		n *= smoothstep(w, w * 0.3, abs(u.x - 0.5) * 2.0) * smoothstep(0.0, 0.5, u.y) * smoothstep(1.0, 0.9, u.y);
		return mix(c, bruma, f * floor(smoothstep(0.2, 0.62, n) * 4.0) / 4.0);
	}
	case 20: {  // monitor: extra 1 rola o tracado, 0 so varre
		if (e > 0.5) c = pega(r.xy + vec2(mod(q.x + floor(t * 12.0), r.z), q.y));
		return c * (1.0 + f * smoothstep(5.0, 0.0, abs(q.y - fract(t * 0.35) * r.w * 1.4)));
	}
	case 22: {  // facho de sol com poeira
		float n = ruido(vec2((p.x - 396.0) / (1.0 + u.y * 0.35) * 0.09 + t * 0.35, t * 0.25));
		vec2 z = vec2(p.x, p.y - floor(t * 5.0));
		float po = step(0.9965, hash(z)) * step(0.35, fract(hash(z.yx) + t * 0.4));
		return c * (1.0 + f * (n - 0.5) * bx * by) + vec3(0.8, 0.65, 0.35) * po * bx * by;
	}
	case 23:  // galhos
		return pega(p + round(vec2(f * sin(t + p.y * 0.045 + p.x * 0.02), 0.6 * f * sin(t * 1.3 + p.x * 0.05)) * bx * by * (1.0 + agito)));
	case 24: {  // ouro que faisca
		vec2 z = floor(p / 9.0);
		float h = hash(z);
		vec2 d = abs(mod(p, 9.0) - 4.5);
		float s = pow(max(0.0, sin(t * (0.7 + h) + h * 40.0)), 24.0);
		return c + vec3(1.0, 0.85, 0.5) * f * s * step(0.55, h) * step(0.28, l) * step(min(d.x, d.y), 0.6) * step(d.x + d.y, 3.6 * s);
	}
	}
	return c;
}

void fragment() {
	float u = (UV.x - 0.5) * largo + 0.5;
	u = 1.0 - abs(1.0 - abs(u));
	vec2 p = floor(vec2(u, UV.y) * size) + 0.5;
	if (swirl.z > 0.0) {
		vec2 d = p - swirl.xy;
		float r = length(d);
		if (r < swirl.z) {
			float k = 1.0 - smoothstep(swirl.z * 0.55, swirl.z, r);
			float a = sin(tempo * swirl.w) * 0.55 * k * (1.0 - r / swirl.z);
			p = floor(swirl.xy + gira(d, a)) + 0.5;
		}
	}
	int k = int(texelFetch(mapa, ivec2(p), 0).r * 255.0 + 0.5);
	vec3 c = k > 0 ? vivo(p, k - 1) : pega(p);
	float hot = smoothstep(0.45, 0.9, max(c.r, max(c.g, c.b)));
	vec2 cell = floor(p / 48.0);
	float n = sin(tempo * (5.0 + mod(cell.x * 3.1 + cell.y * 1.7, 4.0)) + cell.x * 2.3 + cell.y * 4.1);
	c *= gain * (1.0 + hot * flicker * n) * (1.0 + raio * 0.35);
	c = mix(c, (luma(c) * 0.75 + c * 0.35) * tom * 1.25, tom_f) * (1.0 - escuro);
	if (onda.w > 0.0) {
		float d = length((p - onda.xy) * vec2(1.0, 1.15));
		float anel = floor(smoothstep(34.0, 0.0, abs(d - onda.z)) * 4.0) / 4.0;
		c += tom * onda.w * (anel * 0.55 * (0.35 + luma(c) * 2.0) + 0.10 * step(d, onda.z));
	}
	ALBEDO = c;
}
