shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 view_size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = (SCREEN_UV - 0.5) * view_size / min(view_size.x, view_size.y);
	float radius = length(p);
	float outer = smoothstep(0.395, 0.409, radius);
	float rim = smoothstep(0.375, 0.398, radius) * (1.0 - outer);

	vec2 d = abs(p);
	float horizontal = 1.0 - smoothstep(0.00065, 0.0015, d.y);
	float vertical = 1.0 - smoothstep(0.00065, 0.0015, d.x);
	float lines = max(horizontal, vertical) * (1.0 - smoothstep(0.368, 0.379, radius));
	float posts = max((1.0 - smoothstep(0.0015, 0.0028, d.y)) * smoothstep(0.17, 0.19, d.x),
		(1.0 - smoothstep(0.0015, 0.0028, d.x)) * smoothstep(0.17, 0.19, d.y));
	float reticle = max(lines, posts * (1.0 - outer));
	float dot = 1.0 - smoothstep(0.0014, 0.0027, radius);
	vec3 tint = mix(vec3(0.035, 0.043, 0.043), vec3(0.86, 0.24, 0.14), dot);
	COLOR = vec4(tint, max(max(outer, rim * 0.72), max(reticle * 0.9, dot)));
}
