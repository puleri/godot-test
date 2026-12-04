shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D city_paint : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	// Keep the distant painted streets below the brightest parts of the print grade.
	vec3 town = texture(city_paint, UV).rgb * 0.84;
	float coast = 1.0 - smoothstep(0.87, 1.0, UV.y);
	float edges = smoothstep(0.0, 0.06, UV.x) * (1.0 - smoothstep(0.94, 1.0, UV.x));
	ALBEDO = town;
	ALPHA = coast * edges;
}
