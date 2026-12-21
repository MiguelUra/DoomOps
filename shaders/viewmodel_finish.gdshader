shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, fog_disabled;

uniform sampler2D finish_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool use_finish_atlas = false;
uniform bool vertex_color_srgb = false;
uniform bool world_prop = false;
uniform float vertex_exposure : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D ground_shadow_mask : filter_linear, repeat_disable;
uniform vec4 ground_shadow_area = vec4(0.0, 0.0, 1.0, 1.0);
uniform float ground_shadow_strength = 0.0;

varying vec3 part_position;

void vertex() {
	part_position = VERTEX;
	// Los GLB nuevos escriben COLOR_0 lineal. Los modelos antiguos y SurfaceTool
	// ya llevan sRGB. Convertir solo RGB, una vez, antes de interpolar el acabado.
	vec3 c = COLOR.rgb;
	if (!vertex_color_srgb) {
		c *= vertex_exposure;
		COLOR.rgb = c;
	}
	if (OUTPUT_IS_SRGB && !vertex_color_srgb) {
		COLOR.rgb = mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055,
				greaterThan(c, vec3(0.0031308)));
	} else if (!OUTPUT_IS_SRGB && vertex_color_srgb) {
		COLOR.rgb = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)),
				greaterThan(c, vec3(0.04045)));
	}
}

void fragment() {
	// El alfa del vértice identifica el acabado. Todas las piezas son opacas.
	vec3 sample_pos = part_position * 370.0;
	vec3 cell = floor(sample_pos);
	float grain = fract(sin(dot(cell, vec3(12.9898, 78.233, 39.425))) * 43758.5453) - 0.5;
	float footprint = length(fwidth(sample_pos));
	float detail = 1.0 - smoothstep(0.45, 2.0, footprint);
	float wood_axis = (part_position.y + part_position.x * 0.55) * 235.0;
	float wood = sin(wood_axis + sin(part_position.z * 24.0) * 1.3 + sin(wood_axis * 0.29));
	wood *= 1.0 - smoothstep(0.7, 2.8, fwidth(wood_axis));
	float brushed_axis = (part_position.y + part_position.x) * 188.0;
	float brushed = sin(brushed_axis) * (1.0 - smoothstep(0.7, 2.8, fwidth(brushed_axis)));
	float finish = 1.0 + (grain * 0.075 * detail + brushed * 0.025);
	if (COLOR.a < 0.12) {
		finish = 1.04 + brushed * 0.075;
	} else if (COLOR.a < 0.45) {
		finish = 1.0 + wood * 0.13 + grain * 0.03 * detail;
	} else if (COLOR.a < 0.82) {
		finish = 0.98 + grain * 0.16 * detail;
	}
	ALBEDO = COLOR.rgb * finish;
	if (use_finish_atlas) {
		ALBEDO = texture(finish_atlas, UV).rgb * COLOR.rgb;
	}
	float shadow = 0.0;
	if (ground_shadow_strength > 0.0) {
		vec2 anchor = world_prop ? NODE_POSITION_WORLD.xz : CAMERA_POSITION_WORLD.xz;
		vec2 uv = (anchor - ground_shadow_area.xy) / ground_shadow_area.zw;
		if (all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)))) {
			shadow = texture(ground_shadow_mask, uv).r * ground_shadow_strength;
		}
	}
	// La contribución precalculada representa la luz del mapa que ya incluye el suelo.
	// Godot suma las luces locales sobre el albedo.
	EMISSION = ALBEDO * (0.94 * (1.0 - shadow));
	ROUGHNESS = COLOR.a < 0.12 ? 0.42 : 0.77;
	SPECULAR = 0.32;
}
