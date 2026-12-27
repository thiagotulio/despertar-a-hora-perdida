shader_type canvas_item;
// Desenho de lutador na interface com a cor de roupa escolhida.
#include "cores.gdshaderinc"

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 c = veste(t.rgb);
	if (cor_n < 0) {  // reflexo: o mesmo fio de luz fria da luta
		vec2 d = TEXTURE_PIXEL_SIZE * 2.0;
		float borda = 1.0 - min(min(texture(TEXTURE, UV + vec2(d.x, 0.0)).a, texture(TEXTURE, UV - vec2(d.x, 0.0)).a), min(texture(TEXTURE, UV + vec2(0.0, d.y)).a, texture(TEXTURE, UV - vec2(0.0, d.y)).a));
		c = mix(c, vec3(0.30, 0.72, 1.0), borda * 0.75);
	}
	COLOR = vec4(c, t.a);
}
