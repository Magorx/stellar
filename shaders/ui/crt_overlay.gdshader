shader_type canvas_item;

uniform float scanline_opacity : hint_range(0.0, 1.0) = 0.32;
uniform float scanline_frequency : hint_range(100.0, 2000.0) = 300.0;
uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.25;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.55;
uniform float aberration_strength : hint_range(0.0, 5.0) = 1.5;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

void fragment() {
	vec2 local_uv = UV;  // 0..1 within the ColorRect
	vec2 screen_uv = SCREEN_UV;  // position on screen for texture sampling

	// Chromatic aberration relative to local center
	vec2 offset = (local_uv - 0.5);
	float edge_dist = length(offset);
	float ab = edge_dist * aberration_strength * 0.002;
	// Convert local offset to screen-space offset
	vec2 screen_offset = ab * (screen_uv - SCREEN_UV + offset);
	vec3 col;
	col.r = texture(screen_texture, screen_uv + offset * ab).r;
	col.g = texture(screen_texture, screen_uv).g;
	col.b = texture(screen_texture, screen_uv - offset * ab).b;

	// Scanlines based on local UV
	float scanline = sin(local_uv.y * scanline_frequency * PI) * 0.5 + 0.5;
	scanline = pow(scanline, 0.6);
	float scan_dark = (1.0 - scanline) * scanline_opacity;
	col *= (1.0 - scan_dark);

	// Vignette relative to local center
	float vignette = smoothstep(vignette_softness, vignette_softness * 0.3, edge_dist);
	col *= mix(1.0 - vignette_intensity, 1.0, vignette);

	COLOR = vec4(col, 1.0);
}
