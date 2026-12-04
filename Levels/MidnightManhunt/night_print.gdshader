shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;

uniform vec4 ink : source_color = vec4(0.095, 0.085, 0.105, 1.0);
uniform vec4 paper : source_color = vec4(0.64, 0.57, 0.45, 1.0);

void fragment() {
	ALBEDO = vec3(1.0);
	EMISSION = ink.rgb;
}

void light() {
	float lit = (LIGHT_IS_DIRECTIONAL ? 0.0 : 1.0) * max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * max(max(LIGHT_COLOR.r, LIGHT_COLOR.g), LIGHT_COLOR.b);
	DIFFUSE_LIGHT = max(DIFFUSE_LIGHT, (paper.rgb - ink.rgb) * step(0.32, lit));
}
