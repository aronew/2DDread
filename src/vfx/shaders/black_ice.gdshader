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
	float n3 = texture(noise_tex, cell * 1.3 + vec2(5.5, 0.4)).r;
	float m = texture(mask, UV).r;
	// the edge: broad lobes from the low noise, chipped (angular) by a quantised fine noise
	float chip = texture(noise_tex, floor(cell * 5.0) / 5.0 * 0.9 + vec2(1.3, 5.1)).r;
	float edge = m + (n - 0.5) * 0.36 + (chip - 0.5) * 0.14;
	// outside the sheet: a darker, wet halo on the stone (meltwater), fading out
	float halo = smoothstep(0.24, 0.43, edge);
	// the sheet's own layers, from the outside in: an ink line of varying width, a raised
	// frosted rim (lit on its outer lip, a shadow line where it drops to the glassy middle),
	// then the deep gloss
	float e0 = 0.43;
	float ink_w = 0.012 + 0.03 * n3;
	float inside = step(e0, edge);
	float ink = inside * (1.0 - step(e0 + ink_w, edge));
	float rim_w = 0.06 + 0.03 * n2;
	float rimk = clamp((edge - e0 - ink_w) / rim_w, 0.0, 1.0);
	float rim = inside * (1.0 - ink) * (1.0 - step(1.0, rimk));
	float speck = step(0.6, texture(noise_tex, cell * 3.7 + vec2(7.0, 2.0)).r);
	float deep = inside * step(1.0, rimk);
	// gloss: a broad tinted specular band and thin streaks running up-right, plus faint
	// vertical reflection smears; world-anchored with a little camera parallax
	vec2 p = world - cam * 0.2;
	// (slanted steeply, so no streak ever lines up with the floor's tile axes)
	float s = dot(p, vec2(0.0075, 0.0022)) + time_s * 0.02;
	float band = pow(0.5 + 0.5 * sin(s * 1.1), 10.0);
	float thin = pow(max(0.0, sin(s * 6.2831 * 1.7 + 1.3)), 60.0) * (0.4 + 0.6 * n3);
	float refl = pow(texture(noise_tex, vec2(world.x * 0.004, world.y * 0.0006 + time_s * 0.004)).r, 3.0);
	// cracks under the surface
	float cr = texture(noise_tex, cell * 0.33 + vec2(9.3, 1.7)).r;
	float cr2 = texture(noise_tex, cell * 0.71 + vec2(2.9, 4.4)).r;
	float crack = max(1.0 - smoothstep(0.0, 0.010, abs(cr - 0.5)), (1.0 - smoothstep(0.0, 0.006, abs(cr2 - 0.5))) * 0.6);
	// glints
	vec2 gp = floor(world / vec2(46.0, 23.0));
	float h = hash(gp);
	float tw = max(0.0, sin(time_s * (0.6 + h * 1.4) + h * 40.0));
	vec2 f = fract(world / vec2(46.0, 23.0)) - vec2(0.5);
	float glint = step(0.9, h) * pow(tw, 12.0) * max(0.0, 1.0 - length(f * vec2(1.0, 2.0)) * 5.0);
	// deep ice: nearly opaque, so the floor's tile grid doesn't run through it
	float dk = smoothstep(0.5, 1.0, m);
	vec3 base = mix(vec3(0.025, 0.05, 0.075), vec3(0.05, 0.1, 0.14), dk * n);
	base = mix(base, vec3(0.1, 0.19, 0.25), band * 0.6);
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	if (inside < 0.5) {
		alpha = halo * 0.32;
		col = vec3(0.0, 0.01, 0.02) * alpha;
	} else if (ink > 0.5) {
		alpha = 0.92;
		col = vec3(0.02, 0.04, 0.06) * alpha;
	} else if (rim > 0.5) {
		// raised frost: bright at the outer lip, greyer toward the inner drop
		vec3 frost = mix(vec3(0.78, 0.88, 0.95), vec3(0.45, 0.58, 0.7), rimk);
		frost = mix(frost, vec3(0.92, 0.97, 1.0), speck * 0.4);
		alpha = 0.88;
		col = frost * alpha;
		col *= 1.0 - 0.55 * smoothstep(0.75, 1.0, rimk);   // the shadow where it drops off
	} else {
		alpha = 0.86;
		col = base * alpha;
		col += vec3(0.45, 0.7, 0.88) * (band * 0.1 + thin * 0.07) * (0.6 + 0.4 * n2);
		col += vec3(0.35, 0.5, 0.65) * refl * 0.12;
		col += vec3(0.5, 0.72, 0.9) * crack * 0.16 * deep;
		col += vec3(1.0, 1.15, 1.3) * glint;
	}
	COLOR = vec4(col, alpha);
}
