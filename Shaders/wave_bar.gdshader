shader_type canvas_item;

uniform float value = 0.5;
uniform vec4 fill_color : source_color = vec4(0.55, 0.9, 0.5, 1.0);
uniform vec4 back_color : source_color = vec4(0.0, 0.0, 0.0, 0.35);
uniform float amp = 0.02;
uniform float freq = 3.1;
uniform float speed = 2.5;
uniform float radius_px = 6.0;
uniform vec2 size_px = vec2(100.0, 20.0);

float rbox(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * size_px;
	float d = rbox(p, size_px * 0.5, radius_px);
	float mask = 1.0 - smoothstep(-1.0, 0.5, d);
	float w = sin(UV.y * freq + TIME * speed) * amp;
	float k = smoothstep(0.0, 0.05, value) * (1.0 - smoothstep(0.95, 1.0, value));
	float edge = value + w * k;
	float fill = 1.0 - smoothstep(edge - 0.012, edge + 0.012, UV.x);
	vec4 c = mix(back_color, fill_color, fill);
	c.rgb += 0.12 * (1.0 - UV.y) * fill;
	c.a *= mask;
	COLOR = c;
}