shader_type spatial;
render_mode unshaded, cull_disabled;

uniform bool subdued = false;

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

void vertex() {
	float t = TIME * mix(5.2, 8.6, INSTANCE_CUSTOM.r) + TAU * INSTANCE_CUSTOM.g;
	float beat = sin(t);
	float gesture = floor(INSTANCE_CUSTOM.b * 4.0);
	float side = UV.x;
	if (abs(side) > 0.5) {
		vec3 shoulder = vec3(side * 0.43, 1.23, 0.0);
		vec3 arm = VERTEX - shoulder;
		if (subdued) {
			// Rest at the sides, clasp both hands, or hold one arm close.
			bool clasp = gesture == 1.0;
			bool folded = (gesture == 2.0 && side > 0.0) || (gesture == 3.0 && side < 0.0);
			if (clasp || folded) {
				arm.yz = turn(clasp ? -1.05 : -1.48) * arm.yz;
				arm.xz = turn(side * (0.76 + 0.025*sin(t*0.23))) * arm.xz;
			} else {
				arm.xy = turn(side * (0.08 + 0.035*sin(t*0.21))) * arm.xy;
			}
		} else if (gesture < 1.0) {
			// Clap in front of the chest.
			arm.yz = turn(-1.6) * arm.yz;
			arm.xz = turn(side * (0.32 + 0.23 * beat)) * arm.xz;
		} else {
			float lift;
			if (gesture < 2.0) {
				// Alternating fist pumps.
				lift = 1.64 + side * beat * 0.87;
			} else if (gesture < 3.0) {
				// Wave with one hand.
				lift = side > 0.0 ? 2.26 + 0.38 * beat : 0.22;
			} else {
				// Both arms up on the jump.
				lift = 1.68 + 0.78 * beat;
			}
			arm.xy = turn(side * lift) * arm.xy;
		}
		VERTEX = shoulder + arm;
	}
	if (subdued) {
		// Lower the gaze and shift weight slowly, keeping both feet planted.
		float upper = smoothstep(0.45,1.35,VERTEX.y);
		vec2 torso = VERTEX.yz - vec2(0.65,0.0);
		VERTEX.yz += upper * (turn(0.105 + 0.035*sin(t*0.19)) * torso - torso);
		VERTEX.x += upper * 0.045*sin(t*0.13);
	} else if (gesture >= 3.0) {
		VERTEX.y += 0.26 * max(0.0, beat);
	} else {
		VERTEX.xy = turn(0.04 * sin(t * 0.5)) * VERTEX.xy;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
