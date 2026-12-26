shader_type canvas_item;
// Pixel art nitido em qualquer escala, com luz de contorno, escurecimento e brilho que passa.

uniform vec4 tinta : source_color = vec4(1.0);
uniform vec4 contorno : source_color = vec4(0.4, 0.95, 1.0, 0.0); // luz na borda; alfa = forca
uniform vec2 luz = vec2(0.0, -1.0);  // de onde vem a luz de contorno, em pixels da arte
uniform float some_de = 2.0;         // altura (0 a 1) em que comeca a sumir na nevoa
uniform float some_ate = 2.1;
uniform vec4 nevoa : source_color = vec4(0.02, 0.04, 0.11, 1.0);
uniform float some_lado = 0.0;        // 1 = esfuma o canto direito de baixo (manga cortada da Sineira)
uniform float brilho = -1.0;         // posicao da faixa de luz do logo (0 a 1); fora disso, nada
uniform float claro = 0.0;           // 1 = silhueta branca

void fragment() {
	vec2 tam = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = UV * tam;
	vec2 borda = floor(px + 0.5);
	px = borda + clamp((px - borda) / max(fwidth(px), vec2(0.0001)), -0.5, 0.5);
	vec4 c = texture(TEXTURE, px / tam);
	c.rgb *= tinta.rgb;
	if (contorno.a > 0.0) {
		vec2 cel = (floor(UV * tam) + 0.5) / tam;
		float a1 = texture(TEXTURE, cel + luz / tam).a;
		float a2 = texture(TEXTURE, cel + luz * 2.0 / tam).a;
		c.rgb = mix(c.rgb, contorno.rgb, contorno.a * max(1.0 - a1, (1.0 - a2) * 0.55));
	}
	c.rgb = mix(c.rgb, nevoa.rgb, smoothstep(some_de, some_ate, UV.y) * nevoa.a);
	c.a *= 1.0 - smoothstep(mix(some_de, some_ate, 0.7), some_ate, UV.y);
	c.a *= 1.0 - some_lado * smoothstep(0.84, 0.99, UV.x) * smoothstep(0.58, 0.66, UV.y);
	float f = UV.x + UV.y * 0.12;
	c.rgb += vec3(0.75, 0.85, 0.9) * smoothstep(0.045, 0.0, abs(f - brilho)) * step(0.35, max(c.r, c.b));
	c.rgb = mix(c.rgb, vec3(0.85, 1.0, 1.0), claro);
	COLOR = vec4(c.rgb, c.a * tinta.a * COLOR.a);
}
