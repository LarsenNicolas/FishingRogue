shader_type sky;

float hash_value(vec2 point) {
	point = fract(point * vec2(123.34, 456.21));
	point += dot(point, point + 45.32);
	return fract(point.x * point.y);
}

float value_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 local_point = fract(point);
	local_point = local_point * local_point * (3.0 - 2.0 * local_point);
	float bottom = mix(hash_value(cell), hash_value(cell + vec2(1.0, 0.0)), local_point.x);
	float top = mix(hash_value(cell + vec2(0.0, 1.0)), hash_value(cell + vec2(1.0, 1.0)), local_point.x);
	return mix(bottom, top, local_point.y);
}

float cloud_noise(vec2 point) {
	float result = 0.0;
	float amplitude = 0.5;
	for (int octave = 0; octave < 4; octave++) {
		result += value_noise(point) * amplitude;
		point = point * 2.03 + vec2(7.1, 3.7);
		amplitude *= 0.5;
	}
	return result;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	vec3 horizon_color = vec3(0.72, 0.87, 0.94);
	vec3 zenith_color = vec3(0.12, 0.48, 0.82);
	float sky_gradient = smoothstep(-0.08, 0.78, direction.y);
	vec3 sky_color = mix(horizon_color, zenith_color, sky_gradient);

	vec3 sun_direction = normalize(vec3(-0.38, 0.46, -0.8));
	float sun_alignment = max(dot(direction, sun_direction), 0.0);
	float sun_disc = smoothstep(0.99925, 0.99982, sun_alignment);
	float sun_glow = pow(sun_alignment, 28.0) * 0.18;
	sky_color = mix(sky_color, vec3(1.0, 0.83, 0.57), clamp(sun_disc * 0.9 + sun_glow, 0.0, 1.0));

	vec2 cloud_point = vec2(atan(direction.x, direction.z) * 1.5, direction.y * 3.2);
	float clouds = smoothstep(0.48, 0.62, cloud_noise(cloud_point * 7.0));
	float cloud_band = smoothstep(-0.015, 0.12, direction.y) * (1.0 - smoothstep(0.38, 0.55, direction.y));
	clouds *= cloud_band * 0.72;
	vec3 cloud_color = mix(vec3(0.69, 0.81, 0.88), vec3(1.0, 0.97, 0.88), smoothstep(0.12, 0.35, direction.y));
	sky_color = mix(sky_color, cloud_color, clouds);

	COLOR = sky_color;
}
