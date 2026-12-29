shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D paint : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 ink : source_color;
uniform vec3 shade : source_color;
uniform vec3 outline : source_color;
uniform float design;
uniform vec2 size;

void fragment() {
	// Paint directly on a ribbed shutter. Keep each sample in its atlas row.
	vec2 p = (UV - 0.5) / size + 0.5;
	vec2 uv = clamp(p, vec2(0.004), vec2(0.996));
	uv.y = (uv.y + design) * 0.25;
	vec4 mask = texture(paint, uv);
	vec3 face = mix(ink, shade, smoothstep(0.30, 0.94, p.y) * 0.66);
	vec3 color = mask.r * face + mask.g * shade + mask.b * outline;
	color = mix(color, vec3(1.0), min(mask.r,mask.g));
	float slat = fract(UV.y * 22.0);
	float rib = 1.0 - 0.2 * (1.0 - smoothstep(0.0, 0.16, slat)) + 0.08 * step(0.91, slat);
	float shadow = 0.67 + 0.33 * smoothstep(0.0, 0.19, UV.y);
	ALBEDO = mix(vec3(0.53,0.54,0.68),color,mask.a) * rib * shadow;
}
