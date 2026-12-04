shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Independent pitches prevent the separated tongues from moving in lockstep.
uniform vec4 flame_ink : source_color = vec4(0.78, 0.26, 0.11, 1.0);
uniform float movement = 1.0;

void vertex() {
	float phase = VERTEX.x * 2.1 + VERTEX.z * 3.0;
	float flicker = sin(TIME * 5.2 + phase) + 0.3 * cos(TIME * 11.4 - phase);
	VERTEX.x += flicker * 0.12 * movement;
	VERTEX.y += flicker * 0.08 * movement;
}

void fragment() {
	ALBEDO = flame_ink.rgb;
}
