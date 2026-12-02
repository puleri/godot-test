shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 pixel_size = max(fwidth(UV), vec2(0.00001));
	vec2 size = 1.0 / pixel_size;
	vec2 p = UV * size;
	float x = clamp(UV.x, 0.0, 1.0);
	float y = clamp(UV.y, 0.0, 1.0);

	// Long angled cuts and irregular notches give each panel a hand-cut silhouette.
	// Asymmetric fractured edges. Points remain in the padding around the text.
	float notch_top_a = max(0.0, 1.0 - abs(x - 0.24) / 0.028);
	float notch_top_b = max(0.0, 1.0 - abs(x - 0.67) / 0.018);
	float notch_bottom_a = max(0.0, 1.0 - abs(x - 0.40) / 0.024);
	float notch_bottom_b = max(0.0, 1.0 - abs(x - 0.83) / 0.035);
	float top = mix(2.0, 6.0, x) + 8.0 * notch_top_a + 5.0 * notch_top_b;
	float bottom = mix(6.0, 2.0, x) + 7.0 * notch_bottom_a + 8.0 * notch_bottom_b;
	float left = mix(12.0, 2.0, y) + 5.0 * max(0.0, 1.0 - abs(y - 0.58) / 0.17);
	float right = mix(3.0, 14.0, y) + 5.0 * max(0.0, 1.0 - abs(y - 0.35) / 0.15);
	float edge = min(min(p.x - left, size.x - p.x - right), min(p.y - top, size.y - p.y - bottom));
	float mask = step(0.0, edge);
	// The paper tone matches the white-light output of the print shader.
	vec3 paper = vec3(0.94509804, 0.90196078, 0.8);
	COLOR = vec4(paper, mask);
}
