shader_type canvas_item;
render_mode unshaded;

// Use the glyph's silhouette at the chosen ink color even when the font
// supplies a precolored glyph bitmap.
uniform vec4 ink : source_color = vec4(0.13, 0.11, 0.15, 1.0);

void fragment() {
	COLOR = vec4(ink.rgb, COLOR.a * ink.a);
}
