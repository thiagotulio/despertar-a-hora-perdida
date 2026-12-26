shader_type canvas_item;
render_mode blend_add;
// Clarao redondo com raios que giram devagar, e um anel que se abre a cada badalada.

uniform vec4 cor : source_color = vec4(0.3, 0.9, 1.0, 1.0);
uniform float forca = 0.5;
uniform float raios = 0.0;
uniform float tempo = 0.0;
uniform float anel = 0.0; // 0 a 1; 0 e 1 = sem anel

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float a = atan(p.y, p.x);
	float q = max(0.0, 1.0 - d);
	float v = q * q * forca;
	float ra = sin(a * 9.0 + tempo * 0.11) * sin(a * 5.0 - tempo * 0.07);
	v += raios * smoothstep(0.35, 1.0, ra) * q * smoothstep(0.05, 0.35, d);
	v += smoothstep(0.03, 0.0, abs(d - anel)) * (1.0 - anel) * step(0.001, anel) * 0.8;
	COLOR = vec4(cor.rgb * v * COLOR.a, 1.0);
}
