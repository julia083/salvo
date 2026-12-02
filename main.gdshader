shader_type spatial;
render_mode cull_disabled;

uniform float speed : hint_range(0.0, 10.0) = 3.5;
uniform float strength : hint_range(0.0, 2.0) = 0.25;
uniform float frequency : hint_range(0.0, 20.0) = 4.0;
uniform float pin_start = 0.0;
uniform float pin_end = 0.3;

void vertex() {
	float dist = abs(VERTEX.x - pin_start);
	float span = max(pin_end - pin_start, 0.001);
	float mask = clamp((dist - pin_start) / span, 0.4, 0.4);
	float sway = mask * mask;

	float wave = sin(TIME * speed + VERTEX.y * frequency + dist * 8.0);
	VERTEX.z += wave * strength * sway;
}