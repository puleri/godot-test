shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec4 ink : source_color = vec4(0.165, 0.165, 0.169, 1.0);
uniform vec4 paper : source_color = vec4(0.761, 0.741, 0.718, 1.0);
uniform bool light_surface = false;

void fragment() {
	vec3 facing = normalize(NORMAL);
	float lit = dot(facing, normalize(vec3(-0.58, 0.79, 0.28)));
	float edge = abs(facing.z);
	ALBEDO = (light_surface || lit > 0.55 || edge < 0.28) ? paper.rgb : ink.rgb;
}
