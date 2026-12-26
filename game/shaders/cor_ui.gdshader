shader_type canvas_item;
// Desenho de lutador na interface com a cor de roupa escolhida.
#include "cores.gdshaderinc"

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(veste(t.rgb), t.a);
}
