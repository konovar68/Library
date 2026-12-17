shader_type canvas_item;

// Смягчаем края вырезанных предметов и убираем полупрозрачную дымку между ними.
void fragment() {
	COLOR.a *= smoothstep(0.20, 0.60, COLOR.a);
}
