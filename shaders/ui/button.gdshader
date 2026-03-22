shader_type canvas_item;
render_mode unshaded;

uniform vec4 bg_color : source_color = vec4(0.05, 0.2, 0.15, 0.8);
uniform vec4 border_color : source_color = vec4(0.2, 0.8, 0.6, 0.6);
uniform float seed_val = 0.0;
uniform float noise_intensity : hint_range(0.0, 0.1) = 0.015;
uniform float bevel_intensity : hint_range(0.0, 0.2) = 0.06;
uniform float bevel_bottom : hint_range(0.0, 1.0) = 0.0;
uniform float scanline_strength : hint_range(0.0, 0.1) = 0.03;
uniform vec2 texture_size = vec2(48.0, 24.0);

float hash(vec2 p) {
	return fract(sin(dot(p + seed_val * 0.1, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = vec2(1.0) / texture_size;

	// Border (1px)
	float in_border = step(uv.x, px.x) + step(1.0 - px.x, uv.x)
	                + step(uv.y, px.y) + step(1.0 - px.y, uv.y);
	float border = clamp(in_border, 0.0, 1.0);

	// Noise grain
	float grain = (hash(uv * 150.0) - 0.5) * noise_intensity;

	// Top or bottom edge bevel highlight
	float bevel_top = (1.0 - bevel_bottom) * (1.0 - smoothstep(0.0, 0.2, uv.y)) * bevel_intensity;
	float bevel_bot = bevel_bottom * (1.0 - smoothstep(0.8, 1.0, uv.y)) * bevel_intensity * 0.5;
	float bevel = bevel_top + bevel_bot;

	// Scanlines
	float scanline = sin(uv.y * texture_size.y * 3.0) * 0.5 + 0.5;
	float scan_dark = (1.0 - scanline) * scanline_strength;

	// Green-tinted combine
	vec3 base = bg_color.rgb + vec3(grain * 0.6 + bevel * 0.6, grain + bevel, grain * 0.5 + bevel * 0.7);
	base *= (1.0 - scan_dark);

	COLOR = mix(vec4(base, bg_color.a), border_color, border);
}
