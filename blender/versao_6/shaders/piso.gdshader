shader_type spatial;
render_mode specular_disabled;
// Piso em pixel art: recebe as sombras dos lutadores e reflete a pintura do fundo.
uniform sampler2D tile : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D paint : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile_m = 2.4;
uniform float wet = 0.3;
uniform vec3 board;   // x do centro, base (y) e z da pintura
uniform vec2 board_size;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 t = texture(tile, wp.xz / tile_m).rgb;
	float back = smoothstep(board.z + 5.0, board.z, wp.z);
	ALBEDO = t * tint * (1.0 - 0.55 * back);
	ROUGHNESS = 1.0;
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	v.y = -v.y;
	float d = (board.z - wp.z) / min(v.z, -0.01);
	vec3 q = wp + v * d;
	vec2 uv = vec2((q.x - board.x) / board_size.x + 0.5, 1.0 - (q.y - board.y) / board_size.y);
	uv.x += (t.r - 0.5) * 0.012;
	float in_b = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y);
	EMISSION = texture(paint, uv).rgb * in_b * wet * (0.35 + 0.65 * t.g);
}
