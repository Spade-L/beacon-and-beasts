shader_type canvas_item;
render_mode unshaded;

uniform float boundary = 0.8660254;
uniform float transition_width : hint_range(0.01, 0.2) = 0.11;
uniform bool lower_right = false;
uniform float shade : hint_range(0.0, 1.0) = 0.14;

void fragment() {
	float distance_to_edge = lower_right ? 2.0 - UV.x - UV.y : UV.x + UV.y;
	float half_width = transition_width * 0.5;
	float coverage = 1.0 - smoothstep(boundary - half_width, boundary + half_width, distance_to_edge);
	vec3 base = COLOR.rgb;
	float luminance = dot(base, vec3(0.2126, 0.7152, 0.0722));
	vec3 dimmed = mix(base, vec3(luminance), shade * 0.65);
	COLOR = vec4(mix(dimmed, vec3(0.0784, 0.1529, 0.2863), shade), COLOR.a * coverage);
}
