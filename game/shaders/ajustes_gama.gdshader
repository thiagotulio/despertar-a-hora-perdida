shader_type canvas_item;
// Brilho da tela: clareia ou escurece tudo, inclusive os menus, sem mexer no preto e no branco.
uniform sampler2D quadro : hint_screen_texture, filter_nearest, repeat_disable;
uniform float expoente = 1.0;

void fragment() {
	COLOR = vec4(pow(texture(quadro, SCREEN_UV).rgb, vec3(expoente)), 1.0);
}
