shader_type spatial;
render_mode unshaded, cull_back;

// Sombreado plano "Doom/Quake" hecho a mano: sin luces en runtime.
// El tono se calcula por normal de cara y se multiplica por un degradado de
// altura en las paredes que imita oclusión ambiental. Igual en cualquier GPU.

uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap, repeat_enable;
uniform float uv_scale = 1.0;
uniform vec3 tint : source_color = vec3(1.0);

uniform float tone_top : hint_range(0.0, 2.0) = 1.0;
uniform float tone_bottom : hint_range(0.0, 2.0) = 0.22;
uniform float tone_side_lo : hint_range(0.0, 2.0) = 0.56;
uniform float tone_side_hi : hint_range(0.0, 2.0) = 0.80;

uniform vec2 light_direction_xz = vec2(0.7071, 0.7071);
uniform sampler2D ground_shadow_mask : filter_linear, repeat_disable;
uniform vec4 ground_shadow_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float ground_shadow_strength = 0.0;

uniform float ao_strength : hint_range(0.0, 1.0) = 0.40;
uniform float ao_height = 3.2;

// 0 = normal, 1 = normales como color, 2 = debug de altura
uniform int debug_mode = 0;

varying vec3 world_normal;
varying vec3 world_pos;
varying vec3 local_normal;
varying vec3 local_pos;

void vertex() {
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_normal = NORMAL;
	local_pos = VERTEX;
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
			float s = dot(normalize(vec3(n.x, 0.0, n.z)), vec3(light_direction_xz.x, 0.0, light_direction_xz.y));
			tone = mix(tone_side_lo, tone_side_hi, clamp(s * 0.5 + 0.5, 0.0, 1.0));
			// oscurece la base de las paredes, no los suelos
			ao = mix(1.0 - ao_strength, 1.0, clamp(world_pos.y / ao_height, 0.0, 1.0));
		}

		vec3 axis = abs(local_normal);
		vec2 tile_uv = axis.y > 0.5 ? local_pos.xz
			: vec2(axis.x > 0.5 ? local_pos.z : local_pos.x, -local_pos.y);
		vec3 c = texture(albedo_tex, tile_uv * uv_scale).rgb;
		float shadow = 0.0;
		if (ground_shadow_strength > 0.0 && n.y > 0.8 && abs(world_pos.y) < 0.08) {
			vec2 uv = (world_pos.xz - ground_shadow_area.xy) / ground_shadow_area.zw;
			if (all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)))) {
				shadow = texture(ground_shadow_mask, uv).r * ground_shadow_strength;
			}
		}
		ALBEDO = c * tint * tone * ao * (1.0 - shadow);
	}
}
