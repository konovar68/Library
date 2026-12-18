shader_type canvas_item;

// UVs are those of the full illustration even on tall, cropped displays.
// Measure distance in firebox half-widths from the top of the log pile.
uniform bool animate = true;
uniform bool detailed = true;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - vec2(0.469, 0.475)) * vec2(941.0, -1672.0) / 190.0;
	float t = animate ? TIME : 2.5;
	float pulse = 0.94 + 0.05 * sin(7.0*t) + 0.04 * sin(11.0*t);
	float glow = max(0.0, 1.0 - length((p - vec2(0.0, 0.27)) * vec2(0.45, 0.47)));
	vec3 rgb = COLOR.rgb;
	if (detailed) {
		#include "res://detail.gdshaderinc"
		rgb = sharpened.rgb;
	}
	// Amber light on the surround, with a brighter reflection on the bricks.
	rgb += pulse * glow * glow * vec3(0.86, 0.27, 0.035) * (1.0 - rgb);
	if (abs(p.x) < 0.98 && p.y > -0.55 && p.y < 1.3) {
		vec2 wind = vec2(p.x*4.5, p.y*3.3 - t*2.7);
		float drift = noise_at(wind) - 0.5;
		float grain = noise_at(wind*2.6 + drift) - 0.5;
		float wisps = noise_at(wind * vec2(5.4, 3.8) + 1.6 * grain) - 0.5;
		float y = p.y + 0.10 * p.x*p.x;
		float x = p.x + (drift * 0.43 + grain * 0.22 + wisps * 0.055) * (max(y,0.0) + 0.21);
		float heat = 0.0;
		for (int i = 0; i < 6; i++) {
			float k = float(i);
			float center = (k - 2.5) * 0.232;
			float h = 0.89 - 1.1 * center * center + 0.19 * sin(3.2*t + k*7.9) + 0.1 * sin(5.1*t - k*3.2);
			float rise = max(y,0.0) / h;
			float curve = sin(rise*6.5 - t*3.0 + k*4.1);
			float width = 0.159 + 0.045 * curve;
			float edge = abs(x - center + rise * (0.12*center + 0.06*curve)) / width;
			heat = max(heat, 1.0 - rise - edge * 0.76 + 0.37 * drift + grain * 0.42 + wisps * 0.19);
		}
		float foot = smoothstep(-0.13, 0.12, y + drift*0.19 + grain*0.12 + wisps*0.05);
		float mask = (1.0 - smoothstep(0.78, 0.96, abs(p.x))) * (1.0 - smoothstep(1.0,1.22,p.y));
		heat *= mask * foot;
		vec3 fire = mix(vec3(1.0,0.16,0.008), vec3(1.0,0.74,0.10), smoothstep(0.01,0.35,heat));
		fire = mix(fire, vec3(1.0,0.99,0.79), smoothstep(0.42,0.93,heat));
		rgb = mix(rgb, fire, smoothstep(0.0,0.13,heat) * (0.36 + 0.64*foot));
		// Rising sparks fade out below the arch.
		vec2 cell = vec2(p.x*9.0, p.y*4.0 - t*1.7);
		float seed = hash(floor(cell));
		float spark = length((fract(cell)-0.5)*vec2(1.0,1.8));
		rgb += vec3(1.0,0.65,0.15) * (1.0-smoothstep(0.02,0.09,spark)) *
			step(0.84,seed) * mask * smoothstep(0.0,0.5,y);
		// Glowing gaps between the logs, fading before the iron grate.
		float coal = (1.0 - smoothstep(0.02,0.23,abs(y + 0.06))) * (1.0 - smoothstep(0.5,0.9,abs(p.x)));
		rgb += vec3(0.49,0.10,0.012) * coal * (1.0 + grain) * (1.0 - rgb);
	}
	COLOR.rgb = rgb;
}
