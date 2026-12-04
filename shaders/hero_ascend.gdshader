shader_type canvas_item;

uniform float recolor_strength : hint_range(0.0, 1.0) = 0.0;
uniform float hue_shift : hint_range(-1.0, 1.0) = 0.0;
uniform vec4 armor_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 accent_glow_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float outline_width : hint_range(0.0, 6.0) = 0.0;
uniform vec4 outline_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float sheen_intensity : hint_range(0.0, 1.5) = 0.0;
uniform float sheen_speed : hint_range(0.1, 4.0) = 1.1;
uniform float prism_mode : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float ascend_flash : hint_range(0.0, 1.0) = 0.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec4 base_mod = COLOR;

	if (tex.a > 0.1) {
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float ink_mask = smoothstep(0.12, 0.28, lum);

		vec3 col = tex.rgb;
		if (recolor_strength > 0.001) {
			vec3 hsv = rgb2hsv(col);
			hsv.x = fract(hsv.x + hue_shift + 1.0);
			hsv.y = clamp(hsv.y * 1.12, 0.0, 1.0);
			vec3 shifted = hsv2rgb(hsv);
			vec3 tinted = mix(shifted, shifted * armor_tint.rgb * 1.25, 0.62);
			float hi_mask = smoothstep(0.55, 0.92, lum);
			tinted = mix(tinted, accent_glow_color.rgb, hi_mask * 0.35);
			col = mix(col, tinted, recolor_strength * ink_mask);
		}

		if (prism_mode > 0.01) {
			float irid_h = fract(UV.x * 0.6 + UV.y * 0.4 + TIME * 0.25);
			vec3 irid = hsv2rgb(vec3(irid_h, 0.65, 1.0));
			float hi = smoothstep(0.42, 0.88, lum);
			col = mix(col, col * 0.65 + irid * 0.55, prism_mode * hi * 0.45 * ink_mask);
		}

		if (sheen_intensity > 0.001) {
			float sweep_pos = fract(TIME * sheen_speed * 0.35) * 2.4 - 0.6;
			float diag = (UV.x * 0.7 + UV.y * 0.55);
			float band = exp(-pow((diag - sweep_pos) * 9.5, 2.0));
			col += accent_glow_color.rgb * band * sheen_intensity * ink_mask * 0.55;
		}

		col = mix(col, vec3(1.0, 1.0, 1.0), clamp(flash_amount, 0.0, 1.0));
		vec3 asc_col = mix(accent_glow_color.rgb, vec3(1.0, 0.98, 0.90), 0.72);
		col = mix(col, asc_col, clamp(ascend_flash, 0.0, 1.0));

		COLOR = vec4(clamp(col, vec3(0.0), vec3(2.0)), tex.a) * base_mod;
	} else if (outline_width > 0.05) {
		vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
		float max_a = 0.0;
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(-px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).a);
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(0.0, -px.y), vec2(0.0), vec2(1.0))).a);
		vec2 dpx = px * 0.7071;
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(dpx.x, dpx.y), vec2(0.0), vec2(1.0))).a);
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(-dpx.x, dpx.y), vec2(0.0), vec2(1.0))).a);
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(dpx.x, -dpx.y), vec2(0.0), vec2(1.0))).a);
		max_a = max(max_a, texture(TEXTURE, clamp(UV + vec2(-dpx.x, -dpx.y), vec2(0.0), vec2(1.0))).a);

		if (max_a > 0.25) {
			float pulse = 0.78 + 0.22 * sin(TIME * 4.2);
			vec3 ocol = outline_color.rgb;
			if (prism_mode > 0.5) {
				ocol = mix(ocol, hsv2rgb(vec3(fract(TIME * 0.35 + UV.y), 0.75, 1.0)), 0.55);
			}
			vec3 final_o = mix(ocol * pulse, vec3(1.0, 0.98, 0.90), clamp(ascend_flash, 0.0, 1.0));
			COLOR = vec4(final_o, outline_color.a * max_a * pulse) * base_mod;
		} else {
			COLOR = vec4(0.0, 0.0, 0.0, 0.0);
		}
	} else {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	}
}
