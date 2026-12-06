shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform bool surging = false;

void fragment() {
	vec2 flow = UV * vec2(8.0, 6.0);
	flow.y += TIME * (surging ? 4.3 : 0.7);
	float strips = fract(floor(flow.x) * 0.63 + floor(flow.y) * 0.37);
	float foam = step(0.66, strips) * (1.0 - step(0.18, fract(flow.y + fract(flow.x) * 0.32)));
	vec3 ink = vec3(0.115, 0.143, 0.145);
	vec3 lit = vec3(0.83, 0.76, 0.60);
	ALBEDO = mix(ink, lit, foam * (surging ? 0.92 : 0.34));
}
