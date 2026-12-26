// Toon em duas faixas com sombra fria, textura opcional (rosto), mascara de brilho (olhos),
// contorno de luz (rim) e um reflexo duro opcional para o cabelo.
uniform vec4 albedo : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_albedo_tex = false;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform sampler2D emission_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_emission_tex = false;
uniform vec4 rim_color : source_color = vec4(1.0);
uniform float rim_amount = 0.35;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash = 0.0;
uniform float shade_floor = 0.32;
uniform vec4 shadow_tint : source_color = vec4(0.9, 0.86, 1.12, 1.0);
uniform float spec_amount = 0.0;
// compensa a luz de preenchimento dos personagens (evita estourar pele e roupas claras)
uniform float light_gain = 0.85;

void fragment() {
	vec3 base = albedo.rgb;
	if (use_albedo_tex) {
		base *= texture(albedo_tex, UV).rgb;
	}
	ALBEDO = mix(base, flash_color.rgb, flash);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	rim = smoothstep(0.6, 0.8, rim);
	vec3 em = emission.rgb * emission_energy;
	if (use_emission_tex) {
		em *= texture(emission_tex, UV).rgb;
	}
	EMISSION = em + flash_color.rgb * flash * 1.5 + rim * rim_color.rgb * rim_amount;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.0, 0.05, ndl) * smoothstep(0.35, 0.45, ATTENUATION);
	// luz que vem por tras quase nao soma no lado escuro (evita estourar com muitas luzes)
	float side = smoothstep(-0.5, 0.1, ndl);
	vec3 band = mix(vec3(shade_floor) * shadow_tint.rgb * side, vec3(1.0), lit);
	DIFFUSE_LIGHT += band * LIGHT_COLOR * min(ATTENUATION * 3.0, 1.0) * light_gain / PI;
	if (spec_amount > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float s = smoothstep(0.98, 0.99, dot(NORMAL, h)) * lit;
		SPECULAR_LIGHT += s * spec_amount * (ALBEDO * 0.6 + vec3(0.4)) * LIGHT_COLOR * min(ATTENUATION * 3.0, 1.0);
	}
}
