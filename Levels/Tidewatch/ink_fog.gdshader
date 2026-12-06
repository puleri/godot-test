shader_type canvas_item;
render_mode unshaded;

uniform sampler2D graded_world : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 origin_uv = vec2(0.5);
uniform vec2 units_across_view = vec2(12.0, 7.0);
uniform vec2 closed_edges = vec2(-1000000.0, 1000000.0);
uniform vec2 transition_edges = vec2(-1000000.0, 1000000.0);
uniform vec2 transition_density = vec2(0.0);
uniform vec4 ink : source_color = vec4(0.102, 0.096, 0.090, 1.0);

float pigment(vec2 point) {
	vec3 p = fract(vec3(point.xyx) * vec3(0.1031, 0.11369, 0.13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float ink_wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	float top = mix(pigment(cell), pigment(cell + vec2(1, 0)), blend.x);
	float bottom = mix(pigment(cell + vec2(0, 1)), pigment(cell + 1.0), blend.x);
	return mix(top, bottom, blend.y);
}

float haze_edge(float distance_to_jamb, float drift) {
	return smoothstep(-0.35, 0.50, distance_to_jamb + drift);
}

void fragment() {
	// Keep the haze fixed to the quay during the camera's peek movement.
	vec2 quay = (UV - origin_uv) * units_across_view;
	float drift = (ink_wash(quay * vec2(2.8, 2.1)) - 0.5) * 0.30;
	float closed = max(haze_edge(closed_edges.x - quay.x, drift), haze_edge(quay.x - closed_edges.y, drift));
	float easing = max(
		haze_edge(transition_edges.x - quay.x, drift) * transition_density.x,
		haze_edge(quay.x - transition_edges.y, drift) * transition_density.y
	);
	float haze = max(closed, easing);
	if (haze < 0.002) {
		COLOR = vec4(0.0);
	} else {
		// Bring the room into focus as the haze lifts, including along the jamb.
		float softness = sqrt(haze);
		vec3 room = mix(textureLod(graded_world, SCREEN_UV, 3.8 * softness).rgb,
			textureLod(graded_world, SCREEN_UV, 5.0 * softness).rgb, 0.32);
		float mottling = ink_wash(quay * vec2(1.45, 1.9));
		vec3 wash = ink.rgb + vec3((mottling - 0.35) * 0.026);
		COLOR = vec4(mix(room, wash, haze * 0.62), 1.0);
	}
}
