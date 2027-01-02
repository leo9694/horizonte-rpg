extends RefCounted

# Máscaras originais em escala de cinza. O shader aplica cor, brilho e movimento.
static func make(kind:String) -> Texture2D:
	const files={'FIRE': 'Fireball_Texture.png', 'FLAME': 'Flame_Texture.png', 'FROST': 'IceRing_Texture.png', 'ICE': 'IceSpike_Texture.png', 'SEAL': 'Seal.png', 'RING': 'Ring_Texture.png', 'WAVE': 'Shockwave_Ground_Texture.png', 'SMOKE': 'Smoke_Texture.png', 'STAR': 'Star.png', 'ARC': 'Lightning_Texture.png', 'BURN': 'Burn_Mark.png', 'SHIELD': 'Shield.png', 'CONE': 'Shockwave_Cone.png'}
	var path="res://vfx/"+files.get(kind,"")
	if files.has(kind) and (not OS.has_feature("editor") or FileAccess.file_exists(path)) and ResourceLoader.exists(path):return load(path)
	const N=128
	var image=Image.create(N,N,false,Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p=(Vector2(x,y)+Vector2(.5,.5))*2./N-Vector2.ONE
			var r=p.length()
			var a=p.angle()
			var rim=absf(r-.8)
			var v=0.
			match kind:
				"STAR":v=exp(-7.*r)+exp(-38.*minf(absf(p.x),absf(p.y)))*(1.-r)
				"RING":v=exp(-32.*rim)+.45*exp(-60.*absf(r-.71))
				"FROST":v=exp(-27.*absf(r-.74-.1*cos(12.*a)))+.5*exp(-20.*rim)
				"SEAL","SHIELD":
					v=exp(-40.*rim)+exp(-45.*absf(r-.61))+.7*exp(-34.*absf(r-.5-.22*cos(6.*a)))
					if r>.64 and r<.79:v+=maxf(0.,cos(a*36.))**8
				"ICE":v=1.-smoothstep(.12,.22,absf(p.x)+absf(p.y)*.23)
				"ARC":v=exp(-32.*absf(p.x-.12*sin(p.y*12.)-.035*cos(p.y*43.)))
				"WAVE","CONE":v=exp(-14.*absf(r-.79-.025*sin(21.*a)))*(1. if kind=="WAVE" else smoothstep(.2,.85,-p.y))
				"SMOKE","BURN":v=(1.-r)*(.7+.22*sin(p.x*18.+sin(10.*p.y))+.1*cos(a*13.))
				_:v=1.-smoothstep(.08,.88,r+.12*sin(a*7.+r*5.)+.05*sin(a*15.))
			v=clampf(v*(1.-smoothstep(.87,1.,r)),0.,1.)
			image.set_pixel(x,y,Color(1.,1.,1.,v))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
