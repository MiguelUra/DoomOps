shader_type spatial;
render_mode unshaded, cull_back;

// Sombreado plano "Doom/Quake" hecho a mano: sin luces en runtime.
// El tono se calcula por normal de cara y se multiplica por un degradado de
// altura en las paredes que imita oclusión ambiental. Igual en cualquier GPU.

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform float uv_scale = 1.0;
uniform vec3 tint : source_color = vec3(1.0);

uniform float tone_top : hint_range(0.0, 2.0) = 1.0;
uniform float tone_bottom : hint_range(0.0, 2.0) = 0.22;
uniform float tone_side_lo : hint_range(0.0, 2.0) = 0.56;
uniform float tone_side_hi : hint_range(0.0, 2.0) = 0.80;

uniform float ao_strength : hint_range(0.0, 1.0) = 0.40;
uniform float ao_height = 3.2;

// 0 = normal, 1 = normales como color, 2 = debug de altura
uniform int debug_mode = 0;

varying vec3 world_normal;
varying vec3 world_pos;

void vertex() {
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(world_normal);

	if (debug_mode == 1) {
		ALBEDO = n * 0.5 + 0.5;
	} else {
		float tone;
		float ao = 1.0;
		if (n.y > 0.5) {
			tone = tone_top;
		} else if (n.y < -0.5) {
			tone = tone_bottom;
		} else {
			float s = dot(normalize(vec3(n.x, 0.0, n.z)), vec3(0.7071, 0.0, 0.7071));
			tone = mix(tone_side_lo, tone_side_hi, clamp(s * 0.5 + 0.5, 0.0, 1.0));
			// oscurece la base de las paredes, no los suelos
			ao = mix(1.0 - ao_strength, 1.0, clamp(world_pos.y / ao_height, 0.0, 1.0));
		}

		vec3 c = texture(albedo_tex, UV * uv_scale).rgb;
		ALBEDO = c * tint * tone * ao;
	}
}