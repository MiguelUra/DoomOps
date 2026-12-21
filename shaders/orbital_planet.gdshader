shader_type spatial;
render_mode unshaded, cull_back;

varying vec3 surface_point;

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(cell), hash3(cell + vec3(1, 0, 0)), f.x),
			mix(hash3(cell + vec3(0, 1, 0)), hash3(cell + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(cell + vec3(0, 0, 1)), hash3(cell + vec3(1, 0, 1)), f.x),
			mix(hash3(cell + vec3(0, 1, 1)), hash3(cell + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float layers(vec3 p) {
	return 0.53 * noise3(p) + 0.27 * noise3(p * 2.03) +
		0.13 * noise3(p * 4.09) + 0.07 * noise3(p * 8.23);
}

void vertex() {
	surface_point = normalize(VERTEX);
}

void fragment() {
	vec3 sphere_point = normalize(surface_point);
	float continents = layers(sphere_point * 4.7 + vec3(8.4, 3.0, 12.0));
	vec3 water = mix(vec3(0.028, 0.09, 0.21), vec3(0.07, 0.36, 0.55),
		smoothstep(0.27, 0.52, continents));
	vec3 land = mix(vec3(0.18, 0.34, 0.27), vec3(0.52, 0.48, 0.31),
		smoothstep(0.53, 0.73, continents));
	vec3 ground = mix(water, land, smoothstep(0.51, 0.55, continents));
	float clouds = layers(sphere_point * vec3(9.0, 17.0, 9.0) + vec3(3.2, 5.8, 19.0));
	ground = mix(ground, vec3(0.85, 0.91, 0.96), smoothstep(0.48, 0.69, clouds) * 0.84);
	float sun = dot(sphere_point, normalize(vec3(-0.80, 0.49, -0.48)));
	float daylight = smoothstep(-0.16, 0.68, sun);
	float rim = pow(1.0 - max(0.0, dot(normalize(NORMAL), normalize(VIEW))), 3.1);
	ALBEDO = ground * (0.035 + daylight * 0.95) +
		vec3(0.14, 0.43, 0.72) * rim * (0.23 + daylight * 0.85);
}
