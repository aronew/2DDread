shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Black ice (Cocytus): a glossy dark sheet laid over the floor where the layout's BLACK_ICE
// cells are. The mask holds one texel per cell (linear filtering rounds the corners) and a
// noise breaks its edge into a ragged, frosted rim, so the sheet reads as ice that spread
// across the stone, not as squares. Premultiplied: it darkens and cools the floor under it
// (the gloss) and adds its highlights on top: slow reflection streaks that slide with the
// camera (parallax sells the shine), hairline cracks and a few cold glints. Calm on
// purpose: no red, nothing that pulses like a telegraph.

uniform sampler2D mask : filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec2 size = vec2(1.0, 1.0);    // the mask's size in cells
uniform float time_s = 0.0;
uniform vec2 cam = vec2(0.0);          // camera centre (screen px), for the streaks' parallax

varying vec2 world;

void vertex() {
	world = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 cell = UV * size;
	float n = texture(noise_tex, cell * 0.21).r;
	float n2 = texture(noise_tex, cell * 0.63 + vec2(3.1, 7.7)).r;
	float nlow = texture(noise_tex, cell * 0.11 + vec2(4.2, 8.8)).r;
	float m = texture(mask, UV).r;
	// the edge: broad lobes, chipped (angular) by a quantised fine noise
	float chip = texture(noise_tex, floor(cell * 5.0) / 5.0 * 0.9 + vec2(1.3, 5.1)).r;
	float edge = m + (n - 0.5) * 0.36 + (chip - 0.5) * 0.14;
	float halo = smoothstep(0.24, 0.43, edge);
	float e0 = 0.43;
	float inside = step(e0, edge);
	// an ink line, then a thick frost rim whose width swings widely along the shore
	float ink_w = 0.014 + 0.026 * n2;
	float ink = inside * (1.0 - step(e0 + ink_w, edge));
	float rim_w = 0.025 + 0.16 * smoothstep(0.3, 0.75, nlow);
	float rimk = clamp((edge - e0 - ink_w) / rim_w, 0.0, 1.0);
	float rim = inside * (1.0 - ink) * (1.0 - step(1.0, rimk));
	// painted surface: dark at the near (bottom-of-screen) side, lighter toward the back,
	// a few broad soft specular bands aligned with the camera (horizontal on screen)
	vec2 p = world - cam * 0.15;
	float grad = clamp(0.5 - (world.y - cam.y) * 0.0012 + (nlow - 0.5) * 0.5, 0.0, 1.0);
	float spec = pow(0.5 + 0.5 * sin(p.y * 0.0105 + p.x * 0.0012 + time_s * 0.05), 14.0);
	spec *= smoothstep(0.35, 0.7, n);   // broken into a few patches, not stripes
	// inked cracks inside the ice
	float cr = texture(noise_tex, cell * 0.3 + vec2(9.3, 1.7)).r;
	float cr2 = texture(noise_tex, cell * 0.62 + vec2(2.9, 4.4)).r;
	float crack = max(1.0 - smoothstep(0.0, 0.009, abs(cr - 0.5)), (1.0 - smoothstep(0.0, 0.005, abs(cr2 - 0.5))) * 0.7);
	crack *= smoothstep(0.55, 0.8, edge);
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	if (inside < 0.5) {
		alpha = halo * 0.32;
		col = vec3(0.0, 0.01, 0.02) * alpha;
	} else if (ink > 0.5) {
		alpha = 0.95;
		col = vec3(0.015, 0.03, 0.045) * alpha;
	} else if (rim > 0.5) {
		// raised frost, cel-shaded: a bright band at the lip, a mid band, a shadow at the drop
		vec3 frost = rimk < 0.4 ? vec3(0.82, 0.9, 0.96) : (rimk < 0.8 ? vec3(0.6, 0.72, 0.82) : vec3(0.3, 0.4, 0.5));
		alpha = 0.94;
		col = frost * alpha;
	} else {
		vec3 dark = vec3(0.02, 0.045, 0.07);
		vec3 light = vec3(0.09, 0.18, 0.25);
		vec3 base = mix(dark, light, grad);
		base = mix(base, vec3(0.42, 0.62, 0.76), spec * 0.55);
		base = mix(base, vec3(0.01, 0.02, 0.03), crack * 0.85);
		alpha = 0.9;
		col = base * alpha;
	}
	COLOR = vec4(col, alpha);
}
