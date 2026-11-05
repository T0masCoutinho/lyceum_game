
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform float blur_amount : hint_range(0.0, 5.0) = 1.5;
uniform float darkness : hint_range(0.0, 1.0) = 0.10;

void fragment() {
	vec3 blurred = textureLod(
		screen_texture,
		SCREEN_UV,
		blur_amount
	).rgb;

	COLOR = vec4(
		blurred * (1.0 - darkness),
		1.0
	);
}
