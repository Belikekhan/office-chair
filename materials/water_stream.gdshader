shader_type spatial;
render_mode blend_mix, cull_disabled, specular_schlick_ggx;

uniform float scroll_speed = 4.2;
uniform float wobble_amp = 0.036;
uniform vec4 water_tint : source_color = vec4(0.32, 0.84, 0.98, 0.56);
uniform vec4 foam_tint : source_color = vec4(0.94, 0.99, 1.0, 0.82);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	float t = clamp(UV.y, 0.0, 1.0);
	float phase = TIME * 13.5 + t * 18.0 + UV.x * 6.28318;
	VERTEX.x += sin(phase) * wobble_amp * t;
	VERTEX.z += cos(phase * 0.85) * wobble_amp * t;
}

void fragment() {
	// High-speed downward UV scrolling (UV.y = 0 at pipe crack -> 1 at floor impact)
	vec2 uv_fast = vec2(UV.x * 4.5, UV.y * 3.8 - TIME * scroll_speed);
	vec2 uv_fine = vec2(UV.x * 9.0 + 0.35, UV.y * 6.5 - TIME * (scroll_speed * 1.45));

	float n1 = value_noise(uv_fast);
	float n2 = value_noise(uv_fine);
	float streaks = smoothstep(0.38, 0.84, n1 * 0.65 + n2 * 0.45);
	float shimmer = smoothstep(0.62, 0.94, n2);

	vec3 base_col = mix(water_tint.rgb, foam_tint.rgb, streaks * 0.72 + shimmer * 0.28);
	float alpha_val = clamp(mix(water_tint.a, foam_tint.a, streaks * 0.78) * (0.85 + 0.15 * sin(UV.y * 3.14159)), 0.48, 0.84);

	ALBEDO = base_col;
	ALPHA = alpha_val;
	ROUGHNESS = 0.05;
	METALLIC = 0.05;
	SPECULAR = 0.92;
	EMISSION = base_col * (0.32 + 0.45 * streaks);
}
