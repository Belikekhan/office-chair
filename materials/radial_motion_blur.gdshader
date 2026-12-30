shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float blur_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 blur_center = vec2(0.5, 0.5);

void fragment() {
	if (blur_strength <= 0.002) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		vec2 dir = UV - blur_center;
		float dist = length(dir);
		vec2 step_uv = dir * blur_strength * 0.044 * smoothstep(0.06, 0.85, dist);
		vec4 col = vec4(0.0);
		for (int i = 0; i < 8; i++) {
			float fi = float(i) / 7.0;
			col += texture(SCREEN_TEXTURE, UV - step_uv * fi);
		}
		col /= 8.0;
		float edge = smoothstep(0.42, 0.95, dist) * blur_strength * 0.14;
		col.rgb = mix(col.rgb, vec3(0.42, 0.84, 1.0), edge);
		col.a = clamp(blur_strength * 0.92, 0.0, 0.92);
		COLOR = col;
	}
}
