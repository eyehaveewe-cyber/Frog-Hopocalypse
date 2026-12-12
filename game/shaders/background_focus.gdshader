shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float sharp_until = 16.5;
uniform float falloff = 12.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	// Reconstruct positive camera depth from Godot's reversed-Z buffer.
	float raw = textureLod(scene_depth, SCREEN_UV, 0.0).r;
	float z = mix(CLIP_SPACE_FAR, 1.0, raw);
	vec4 view = INV_PROJECTION_MATRIX * vec4(0.0, 0.0, z, 1.0);
	float depth = -view.z / view.w;
	// Leave the painted sky alone. Its single-pixel stars would break into dots.
	if (raw == 0.0 || depth <= sharp_until) {
		discard;
	}

	// Spread a small, symmetric kernel over the distant scenery only.
	// Cap the radius when resolution rises so taps don't form separate images.
	float amount = smoothstep(sharp_until, sharp_until + falloff, depth);
	vec2 radius = vec2(amount * min(2.2, VIEWPORT_SIZE.y / 155.0)) / VIEWPORT_SIZE;
	const vec2 taps[8] = vec2[8](
		vec2(0.6, 0.0), vec2(-0.6, 0.0), vec2(0.0, 0.6), vec2(0.0, -0.6),
		vec2(0.8, 0.8), vec2(-0.8, 0.8), vec2(0.8, -0.8), vec2(-0.8, -0.8)
	);
	vec3 color = textureLod(scene, SCREEN_UV, 0.0).rgb * 2.0;
	for (int i = 0; i < 8; i++) {
		color += textureLod(scene, SCREEN_UV + taps[i] * radius, 0.0).rgb;
	}
	ALBEDO = color * 0.1;
}
