shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, world_vertex_coords;

void vertex() {
	VERTEX += normalize(NORMAL) * 0.009;
}

void fragment() {
	ALBEDO = vec3(0.49, 0.46, 0.40);
}
