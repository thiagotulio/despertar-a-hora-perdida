shader_type spatial;
// Lutador desenhado: pixels nitidos sem tremer, contorno de luz da arena, brilho nos rastros e clarao ao apanhar.
render_mode unshaded, cull_disabled, alpha_to_coverage;

uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
uniform vec2 grid = vec2(8.0, 8.0);
uniform vec2 cell = vec2(0.0);
uniform float flip = 1.0;
uniform float flash = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 rim_color : source_color = vec3(1.0);
uniform float rim_side = 1.0;      // lado de onde vem a luz da arena, na tela
uniform float rim_amount = 0.5;
uniform vec3 glow_color : source_color = vec3(1.0);
uniform float aura = 0.0;
uniform float ghost = 0.0;         // 1 = eco: silhueta translucida na cor do dono

uniform float frozen = 0.0;        // parado no tempo: cinza azulado
uniform float fade = 1.0;          // rastro que se desfaz em pixels

const vec2 SIZE = vec2(256.0, 224.0);

float alpha_at(vec2 px) {
	px = clamp(px, vec2(0.5), SIZE - 0.5);
	return texture(atlas, (cell + px / SIZE) / grid).a;
}

void fragment() {
	vec2 uv = UV;
	if (flip < 0.0) { uv.x = 1.0 - uv.x; }
	vec2 px = uv * SIZE;
	vec2 seam = floor(px + 0.5);
	vec2 q = clamp(seam + clamp((px - seam) / max(fwidth(px), vec2(1e-4)), -0.5, 0.5), vec2(0.5), SIZE - 0.5);
	vec4 t = texture(atlas, (cell + q / SIZE) / grid);
	vec3 c = t.rgb / max(t.a, 0.001);
	float hi = max(c.r, max(c.g, c.b));
	float lo = min(c.r, min(c.g, c.b));
	// contorno iluminado: pixel com vazio do lado da luz
	float open_side = 1.0 - min(alpha_at(px + vec2(rim_side * flip * 3.0, 0.0)), alpha_at(px + vec2(rim_side * flip * 2.0, -2.0)));
	float up = 1.0 - alpha_at(px + vec2(0.0, -3.0));
	float rim = clamp(open_side + up * 0.5, 0.0, 1.0) * smoothstep(0.08, 0.35, hi);
	// rastros e laminas: claros e da cor do lutador
	float same = dot(normalize(c + 0.001), normalize(glow_color + 0.001));
	float glow = smoothstep(0.93, 0.985, same) * smoothstep(0.72, 0.9, hi) * smoothstep(0.35, 0.6, hi - lo);
	float ground = mix(0.72, 1.0, smoothstep(0.0, 0.45, 1.0 - uv.y));
	vec3 lit = c * tint * ground + rim_color * rim * rim_amount * (0.35 + c);
	lit = mix(lit, c * 1.35, glow);
	lit += glow_color * aura * (open_side + up) * 0.28;
	lit = mix(lit, vec3(1.05), flash);
	lit = mix(lit, glow_color * (0.25 + hi * 1.1 + (open_side + up) * 0.9), ghost);
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	lit = mix(lit, vec3(0.35, 0.55, 0.8) * (0.25 + grey * 1.3), frozen);
	vec2 cellpx = floor(px / 2.0);
	if (fade < 1.0 && fract(sin(dot(cellpx, vec2(12.9898, 78.233))) * 43758.5453) > fade) { discard; }
	ALBEDO = lit;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = px;
}
