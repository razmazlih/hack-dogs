shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Shared with lamp_lens on the same shell. Local offsets let one material
// light the rear number plate of every model without another light per car.
instance uniform float beam_level : instance_index(2);
instance uniform vec2 rear_plate : instance_index(3);
varying vec3 plate;

void vertex() {
	plate = vec3(VERTEX.x,VERTEX.yz-rear_plate);
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb+.055)/1.055,vec3(2.4)),COLOR.rgb/12.92,
				lessThan(COLOR.rgb,vec3(.04045)));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .63;
	if (rear_plate.y>1. && plate.z>-.035 && abs(plate.x)>.38 && plate.y+rear_plate.x<.4) {
		// The bores sit inside the stainless tips, out of direct light.
		ALBEDO *= .12;
		ROUGHNESS = .91;
		SPECULAR = .04;
	} else if (plate.z>-.048 && abs(plate.x)<.27 && abs(plate.y)<.081) {
		vec3 bulb = vec3(1.,.94,.81);
		vec2 from_lamp = vec2(abs(plate.x)-.1555,.0735-plate.y);
		if (abs(from_lamp.x)<.027 && abs(from_lamp.y)<.006 && plate.z<-.032) {
			EMISSION = bulb*beam_level*1.72;
		} else if (plate.z>-.016 && abs(plate.y)<.056) {
			// The twin downlights spread out and dim towards the lower edge.
			float lateral = from_lamp.x/(.084+from_lamp.y*.93);
			float light = (.21+.49*exp(-lateral*lateral))/(1.+from_lamp.y*9.);
			ROUGHNESS = .38;
			EMISSION = bulb*COLOR.rgb*light*beam_level;
		}
	}
}
