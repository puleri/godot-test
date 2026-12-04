shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec4 harbor_ink : source_color = vec4(0.45, 0.49, 0.48, 1.0);
uniform vec4 bloom : source_color = vec4(0.78, 0.76, 0.65, 1.0);
uniform vec4 broken_glint : source_color = vec4(0.90, 0.85, 0.70, 1.0);

varying vec2 harbor;

float mark(vec2 point) {
	return fract(sin(dot(point, vec2(58.81, 171.56))) * 43758.5453);
}

void vertex() {
	harbor = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Two open wedges catch the paper tone. The intervening quays sit in cool ink.
	float west = exp(-pow((harbor.x + 16.0 + (harbor.y - 4.0) * 0.35) / 8.0, 2.0));
	float east = exp(-pow((harbor.x - 22.2 - (harbor.y - 6.0) * 0.58) / 7.4, 2.0));
	float lagoon = max(east, west * 0.84);
	lagoon *= smoothstep(-7.0, 5.0, harbor.y);
	float streak_y = harbor.y * 5.2 + sin(harbor.x * 0.68) * 0.28;
	float row = floor(streak_y);
	float stagger = mark(vec2(row, 14.0));
	float streak_x = harbor.x * (0.88 + stagger * 0.85) + stagger * 17.0;
	float plate = mark(vec2(floor(streak_x), row));
	float point = abs(fract(streak_x) - 0.5) * 2.0;
	float taper = min(point * 0.10 + stagger * 0.16, 0.29);
	float edge = abs(fract(streak_y + TIME * 0.17) - 0.5);
	float ripple = (1.0 - smoothstep(0.11 - taper * 0.33, 0.14 - taper * 0.33, edge)) *
		(1.0 - smoothstep(0.55, 0.94, point));
	float glint = ripple * step(0.82, plate) * (0.14 + lagoon * 0.43);
	float ink = ripple * (1.0 - step(0.61, plate)) * 0.085;
	vec3 wash = mix(harbor_ink.rgb, bloom.rgb, lagoon * 0.77);
	ALBEDO = mix(wash, broken_glint.rgb, glint) * (1.0 - ink);
}
