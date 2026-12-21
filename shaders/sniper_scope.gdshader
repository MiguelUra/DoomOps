shader_type canvas_item;
render_mode unshaded;

uniform int sight_style = 0;

void fragment() {
	vec2 view_size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 p = (SCREEN_UV - 0.5) * view_size / min(view_size.x, view_size.y);
	float radius = length(p);
	float outer = smoothstep(0.395, 0.409, radius);
	float rim = smoothstep(0.375, 0.398, radius) * (1.0 - outer);
	if (sight_style == 2) {
		outer = smoothstep(0.450, 0.462, radius);
		rim = smoothstep(0.435, 0.452, radius) * (1.0 - outer);
	}

	vec2 d = abs(p);
	float horizontal = 1.0 - smoothstep(0.00065, 0.0015, d.y);
	float vertical = 1.0 - smoothstep(0.00065, 0.0015, d.x);
	float lines = max(horizontal, vertical) * (1.0 - smoothstep(0.368, 0.379, radius));
	float posts = max((1.0 - smoothstep(0.0015, 0.0028, d.y)) * smoothstep(0.17, 0.19, d.x),
		(1.0 - smoothstep(0.0015, 0.0028, d.x)) * smoothstep(0.17, 0.19, d.y));
	float reticle = max(lines, posts * (1.0 - outer));
	float dot = 1.0 - smoothstep(0.0014, 0.0027, radius);
	if (sight_style == 1) {
		float ring = 1.0 - smoothstep(0.001, 0.0025, abs(radius - 0.040));
		float bars = max(horizontal, vertical) * smoothstep(0.053, 0.064, radius)
			* (1.0 - smoothstep(0.107, 0.113, radius));
		reticle = max(ring, bars);
	} else if (sight_style == 2) {
		float ring = (1.0 - smoothstep(0.0012, 0.0028, abs(radius - 0.042)))
			* (1.0 - smoothstep(0.029, 0.037, p.y));
		float posts_short = horizontal * smoothstep(0.071, 0.075, d.x)
			* (1.0 - smoothstep(0.101, 0.106, d.x));
		float stem = vertical * smoothstep(0.021, 0.025, p.y)
			* (1.0 - smoothstep(0.051, 0.056, p.y));
		reticle = max(ring, max(posts_short, stem));
	}
	vec3 tint = mix(vec3(0.035, 0.043, 0.043), vec3(0.86, 0.24, 0.14), dot);
	COLOR = vec4(tint, max(max(outer, rim * 0.72), max(reticle * 0.9, dot)));
}
