shader_type canvas_item;
// The Phlegethon's sea of molten lava, drawn on a quad in the world under the islands
// (LavaShore.sea), so it is pinned to the ground: no sliding when the camera leads or
// shakes. After the owner's mockup: bright orange lava with darker red currents winding
// through it and yellow-hot seams, all drifting slowly one way, like a river of fire.
// One pre-baked seamless noise texture.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float time_s = 0.0;
uniform int quality = 1;

varying vec2 world;

void vertex() {
	world = VERTEX;   // the quad sits at the origin: local = world (screen px)
}

float n(vec2 p) {
	return texture(noise_tex, p).r;
}

void fragment() {
	vec2 m = vec2(world.x, world.y * 2.0) / 90.51;   // ground metres
	float t = time_s;
	// the river flows one way; currents are stretched along it
	vec2 flow = normalize(vec2(1.0, 0.45));
	vec2 side = vec2(-flow.y, flow.x);
	vec2 f = vec2(dot(m, flow), dot(m, side));
	vec2 drift = vec2(t * 0.35, 0.0);
	float warp = n((f - drift * 0.5) * vec2(0.012, 0.03)) - 0.5;
	float heat = n((f - drift) * vec2(0.02, 0.045) + vec2(warp * 0.25, 0.0));
	float heat2 = n((f - drift * 1.4) * vec2(0.05, 0.11) + vec2(3.7, 1.3));
	float h = heat * 0.7 + heat2 * 0.3;
	vec3 deep = vec3(0.62, 0.11, 0.03);
	vec3 orange = vec3(1.0, 0.43, 0.06);
	vec3 hot = vec3(1.12, 0.78, 0.3);
	vec3 col = mix(deep, orange, smoothstep(0.3, 0.55, h));
	col = mix(col, hot, smoothstep(0.62, 0.8, h));
	// darker red currents: thin ridges of a noise stretched along the flow
	float r = n((f - drift * 1.2) * vec2(0.025, 0.09) + vec2(warp * 0.15, 7.1));
	float vein = 1.0 - abs(r * 2.0 - 1.0);
	col = mix(col, deep * 0.9, smoothstep(0.88, 0.98, vein) * 0.75);
	if (quality >= 2) {
		// faint bright glints riding the seams
		float g = n((f - drift * 2.0) * vec2(0.09, 0.2) + vec2(1.1, 5.3));
		col += hot * smoothstep(0.8, 0.92, g) * smoothstep(0.55, 0.75, h) * 0.2;
	}
	COLOR = vec4(col, 1.0);
}
