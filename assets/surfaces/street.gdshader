shader_type spatial;
uniform bool headlamps;
uniform vec3 vehicle;
uniform vec3 axis;
uniform float night;
uniform float wet;
uniform sampler2D road : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D brick : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D stucco : source_color,repeat_enable,filter_linear_mipmap;
varying vec3 pos;
varying float surface_id;
varying vec2 face;
varying vec2 local_uv;
varying float road_width;
void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	surface_id = INSTANCE_CUSTOM.x;
	local_uv = UV;
	road_width = length(MODEL_MATRIX[0].xyz);
	face = UV * vec2(abs(NORMAL.x)>.5 ? length(MODEL_MATRIX[2].xyz) : length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
}
void fragment(){
	vec3 base = COLOR.rgb;
	if(surface_id>8.5){
		// Ribbed roller shutters and a handle strip.
		base*=.68+.32*smoothstep(.0,.28,fract(face.y*8.));
		base*=1.-.47*step(.93,local_uv.y);
	} else if(surface_id>7.5){
		// Wrought iron balcony posts.
		float gap = abs(fract(face.x*4.)-.5);
		if(gap>.084 && abs(local_uv.y-.55)>.046) discard;
	} else if(surface_id>6.5){
		base=mix(base,vec3(.79,.69,.54),step(.69,fract(face.x*2.65)));
	} else if(surface_id>5.5){
		EMISSION=vec3(1.,.77,.42)*night*1.5;
	} else if(surface_id>4.5){
		float light=step(.42,fract(sin(dot(floor(pos/vec3(6.,3.,6.)),vec3(12.4,7.3,32.6)))*452.83));
		float frame = step(.965,fract(face.x*1.25)) + step(.96,fract(face.y*.88));
		base *= .74+.36*local_uv.y;
		base += vec3(.13,.18,.23)*pow(1.-abs(dot(NORMAL,VIEW)),3.);
		base = mix(base,vec3(.042,.04,.036),min(1.,frame));
		EMISSION=vec3(.96,.63,.26)*light*night*.64*(1.-min(1.,frame));
	} else if(surface_id>3.5){
		vec2 tile = fract(pos.xz*2.0);
		float joint = min(tile.x,tile.y);
		base *= (0.62 + 0.25*smoothstep(0.0,0.044,joint)) * (0.8+texture(road,pos.xz/4.).r);
	} else if(surface_id>2.5){
		base = texture(brick,face/vec2(3.,3.)).rgb * vec3(.86,.78,.7);
	} else if(surface_id>1.5){
		base *= texture(stucco,face/4.).rgb * 1.05;
	} else if(surface_id>.5){
		base = texture(road,pos.xz/3.).rgb * (.43+.16*texture(road,pos.zx/13.).r);
	}
	if(surface_id>1.5 && surface_id<3.5){
		float stain=texture(stucco,vec2(face.x*.3,pos.y*.09)).r;
		base *= (.55 + .45*smoothstep(0.1,2.7,pos.y+stain)) * (.81+.36*stain);
		base *= 1.-.21*step(.945,fract((pos.y+.05)/3.));
	}
	ALBEDO = base;
	ROUGHNESS = .87;
	if(surface_id>.5 && surface_id<1.5){
		float edge = (.5-abs(local_uv.x-.5))*road_width;
		float track = abs(abs(local_uv.x-.5)*road_width-road_width*.25);
		float rut = 1.-smoothstep(.06,.34,abs(track-.71));
		float dirt = (1.-smoothstep(.08,.91,edge))*texture(road,pos.xz*.7).r;
		ALBEDO=mix(base*(1.-.14*rut),vec3(.31,.22,.14),dirt*.57)*(1.-.27*wet);
		ROUGHNESS-=wet*.59;
		EMISSION+=base*night*(.095+.08*sin(pos.x*.33+pos.z*.26));
	}
	if(headlamps && pos.y<1.8){
		vec3 delta=pos-vehicle;
		float ahead=dot(delta,axis);
		float side=abs(dot(delta,vec3(-axis.z,0.,axis.x)));
		float spread=1.-smoothstep(.24,.68,side/max(ahead,1.));
		float falloff=smoothstep(1.4,4.,ahead)*(1.-smoothstep(5.,27.,ahead));
		EMISSION+=base*vec3(1.,.88,.61)*spread*falloff*(.16+.94*night);
	}
}
