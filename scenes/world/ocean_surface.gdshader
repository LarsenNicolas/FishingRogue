shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.018, 0.2, 0.32, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.045, 0.48, 0.54, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.45, 0.82, 0.84, 1.0);
uniform vec2 shoreline_center = vec2(-10.0, -58.0);
uniform vec2 shoreline_radius = vec2(90.0, 74.0);
uniform vec2 boat_world_position = vec2(0.0);
uniform vec2 boat_direction = vec2(0.0, -1.0);
uniform float wake_strength = 0.0;

varying vec3 water_world_position;

void vertex() {
	vec3 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave_a = sin(world_position.x * 0.045 + TIME * 0.9) * 0.055;
	float wave_b = sin(world_position.z * 0.057 - TIME * 0.72) * 0.035;
	float wave_c = sin((world_position.x + world_position.z) * 0.028 + TIME * 0.43) * 0.02;
	VERTEX.y += wave_a + wave_b + wave_c;
	water_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float broad_variation = sin(water_world_position.x * 0.019 + water_world_position.z * 0.014 + TIME * 0.11);
	float fine_variation = cos(water_world_position.x * 0.061 - water_world_position.z * 0.047 - TIME * 0.19);
	float color_mix = clamp(0.52 + broad_variation * 0.2 + fine_variation * 0.1, 0.0, 1.0);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 3.0);

	vec2 shore_position = (water_world_position.xz - shoreline_center) / shoreline_radius;
	float shore_radius = length(shore_position);
	float shallows = 1.0 - smoothstep(0.97, 1.52, shore_radius);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, color_mix);
	ALBEDO = mix(ALBEDO, vec3(0.025, 0.52, 0.58), shallows * 0.72);
	float shore_distance = abs(shore_radius - 1.0);
	float foam = 1.0 - smoothstep(0.014, 0.055, shore_distance);
	float foam_breakup = 0.5 + 0.25 * sin(water_world_position.x * 0.75 + TIME * 0.24) * cos(water_world_position.z * 0.62 - TIME * 0.18);
	foam *= smoothstep(0.18, 0.72, foam_breakup) * 0.58;
	ALBEDO = mix(ALBEDO, vec3(0.82, 0.94, 0.91), foam);

	vec2 boat_relative_position = water_world_position.xz - boat_world_position;
	vec2 wake_side_direction = vec2(-boat_direction.y, boat_direction.x);
	float wake_distance = dot(boat_relative_position, -boat_direction);
	float wake_lateral_distance = abs(dot(boat_relative_position, wake_side_direction));
	float wake_fade = smoothstep(0.25, 0.9, wake_distance) * (1.0 - smoothstep(8.0, 10.5, wake_distance));
	float wake_width = mix(0.12, 1.15, smoothstep(0.0, 9.0, wake_distance));
	float center_wake = 1.0 - smoothstep(0.06, 0.24, wake_lateral_distance);
	float side_wake = 1.0 - smoothstep(0.08, 0.25, abs(wake_lateral_distance - wake_width * 0.72));
	float wake_breakup = 0.68 + 0.32 * sin(wake_distance * 2.4 + TIME * 2.0) * cos(wake_lateral_distance * 4.2 - TIME * 1.3);
	float wake = clamp((center_wake * 0.25 + side_wake * 0.78) * wake_fade * wake_breakup * wake_strength, 0.0, 1.0);
	ALBEDO = mix(ALBEDO, vec3(0.82, 0.95, 0.96), wake * 0.76);
	ALBEDO += highlight_color.rgb * fresnel * 0.16;
	ROUGHNESS = mix(0.26, 0.42, wake);
	METALLIC = 0.02;
	SPECULAR = 0.62;
}
