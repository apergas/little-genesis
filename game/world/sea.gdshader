shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float motion = 1.0;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	vec2 cell = point * vec2(0.76, 1.22);
	cell.x += cell.y * 0.42 + sin(point.y * 1.8) * 0.34;
	cell.y += sin(point.x * 1.64 + point.y * 0.8) * 0.32;
	vec2 tile = floor(cell);
	vec2 local = fract(cell);
	float facet = step(local.x, local.y);
	float variation = fract(dot(tile, vec2(0.381, 0.613)) + tile.x * tile.y * 0.137 + facet * 0.27);
	float ripple = sin(point.x * 2.4 + point.y * 4.0 + TIME * 0.65 * motion);
	float distance_out = UV.x + ripple * 0.035;
	vec3 sea = mix(vec3(0.008, 0.46, 0.46), vec3(0.004, 0.14, 0.22),
		smoothstep(0.2, 6.5, distance_out));
	sea *= 0.89 + variation * 0.19 + ripple * 0.025;
	float foam = 1.0 - smoothstep(0.08, 0.13, distance_out);
	foam += 0.42 * step(0.65, variation) * (1.0 - smoothstep(0.018, 0.04, abs(distance_out - 0.28)));
	ALBEDO = mix(sea, vec3(0.58, 0.98, 0.90), clamp(foam, 0.0, 1.0));
}
