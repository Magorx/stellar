shader_type canvas_item;
render_mode unshaded;

uniform vec4 bg_color : source_color = vec4(0.02, 0.04, 0.08, 0.92);
uniform vec4 border_color : source_color = vec4(0.1, 0.6, 0.5, 0.4);
uniform float border_width : hint_range(0.0, 4.0) = 1.0;
uniform float seed_val = 0.0;
uniform float noise_intensity : hint_range(0.0, 0.1) = 0.02;
uniform float grid_intensity : hint_range(0.0, 0.1) = 0.015;
uniform float grid_scale : hint_range(4.0, 32.0) = 12.0;
uniform float corner_glow : hint_range(0.0, 0.2) = 0.06;
uniform float scanline_strength : hint_range(0.0, 0.15) = 0.06;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.2;
uniform float code_line_intensity : hint_range(0.0, 0.1) = 0.03;
uniform vec2 texture_size = vec2(64.0, 64.0);

float hash(vec2 p) {
	return fract(sin(dot(p + seed_val * 0.1, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = vec2(1.0) / texture_size;

	// Border
	float bw = border_width;
	float in_border_l = step(uv.x, bw * px.x);
	float in_border_r = step(1.0 - bw * px.x, uv.x);
	float in_border_t = step(uv.y, bw * px.y);
	float in_border_b = step(1.0 - bw * px.y, uv.y);
	float border = clamp(in_border_l + in_border_r + in_border_t + in_border_b, 0.0, 1.0);

	// Noise grain
	float grain = (hash(uv * 200.0) - 0.5) * noise_intensity;

	// Faint circuit grid pattern
	float offset_x = seed_val * 0.37;
	float offset_y = seed_val * 0.53;
	float grid_h = step(1.0 - 1.0 / grid_scale, fract(uv.x * grid_scale + offset_x));
	float grid_v = step(1.0 - 1.0 / grid_scale, fract(uv.y * grid_scale + offset_y));
	float grid = (grid_h + grid_v) * grid_intensity;

	// Scanlines — horizontal darkening bands
	float scanline = sin(uv.y * texture_size.y * 3.0) * 0.5 + 0.5;
	scanline = pow(scanline, 0.8);
	float scan_dark = (1.0 - scanline) * scanline_strength;

	// Faint code-like horizontal bars
	float code_y = floor(uv.y * texture_size.y / 4.0);
	float code_bar = step(0.3, hash(vec2(code_y * 0.7, seed_val)));
	float code_width = 0.1 + hash(vec2(code_y * 1.3, seed_val + 5.0)) * 0.6;
	float code_indent = hash(vec2(code_y * 2.7, seed_val + 10.0)) * 0.3;
	float in_code = code_bar * step(code_indent, uv.x) * step(uv.x, code_indent + code_width);
	float code_line = in_code * code_line_intensity;

	// CRT vignette
	vec2 vc = uv * 2.0 - 1.0;
	float vignette = 1.0 - (vc.x * vc.x + vc.y * vc.y) * vignette_strength;

	// Corner glow (green tinted)
	float corner_tl = (1.0 - smoothstep(0.0, 0.15, length(uv)));
	float corner_tr = (1.0 - smoothstep(0.0, 0.15, length(uv - vec2(1.0, 0.0))));
	float corner_bl = (1.0 - smoothstep(0.0, 0.15, length(uv - vec2(0.0, 1.0))));
	float corner_br = (1.0 - smoothstep(0.0, 0.15, length(uv - vec2(1.0, 1.0))));
	float corners = (corner_tl + corner_tr + corner_bl + corner_br) * corner_glow;

	// Combine — green channel gets extra from code lines and corners
	vec3 base = bg_color.rgb + vec3(grain + grid) + vec3(code_line * 0.4, code_line, code_line * 0.5);
	base += vec3(corners * 0.5, corners, corners * 0.6);
	base *= (1.0 - scan_dark);
	base *= vignette;

	vec4 bg = vec4(base, bg_color.a);
	vec4 bc = border_color + vec4(vec3(corners * 2.0), 0.0);

	COLOR = mix(bg, bc, border);
}
