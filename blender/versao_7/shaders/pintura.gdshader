shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
// Fundo pintado da arena: luzes quentes tremem, um ponto pode girar (portal) e outro pulsar.
uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform vec2 size = vec2(792.0, 336.0);
uniform vec4 swirl = vec4(0.0);  // x, y, raio (pixels), velocidade
uniform float flicker = 0.0;
uniform float gain = 1.0;

void fragment() {
	vec2 p = floor(UV * size) + 0.5;
	if (swirl.z > 0.0) {
		vec2 d = p - swirl.xy;
		float r = length(d);
		float k = 1.0 - smoothstep(swirl.z * 0.55, swirl.z, r);
		float a = sin(TIME * swirl.w) * 0.55 * k * (1.0 - r / swirl.z);
		p = swirl.xy + mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
	}
	vec3 c = texture(tex, (floor(p) + 0.5) / size).rgb;
	float hot = smoothstep(0.45, 0.9, max(c.r, max(c.g, c.b)));
	vec2 cell = floor(p / 48.0);
	float n = sin(TIME * (5.0 + mod(cell.x * 3.1 + cell.y * 1.7, 4.0)) + cell.x * 2.3 + cell.y * 4.1);
	ALBEDO = c * gain * (1.0 + hot * flicker * n);
}
