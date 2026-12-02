shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

uniform vec4 paper : source_color;
uniform vec4 ink : source_color;
uniform float grain = 0.23;
uniform float ash_fill = 0.16;

varying vec3 position_world;
varying vec3 normal_world;

float mark(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 plane = vec2(position_world.x + position_world.z * 0.86, position_world.y + position_world.z * abs(normal_world.y));
	vec2 warped = plane + vec2(sin(plane.y * 1.6), sin(plane.x * 2.7)) * 0.17;
	float wash = mark(floor(warped * vec2(3.1, 1.8)));
	float pin = mark(floor(warped * vec2(27.0, 11.0)));
	float patch = smoothstep(0.47, 0.55, wash) * grain;
	float speck = step(0.88, pin) * grain * 0.34;
	ALBEDO = mix(paper.rgb, ink.rgb, patch + speck);
	EMISSION = ALBEDO * ash_fill;
	ROUGHNESS = 1.0;
}
