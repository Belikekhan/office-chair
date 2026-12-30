shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 flag_primary : source_color = vec4(0.10, 0.78, 0.45, 1.0);
uniform vec4 flag_stripe : source_color = vec4(0.98, 0.84, 0.22, 1.0);
uniform float wave_speed : hint_range(1.0, 12.0) = 5.5;
uniform float wave_amp : hint_range(0.05, 0.6) = 0.24;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	float pin = pow(clamp(UV.x, 0.0, 1.0), 1.25);
	float w1 = sin(UV.x * 6.5 - TIME * wave_speed) * wave_amp;
	float w2 = cos(UV.y * 4.0 + UV.x * 3.0 - TIME * (wave_speed * 0.78)) * (wave_amp * 0.35);
	VERTEX.z += (w1 + w2) * pin;
	VERTEX.y += sin(UV.x * 4.2 - TIME * (wave_speed * 0.65)) * (wave_amp * 0.22) * pin;
}

void fragment() {
	float stripe = step(0.36, v_uv.y) * step(v_uv.y, 0.64);
	float emblem = 1.0 - smoothstep(0.12, 0.14, length(v_uv - vec2(0.32, 0.50)));
	vec3 col = mix(flag_primary.rgb, flag_stripe.rgb, max(stripe * 0.75, emblem));
	ALBEDO = col;
	ROUGHNESS = 0.68;
	EMISSION = col * 0.18;
}
