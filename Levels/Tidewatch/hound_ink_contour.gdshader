shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, world_vertex_coords;

void vertex() {
	VERTEX += normalize(NORMAL) * 0.017;
}

void fragment() {
	ALBEDO = vec3(0.004);
}
