shader_type canvas_item;

// Preserve CanvasItem fades while sampling the illustration, including atlas regions.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}


void fragment() {
	#include "res://detail.gdshaderinc"
	COLOR = tint * sharpened;
}
