// Include inside fragment() so the engine can bind its built-in canvas sampler.
	// Keep fine lines when shrinking. When enlarging a small tile, restore
	// local contrast over one source texel, with a limit to prevent halos.
	vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
	vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	vec4 base = texture(TEXTURE, UV, -0.45);
	vec3 neighbours = texture(TEXTURE, UV + dx, -0.45).rgb
		+ texture(TEXTURE, UV - dx, -0.45).rgb
		+ texture(TEXTURE, UV + dy, -0.45).rgb
		+ texture(TEXTURE, UV - dy, -0.45).rgb;
	vec3 detail = clamp((base.rgb - neighbours * 0.25) * 0.62, vec3(-0.055), vec3(0.055));
	vec4 sharpened = vec4(clamp(base.rgb + detail, vec3(0.0), vec3(1.0)), base.a);
