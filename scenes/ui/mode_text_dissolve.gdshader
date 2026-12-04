shader_type canvas_item;
render_mode unshaded;

uniform float reveal : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / 3.0);
	float grain = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float mask = smoothstep(grain * 0.82, grain * 0.82 + 0.18, reveal);
	COLOR.a *= mask * smoothstep(0.0, 0.26, reveal);
}
