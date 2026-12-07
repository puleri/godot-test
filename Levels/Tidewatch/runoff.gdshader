shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform bool surging = false;
varying vec3 surface_position;

void vertex() {
	surface_position = VERTEX;
}

void fragment() {
	vec2 flow = surface_position.xz * vec2(1.45, 3.0);
	flow.y += TIME * (surging ? 4.3 : 0.7);
	float strips = fract(floor(flow.x) * 0.63 + floor(flow.y) * 0.37);
	float foam = step(0.66, strips) * (1.0 - step(0.18, fract(flow.y + fract(flow.x) * 0.32)));
	float crest = smoothstep(0.032, 0.086, surface_position.y)
		* smoothstep(1.20, 1.34, surface_position.z);
	vec3 ink = mix(vec3(0.039, 0.036, 0.031), vec3(0.072, 0.067, 0.054), strips);
	vec3 lit = vec3(0.55, 0.46, 0.34);
	float froth = max(foam * (surging ? 0.88 : 0.25), crest * (surging ? 0.70 : 0.18));
	ALBEDO = mix(ink, lit, froth);
}
