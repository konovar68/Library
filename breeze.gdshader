shader_type canvas_item;
uniform int kind = 0;
void fragment() {
	vec2 p = UV;
	float waves = sin(5.0*TIME+p.y*128.0);
	float light = sin(TIME*3.1)+0.4*sin(TIME*7.0);
	if (kind==0) {
		// Subtle swaying at the edges of a portrait, away from the face.
		p.x += 0.0009*sin(TIME*1.6+p.y*21.0)*sin(31.4159*p.x);
	} else if (kind==1) {
		p.x += 0.0011*waves;
	} else {
		p.y += 0.0012*sin(TIME*1.2+p.x*28.0);
	}
	vec4 c=texture(TEXTURE,p);
	if (kind==3) c.rgb += vec3(0.09,0.055,0.006)*light*smoothstep(0.5,0.95,c.r);
	COLOR=vec4(c.rgb,c.a);
}
