shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://warsaw_flash.gdshaderinc"
uniform vec3 source_pos;
varying vec3 world_pos;

void vertex(){
	world_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	float light = 1.0-smoothstep(0.0,14.0,distance(world_pos,source_pos));
	ALBEDO = COLOR.rgb + vec3(1.0,0.38,0.09)*flare(TIME)*light;
}
