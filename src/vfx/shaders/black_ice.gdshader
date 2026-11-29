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
	float m = texture(mask, UV).r;
	// the edge: broad lobes from the low noise, then chipped (angular) by a quantised fine
	// noise, so it reads as a sheet of ice that cracked off, not a soft puddle
	float chip = texture(noise_tex, floor(cell * 5.0) / 5.0 * 0.9 + vec2(1.3, 5.1)).r;
	float edge = m + (n - 0.5) * 0.36 + (chip - 0.5) * 0.14;
	float a = smoothstep(0.43, 0.47, edge);
	if (a <= 0.002) {
		discard;
	}
	// a thin frosted crust along the edge, speckled with rime
	float rim = 1.0 - smoothstep(0.47, 0.53, edge);
	float speck = step(0.62, texture(noise_tex, cell * 3.7 + vec2(7.0, 2.0)).r);
	float crust = 1.0 - smoothstep(0.47, 0.6, edge);
	// reflection: one broad soft sheen and a few thin parallel streaks, running up-right
	// along the screen diagonal; world-anchored, shifted against the camera a little so they
	// glide as you move like a reflection would
	vec2 p = world - cam * 0.2;
	float s = dot(p, vec2(0.0036, 0.0072)) + time_s * 0.02;
	float sheen = pow(0.5 + 0.5 * sin(s * 1.3), 6.0) * 0.6;
	float thin = pow(max(0.0, sin(s * 6.2831 * 1.9 + 1.3)), 60.0);
	float streak = (sheen + thin) * (0.6 + 0.4 * n2);
	// cracks: thin iso-lines of two noises, brightest away from the edge
	float cr = texture(noise_tex, cell * 0.33 + vec2(9.3, 1.7)).r;
	float cr2 = texture(noise_tex, cell * 0.71 + vec2(2.9, 4.4)).r;
	float crack = max(1.0 - smoothstep(0.0, 0.010, abs(cr - 0.5)), (1.0 - smoothstep(0.0, 0.006, abs(cr2 - 0.5))) * 0.6);
	crack *= smoothstep(0.52, 0.75, edge);
	// cold glints: a few points of a coarse grid twinkle in turn
	vec2 gp = floor(world / vec2(46.0, 23.0));
	float h = hash(gp);
	float tw = max(0.0, sin(time_s * (0.6 + h * 1.4) + h * 40.0));
	vec2 f = fract(world / vec2(46.0, 23.0)) - vec2(0.5);
	float glint = step(0.9, h) * pow(tw, 12.0) * max(0.0, 1.0 - length(f * vec2(1.0, 2.0)) * 5.0);
	// the gloss: deep cold blue-black, a touch lighter in the depth of a big sheet
	float depth = smoothstep(0.5, 1.0, m);
	vec3 base = mix(vec3(0.03, 0.07, 0.11), vec3(0.06, 0.13, 0.19), depth * n);
	float alpha = a * mix(0.5, 0.62, crust * speck);
	vec3 col = base * alpha;
	col += vec3(0.55, 0.78, 0.95) * streak * 0.17 * a * (1.0 - crust);
	col += vec3(0.75, 0.88, 1.00) * rim * a * 0.3;
	col += vec3(0.75, 0.9, 1.0) * crust * speck * a * 0.22;
	col += vec3(0.62, 0.84, 1.00) * crack * a * 0.24;
	col += vec3(1.20, 1.40, 1.60) * glint * a;
	COLOR = vec4(col, alpha);
}
