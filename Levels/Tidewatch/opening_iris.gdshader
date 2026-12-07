shader_type canvas_item;
render_mode unshaded;

uniform vec2 center = vec2(0.5);
uniform float progress = 0.0;

void fragment() {
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	float distance_from_rook = length((UV - center) * aspect);
	float farthest_corner = length(max(center, 1.0 - center) * aspect);
	float edge = 1.5 * SCREEN_PIXEL_SIZE.y;
	float radius = mix(0.145, farthest_corner + edge, smoothstep(0.0, 1.0, progress));
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(radius - edge, radius, distance_from_rook));
}
