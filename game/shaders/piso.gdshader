shader_type spatial;
render_mode specular_disabled;
// Piso em pixel art: recebe as sombras dos lutadores e reflete a pintura do fundo.
uniform sampler2D tile : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D paint : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile_m = 2.4;
uniform float wet = 0.3;
uniform int reflexo = 1;  // 0 sem, 1 nitido, 2 difuso com ondulacao
uniform vec3 board;   // x do centro, base (y) e z da pintura
uniform vec2 board_size;
uniform float tempo = 0.0;    // relogio da arena
uniform float chuva = 0.0;    // respingos
uniform float poca = 0.0;     // quanto o molhado se junta em pocas
uniform vec4 resto : source_color = vec4(0.0);  // petala, areia, serragem caida: cor e quantidade
uniform float pulso = 0.0;    // o reflexo respira com a luz da pintura
uniform vec3 tom : source_color = vec3(1.0);  // luz do Despertar, da suprema e do round decisivo
uniform float tom_f = 0.0;
uniform float escuro = 0.0;
uniform vec4 onda = vec4(0.0);  // anel de luz no chao: x, z, raio (metros) e forca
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

// fora da pintura, ela continua espelhada (igual ao fundo)
vec2 espelho(vec2 uv) {
	return vec2(1.0 - abs(1.0 - abs(uv.x)), uv.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 t = texture(tile, wp.xz / tile_m).rgb;
	float back = smoothstep(board.z + 5.0, board.z, wp.z);
	vec2 px = floor(wp.xz * 26.0) + 500.0;  // pixels do chao
	vec3 cor = t * tint;
	if (resto.a > 0.0) {
		float m = smoothstep(0.42, 0.72, ruido(px * 0.03)) * 0.8 + 0.2;
		vec2 z = floor(px / 2.0);
		cor = mix(cor, resto.rgb * (0.7 + 0.5 * hash(z + 7.0)), step(1.0 - resto.a * m, hash(z)) * step(0.3, hash(px)));
	}
	cor = mix(cor, dot(cor, vec3(0.3, 0.59, 0.11)) * tom * 1.6, tom_f * 0.7) * (1.0 - escuro * 0.8);
	ALBEDO = cor * (1.0 - 0.55 * back);
	EMISSION = vec3(0.0);
	ROUGHNESS = 1.0;
	if (reflexo > 0) {
		vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
		v.y = -v.y;
		float d = (board.z - wp.z) / min(v.z, -0.01);
		vec3 q = wp + v * d;
		vec2 uv = vec2((q.x - board.x) / board_size.x + 0.5, 1.0 - (q.y - board.y) / board_size.y);
		uv.x += (t.r - 0.5) * 0.012;
		float in_b = step(-0.3, uv.x) * step(uv.x, 1.3) * step(0.0, uv.y);
		vec3 r = texture(paint, espelho(uv)).rgb;
		if (reflexo == 2) {
			// quanto mais longe do ponto refletido, mais espalhado; a agua ondula devagar
			uv.x += sin(wp.z * 4.5 + TIME * 1.1 + sin(wp.x * 1.3)) * 0.0016;
			vec2 e = vec2(0.0014, 0.0032) * clamp(d * 0.12, 0.25, 1.6);
			r = vec3(0.0);
			float soma = 0.0;
			for (int y = -7; y <= 7; y++) {
				for (int x = -1; x <= 1; x++) {
					float k = exp(-0.04 * float(y * y) - 0.5 * float(x * x));
					r += texture(paint, espelho(uv + e * vec2(float(x), float(y)))).rgb * k;
					soma += k;
				}
			}
			float raso = pow(1.0 - clamp(v.y, 0.0, 1.0), 3.0);  // olhar rente ao chao reflete mais
			r = r / soma * (0.95 + 0.55 * raso);
		}
		float molha = wet * (0.35 + 0.65 * t.g);
		if (poca > 0.0) {
			molha *= 1.0 + poca * (floor(smoothstep(0.4, 0.62, ruido(px * 0.024 + 9.0)) * 3.0) / 3.0 * 1.5 - 0.5);
		}
		EMISSION = r * in_b * molha * (1.0 + pulso) * (1.0 - escuro);
	}
	if (chuva > 0.0) {
		vec2 z = floor(px / 14.0);
		float h = hash(z);
		float vz = tempo * 1.5 + h * 9.0;
		float h2 = hash(z + floor(vz));
		float d = length(mod(px, 14.0) - 7.0 - vec2(h2 - 0.5, fract(h2 * 7.0) - 0.5) * 5.0);
		float a = fract(vz);
		EMISSION += vec3(0.35, 0.45, 0.6) * step(h2, chuva) * step(abs(d - a * 5.0), 0.55) * (1.0 - a) * 0.55 * (1.0 - back);
	}
	if (onda.w > 0.0) {
		float d = length((wp.xz - onda.xy) * vec2(1.0, 1.6));
		EMISSION += tom * onda.w * floor(smoothstep(1.0, 0.0, abs(d - onda.z)) * 4.0) / 4.0 * (0.12 + 0.5 * t);
	}
}
