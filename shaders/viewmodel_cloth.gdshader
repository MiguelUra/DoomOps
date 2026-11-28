shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 cloth_position;

void vertex() {
	cloth_position = VERTEX;
}

void fragment() {
	vec3 cloth = cloth_position * 1450.0;
	float weave = sin(cloth.x + cloth.z * 0.71) * sin(cloth.y - cloth.z * 0.64);
	float crease = sin(cloth_position.z * 162.0 + sin(cloth_position.x * 240.0) * 0.65);
	ALBEDO = COLOR.rgb * (1.0 + weave * 0.020 + crease * 0.026);
}
