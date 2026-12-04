shader_type spatial;
render_mode specular_disabled;

uniform vec4 stone : source_color = vec4(0.67, 0.69, 0.73, 1.0);
uniform vec4 edge_ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec2 course_size = vec2(1.15, 0.58);
uniform float joint_width = 0.025;
uniform bool laid_in_courses = true;

varying vec3 world_position;
varying float upward_face;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upward_face = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
}

float course_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(71.72, 19.35))) * 43758.5453);
}

void fragment() {
	float face = 1.0;
	float variation = 1.0;
	if (laid_in_courses) {
		vec2 laid = world_position.xz / course_size;
		laid.x += course_hash(vec2(floor(laid.y), 4.0)) * 0.8;
		vec2 tile_uv = fract(laid);
		float worn_joint = joint_width * mix(0.74, 1.17, course_hash(floor(laid)));
		vec2 margin = min(tile_uv, 1.0 - tile_uv) * course_size;
		float distance_to_joint = min(margin.x, margin.y);
		float sampling_width = max(fwidth(distance_to_joint), 0.003);
		face = smoothstep(worn_joint - sampling_width, worn_joint + sampling_width, distance_to_joint);
		variation = mix(0.88, 1.11, course_hash(floor(laid)));
	}
	float upper = smoothstep(0.40, 0.78, upward_face);
	ALBEDO = stone.rgb * mix(0.50, variation * mix(0.48, 1.0, face), upper);
	ROUGHNESS = 0.82;
	// Permits a narrow trim highlight. Floors and treads leave it black.
	EMISSION = edge_ink.rgb * upper;
}
