shader_type canvas_item;
// Low-cost post: vignette, damage edge and flashes as a plain alpha overlay.
// Never reads the screen texture, so it costs no full-frame copy.

uniform float damage = 0.0;
uniform float low_health = 0.0;
uniform vec4 flash_color : source_color = vec4(0.0);
uniform float vignette = 0.42;
uniform float time_s = 0.0;
uniform float frost = 0.0;   // the frozen shore: the vignette goes cold and pale at the rim

void fragment() {
	float d = length(SCREEN_UV - 0.5);
	float dark = 1.0 - smoothstep(0.85, 0.25, d * (1.0 + vignette));
	vec4 o = vec4(0.0, 0.0, 0.0, dark * 0.8);
	o = mix(o, vec4(0.03, 0.06, 0.14, dark * 0.8), frost);
	o = mix(o, vec4(0.55, 0.75, 0.9, 1.0), smoothstep(0.55, 0.8, d) * 0.12 * frost);
	float edge = smoothstep(0.35, 0.75, d) * clamp(damage + low_health * (0.35 + 0.25 * sin(time_s * 5.0)), 0.0, 1.0) * 0.6;
	o = mix(o, vec4(0.8, 0.02, 0.02, 1.0), edge);
	o = mix(o, vec4(flash_color.rgb, 1.0), flash_color.a);
	COLOR = o;
}
