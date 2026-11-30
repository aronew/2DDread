shader_type canvas_item;
// Screen-space finishing: shockwave distortion, vignette, chromatic aberration kicks,
// damage edge pulse, low-health desaturation, full-screen flash, fine film grain, and the
// shore's colour grade (GradeLut, applied before the vignette and the damage tints).
// Shockwaves: up to 4 rings (PostFX.shockwave), each vec4(centre uv, radius, strength);
// flattened 2:1 so they lie on the isometric ground like everything else.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float aberration = 0.0;
uniform float damage = 0.0;
uniform float low_health = 0.0;
uniform vec4 flash_color : source_color = vec4(0.0);
uniform float vignette = 0.42;
uniform float time_s = 0.0;
uniform vec4 waves[4];
uniform float aspect = 1.7778;
// the colour grade (GradeLut): a 33^3 lookup table, blended in by grade_amount
uniform sampler3D grade_lut : filter_linear, repeat_disable;
uniform float grade_amount = 0.0;
// the frozen shore (PostFX.set_frost): a frosted vignette, rime creeping in from the corners
uniform float frost = 0.0;
uniform sampler2D frost_noise : repeat_enable, filter_linear;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 wave_glow = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 w = waves[i];
		if (w.w <= 0.0) {
			continue;
		}
		vec2 dv = (uv - w.xy) * vec2(aspect, 2.0);
		float dist = length(dv);
		float ring = (dist - w.z) / (0.035 + w.z * 0.25);
		float k = exp(-ring * ring) * w.w;
		uv -= normalize(dv + vec2(1e-5)) * k * 0.014 / vec2(aspect, 2.0) * 1.8;
		wave_glow += vec3(1.0, 0.85, 0.6) * k * 0.05;
	}
	vec2 c = uv - 0.5;
	float d = length(c);
	vec2 off = c * (0.0025 + aberration * 0.012) * d;
	vec3 col;
	col.r = texture(screen_tex, uv + off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - off).b;
	if (grade_amount > 0.0) {
		vec3 lc = clamp(col, 0.0, 1.0) * (32.0 / 33.0) + 0.5 / 33.0;
		col = mix(col, texture(grade_lut, lc).rgb + max(col - 1.0, 0.0), grade_amount);
	}
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(lum) * vec3(1.1, 0.85, 0.85), low_health * 0.45);
	float vig = smoothstep(0.85, 0.25, d * (1.0 + vignette));
	col *= mix(1.0, vig, 0.85);
	if (frost > 0.0) {
		// the vignette's dark goes cold indigo, and pale rime grows in from the corners: a
		// ragged frosted band (noise) with crystal veins (ridged noise) in it
		vec2 fuv = SCREEN_UV * vec2(aspect, 1.0);
		float n = texture(frost_noise, fuv * 0.9 + vec2(0.0, time_s * 0.002)).r;
		float rd = d * 1.12 + (n - 0.5) * 0.22;
		float band = smoothstep(0.58, 0.86, rd);
		float r1 = 1.0 - abs(texture(frost_noise, fuv * 3.1).r * 2.0 - 1.0);
		float r2 = 1.0 - abs(texture(frost_noise, fuv * 7.3 + 0.37).r * 2.0 - 1.0);
		float veins = pow(r1, 9.0) * 0.7 + pow(r2, 12.0) * 0.5;
		col = mix(col, col * vec3(0.72, 0.86, 1.12) + vec3(0.0, 0.006, 0.02), smoothstep(0.3, 0.75, d) * frost);
		col += vec3(0.42, 0.62, 0.78) * band * (0.06 + veins * 0.22) * frost;
	}
	float edge = smoothstep(0.35, 0.75, d);
	col = mix(col, vec3(0.8, 0.02, 0.02), edge * clamp(damage + low_health * (0.35 + 0.25 * sin(time_s * 5.0)), 0.0, 1.0) * 0.6);
	col = mix(col, flash_color.rgb, flash_color.a);
	col += wave_glow;
	col += (hash(uv * 1000.0 + time_s) - 0.5) * 0.025;
	COLOR = vec4(col, 1.0);
}
