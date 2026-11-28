shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 part_position;

void vertex() {
	part_position = VERTEX;
}

void fragment() {
	vec3 cell = floor(part_position * 730.0);
	float grain = fract(sin(dot(cell, vec3(12.9898, 78.233, 39.425))) * 43758.5453);
	float wear = smoothstep(0.78, 1.0, grain) * 0.055;
	ALBEDO = COLOR.rgb * (0.98 + wear + grain * 0.032);
}
