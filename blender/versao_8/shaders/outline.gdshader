shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 color : source_color = vec4(0.02, 0.02, 0.05, 1.0);
uniform float thickness = 0.011;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = color.rgb;
}
