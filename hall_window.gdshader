shader_type canvas_item;

uniform sampler2D views : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 quadrant;
uniform bool lamp;

// Координаты двух иллюстраций зала в нижней половине shift.png.
void fragment() {
	vec2 p = UV * vec2(1536.0, 1024.0) - vec2(lamp ? 0.0 : 768.0, 512.0);
	float x = p.x;
	float y = p.y;
	// Переплёт окна и подоконник остаются перед пейзажем.
	float vertical = min(min(abs(x - 279.0) - 3.0, abs(x - 330.0) - 1.0),
		min(abs(x - 390.0) - 4.0, min(abs(x - 452.0) - 3.0,
		min(abs(x - 503.0) - 1.0, abs(x - 561.0) - 3.0))));
	float horizontal = min(min(abs(y - 39.0), abs(y - 94.0)), min(abs(y - 157.0), abs(y - 198.0)));
	float glass = smoothstep(0.0, 4.0, vertical) * smoothstep(1.0, 4.0, horizontal);
	glass *= smoothstep(239.0, 278.0, x) * (1.0 - smoothstep(540.0, 597.0, x));
	glass *= smoothstep(8.0, 57.0, y) * (1.0 - smoothstep(226.0, 249.0, y));
	if (lamp) {
		float hood = 30.0 + 65.0 * smoothstep(29.0, 119.0, y);
		float radius = mix(hood, 13.0, smoothstep(167.0, 179.0, y));
		glass *= smoothstep(radius, radius + 10.0, abs(x - 391.0));
	} else {
		float chair = smoothstep(131.0, 151.0, y) * (1.0 - smoothstep(489.0, 505.0, x));
		glass *= 1.0 - chair;
	}
	vec2 scene = clamp((p - vec2(232.0, 5.0)) / vec2(372.0, 248.0), vec2(0.01), vec2(0.99));
	vec3 town = texture(views, (quadrant + scene) * 0.5).rgb;
	COLOR.rgb = mix(COLOR.rgb, town, glass * 0.95);
}
