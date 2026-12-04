shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

uniform vec4 paper : source_color;
uniform vec4 ink : source_color;
uniform vec4 chipped_edge : source_color;
uniform vec2 plank_axis = vec2(1.0, 0.0);
uniform vec2 board_size = vec2(2.65, 0.32);
uniform vec2 warp = vec2(0.0);
uniform float stone = 0.0;
uniform float salt = 0.22;

varying vec3 world_position;
varying vec3 local_normal;

float mark(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 mix_at = fract(point);
	mix_at = mix_at * mix_at * (3.0 - 2.0 * mix_at);
	return mix(
		mix(mark(cell), mark(cell + vec2(1.0, 0.0)), mix_at.x),
		mix(mark(cell + vec2(0.0, 1.0)), mark(cell + vec2(1.0, 1.0)), mix_at.x),
		mix_at.y
	);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_normal = NORMAL;
}

void fragment() {
	vec2 across = vec2(-plank_axis.y, plank_axis.x);
	vec2 point = vec2(dot(world_position.xz, plank_axis), dot(world_position.xz, across)) + warp;
	float course = floor(point.y / board_size.y);
	point.x += mix(mark(vec2(course, 1.4)) * board_size.x, mod(course, 2.0) * board_size.x * 0.5, stone);
	vec2 board = point / board_size;
	vec2 face = fract(board);
	vec2 joint = min(face, 1.0 - face) * board_size;
	float scuff = wash(point * vec2(3.0, 5.3));
	float seam = 1.0 - smoothstep(0.007, 0.018, min(joint.x, joint.y) + (scuff - 0.5) * 0.018);
	float cut_lip = (1.0 - smoothstep(0.02, 0.044, face.y * board_size.y)) * (1.0 - seam);
	float broad_wear = step(0.53, wash(point * vec2(0.88, 1.62)));
	float cuts = step(0.76, wash(point * vec2(7.3, 30.0) + vec2(scuff * 1.4, scuff * 2.4)));
	float stone_flakes = step(0.72, wash(point * vec2(8.0, 11.0) + scuff));
	float ink_amount = seam * 0.82 + mix(cuts, stone_flakes, stone) * 0.15;
	ink_amount += (1.0 - broad_wear) * salt * 0.65;
	ink_amount += mark(floor(board)) * 0.19;
	vec3 surface = mix(paper.rgb, ink.rgb, clamp(ink_amount, 0.0, 0.94));
	surface = mix(surface, chipped_edge.rgb, cut_lip * (0.07 + scuff * 0.24));
	vec3 end_grain = mix(ink.rgb, paper.rgb, 0.27 + wash(vec2(world_position.x + world_position.z, world_position.y) * vec2(15.0, 22.0)) * 0.11);
	ALBEDO = mix(end_grain, surface, smoothstep(0.4, 0.8, local_normal.y));
	EMISSION = ALBEDO * 0.14;
	ROUGHNESS = 1.0;
}
