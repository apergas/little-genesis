shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float motion = 1.0;
uniform sampler2D cells : repeat_enable, filter_linear_mipmap;

varying vec2 point;

// Same outline as art_source/village/generate.py, measured at the waterline.
float coast(float angle) {
	return 5.35 + 0.2 * sin(2.0 * angle + 0.6) + 0.16 * sin(3.0 * angle + 2.1) + 0.1 * sin(5.0 * angle + 0.4);
}

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float time = TIME * motion;
	vec2 round_point = vec2(point.x, point.y / 0.82);
	float edge = coast(atan(round_point.y, round_point.x)) * 1.145;
	float out_distance = length(round_point) - edge;
	// Two slow layers of soft cells give the look of light moving under water.
	vec2 drift = vec2(sin(time * 0.21), cos(time * 0.17)) * 0.03;
	float first = texture(cells, point * 0.085 + drift + vec2(time * 0.004, 0.0)).r;
	float second = texture(cells, point * 0.061 - drift.yx + vec2(0.37, time * 0.005)).r;
	float light = smoothstep(0.7, 1.05, first * 0.55 + second * 0.55);
	float swell = sin(point.x * 0.55 + point.y * 0.9 + time * 0.5) * 0.5 + 0.5;

	vec3 shallow = vec3(0.13, 0.66, 0.60);
	vec3 middle = vec3(0.022, 0.40, 0.46);
	vec3 deep = vec3(0.008, 0.17, 0.27);
	vec3 sea = mix(shallow, middle, smoothstep(0.0, 1.9, out_distance));
	sea = mix(sea, deep, smoothstep(1.2, 9.0, out_distance));
	sea *= 0.94 + swell * 0.1;
	sea += vec3(0.16, 0.34, 0.30) * light * mix(0.75, 0.16, smoothstep(0.0, 6.0, out_distance));

	float wobble = (first - 0.5) * 0.3 + sin(atan(point.y, point.x) * 9.0 + time * 0.6) * 0.03;
	float line = out_distance + wobble;
	float foam = 1.0 - smoothstep(0.02, 0.16, line);
	float wave = fract(time * 0.09);
	float second_line = 1.0 - smoothstep(0.0, 0.07, abs(line - 0.28 - 0.3 * wave));
	foam += second_line * 0.55 * (1.0 - wave) * smoothstep(0.0, 0.15, wave);
	ALBEDO = mix(sea, vec3(0.86, 1.0, 0.96), clamp(foam, 0.0, 1.0) * 0.92);
	// The sand shows through the shallowest water.
	ALPHA = mix(0.72, 1.0, smoothstep(0.0, 0.9, out_distance));
}
