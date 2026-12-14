extends Node2D

const WHITE = Color("f9f3df")
const GREEN = Color("7be1a7")
const GOLD = Color("ffda88")
const ORANGE = Color("ff934a")
const ICE = Color("81e4ff")
const RED_FX = Color("ff6255")

const GROUND = 554.0
const EDGE = 1800.0
var save_path = "user://vow.cfg"
const HERO = 0
enum {WOLF=1, RED, SIF, HOLLOW, GHOST, WRAITH, MANUS, HORN}
const NAMES = ["亚尔特留斯","灰狼","赤鬃 · 红狼","守墓者 · 希夫","失魂活尸","小隆德幽灵","吸魂鬼","深渊之父 · 马努斯","熔岩脊兽"]
# Maximum health, movement, reach, damage, windup, hurtbox radius
const DATA = [
	[], [68,215,82,10,.52,41],[305,225,139,17,.64,70],
	[670,168,189,19,.72,94],[102,126,105,14,.64,33],
	[84,144,131,13,.69,38],[455,153,163,20,.72,51],
	[1180,130,205,25,.84,101],[760,134,205,22,.89,110]]
const BOONS = [
	["狼之牙","普攻伤害提高 35%","剑术"],
	["风暴眼","旋转斩增加两次斩击","旋斩"],
	["落星","狼跳范围扩大，伤害提高 55%","狼跳"],
	["辉石","技能消耗减少 10 专注","秘术"],
	["磨刃石","普攻命中额外恢复 8 专注","剑术"],
	["狩猎印记","暴击率提高 25%","暴击"],
	["蓝泪石","受伤减少 25%","守护"],
	["血棘","每击杀一敌，恢复 8 生命","汲取"],
	["不屈之心","生命上限和当前生命增加 40","守护"],
	["曙光","补满原素瓶，治疗量增加 20","补给"],
	["疾风","技能冷却缩短 35%","秘术"],
	["迅影","翻滚耗力减半，留下伤敌剑气","闪避"],
	["焰纹戒","每三次命中引发一次爆裂","火焰"],
	["反击之誓","招架伤害翻倍，并恢复 12 生命","招架"],
	["月刃","连击第三剑释放穿透剑气","剑术"],
	["残火","生命不足一半时增伤 50%","绝境"],
	["熔角","狩猎战利品，全伤害提高 22%","异界"]]
const ZONES = ["林间墓道","苔痕回廊","赤鬃领地","誓约庭院","沉没的旧城","幽魂渡口","禁封地牢","深渊之底"]
const UPGRADES = ["生命上限 +10","所有伤害 +5%","专注回复 +2 / 秒"]
const SAVE_KEYS = ["bank","victories","best","ranks","muted","difficulty"]
var profile = {"bank":0,"victories":0,"best":0,"ranks":[0,0,0],"muted":false,"difficulty":1}
var fx = preload("res://sound.gd").new()
var rng = RandomNumberGenerator.new()
var visual = RandomNumberGenerator.new()
var mode = "title"
var old_mode = "title"
var cursor = 0
var buttons = []
var keys = {}
var buffer = {}
var clock = 0.0
var elapsed = 0.0
var room = 0
var hunt = false
var risk = false
var biome = 0
var modifier = 0
var relics = []
var options = []
var mobs = []
var waiting = []
var waves = []
var wave_index = 1
var wave_total = 1
var next_wave = 0.0
var sparks = []
var labels = []
var trails = []
var blasts = []
var shade = 0.0
var shake = 0.0
var freeze = 0.0
var camera = 0.0
var hint = ""
var hint_t = 0.0
var clear_t = 0.0
var gap = 0.0
var beat = 0
var beat_t = 0.0
var spawn_t = 0.0
var earned = 0
var kills = 0
var rerolls = 1
var xp = 0
var hp = 120.0
var cap = 120.0
var mp = 100.0
var sp = 100.0
var flask = 3
var x = 400.0
var y = GROUND
var vy = 0.0
var face = 1
var moving = false
var motion = "idle"
var age = 0.0
var dur = 0.0
var chain = 0
var chain_t = 0.0
var ticks = 0
var iframe = 0.0
var spent = 0.0
var q_cd = 0.0
var r_cd = 0.0
var veil = 0.0
var played = 0.0
var testing = false
var saved_ok = true

func _ready():
	get_tree().auto_accept_quit=false
	add_child(fx)
	rng.randomize()
	visual.randomize()
	if not testing: load_profile()
	fx.quiet = profile.muted
	get_window().focus_exited.connect(func():
		keys.clear()
		if mode == "play" and not testing: menu("pause"))
	menu("title")

func load_profile():
	var cfg = ConfigFile.new()
	if cfg.load(save_path) == OK:
		for key in SAVE_KEYS:
			profile[key] = cfg.get_value("oath",key,profile[key])

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST: close_game()

func close_game():
	set_physics_process(false)
	set_process_input(false)
	fx.quiet=true
	for v in fx.voices:
		v.stop()
		v.stream=null
	await get_tree().create_timer(.13).timeout
	get_tree().quit()

func save():
	if testing: return
	var cfg = ConfigFile.new()
	for key in SAVE_KEYS: cfg.set_value("oath",key,profile[key])
	saved_ok = cfg.save(save_path) == OK

func menu(next):
	mode = next
	cursor = 0
	buttons.clear()
	buffer.clear()
	veil = .25
	queue_redraw()

func announce(s,t=1.4):
	hint = s
	hint_t = t

func play_run():
	cap = 120.0 + 10*profile.ranks[0]
	hp = cap
	flask = 3
	relics = []
	hunt = false
	risk = false
	room = 0
	earned = 0
	xp = 0
	kills = 0
	rerolls = 1
	played = 0
	enter()

func enter():
	biome = 2 if hunt else int(room>=4)
	modifier = 0
	if not hunt and room in [1,4,5]:
		modifier = rng.randi_range(1,3)
	var pack = []
	match room:
		0: pack = [WOLF,WOLF,WOLF]
		1: pack = [WOLF,WOLF,WOLF,WOLF] if risk else [WOLF,WOLF,WOLF]
		2: pack = [RED]
		3: pack = [SIF]
		4: pack = [HOLLOW,GHOST,HOLLOW]
		5: pack = [HOLLOW,GHOST,GHOST,HOLLOW] if risk else [HOLLOW,GHOST,HOLLOW]
		6: pack = [WRAITH]
		7: pack = [MANUS]
	if hunt: pack = [HORN]
	waves=[]
	wave_index=1
	next_wave=0
	if not hunt:
		match room:
			0: waves=[[WOLF,WOLF,WOLF]]
			1:
				waves=[[WOLF,WOLF,WOLF],[WOLF,WOLF]]
				if risk: waves[1].append(RED)
			4: waves=[[GHOST,HOLLOW,HOLLOW],[GHOST,GHOST]]
			5:
				waves=[[HOLLOW,GHOST,GHOST],[HOLLOW,HOLLOW]]
				if risk: waves[1].append(WRAITH)
	wave_total=waves.size()+1
	waiting = []
	while pack.size():
		var index = rng.randi_range(0,pack.size()-1)
		waiting.append(pack.pop_at(index))
	mobs.clear()
	sparks.clear()
	trails.clear()
	labels.clear()
	blasts.clear()
	x = 360
	y = GROUND
	vy = 0
	camera = 0
	face = 1
	mp = 100
	sp = 100
	q_cd = 0
	r_cd = 0
	shake = 0
	freeze = 0
	iframe = 0
	spent = 0
	age = 0
	chain_t = 0
	elapsed = 0
	clear_t = 0
	spawn_t = 1.65
	motion = "idle"
	moving = false
	gap = .4
	spawn(870+rng.randi_range(-65,80))
	if waiting.size(): spawn(1210+rng.randi_range(-55,50))
	menu("play")
	announce(["","迷雾   ·   幽影加速","铁血   ·   敌人更强韧","流星   ·   警惕落火"][modifier] if modifier else zone())
	fx.play("bell",.67,-13)

func zone():
	return "异界狩猎 · 烬骨火山" if hunt else ZONES[room]

func spawn(px):
	var k = waiting.pop_front()
	var stats = DATA[k]
	var scale_hp = [1,1.19,1.76,2.38,1.32,1.3,1.95,2.52,2.15][k]
	if wave_index>1 and k in [RED,WRAITH]: scale_hp=.8
	var life = roundi(stats[0]*scale_hp*[.72,1.0,1.29][profile.difficulty]*(1.24 if modifier==2 else 1.0))
	mobs.append({"k":k,"x":float(px),"y":GROUND,"hp":life,"cap":life,"face":-1,"state":"walk","t":.42,
	"cycle":0,"pattern":0,"target":0.0,"flash":0.0,"guard":0.0,"hit":false,"phase":false,"horn":0,"broken":false,
	"boss":k in [SIF,MANUS,HORN,RED,WRAITH],"speed":stats[1],"reach":stats[2],"radius":stats[5],"pace":rng.randf_range(.92,1.08),"rush":0.0})

func roll_loot():
	options.clear()
	var bag = []
	for n in 16:
		if not relics.has(n): bag.append(n)
	for i in 3: options.append(bag.pop_at(rng.randi_range(0,bag.size()-1)))
	menu("loot")

func take(i):
	relics.append(i)
	if i == 8:
		cap += 40
		hp += 40
	if i == 9: flask = 3

func collect(n):
	profile.bank += n
	earned += n
	save()

func clear_room():
	fx.play("bell")
	if hunt:
		take(16)
		collect(4)
		hunt = false
		rest()
		enter()
		announce("熔角入手   ·   全伤害 +22%",2.3)
		return
	profile.best = maxi(profile.best,room+1)
	if room == 7:
		profile.victories += 1
		collect(7)
		menu("won")
		return
	collect(1+int(room in [2,3,6])+2*int(risk))
	if risk: rerolls += 1
	risk = false
	hp = minf(cap,hp+12)
	roll_loot()

func rest():
	hp = cap
	flask = 3

func choose(n):
	if n<0 or n>=buttons.size(): return
	fx.play("chime",.8+n*.09,-13)
	match mode:
		"title":
			match n:
				0: play_run()
				1: menu("camp")
				2: old_mode="title"; menu("help")
				3: profile.difficulty=(profile.difficulty+1)%3; save()
				4: close_game()
		"camp":
			if n==3: menu("title")
			else:
				var cost = 3+profile.ranks[n]*2
				if profile.ranks[n]<5 and profile.bank>=cost:
					profile.bank-=cost
					profile.ranks[n]+=1
					save()
					fx.play("bell")
		"help": menu(old_mode)
		"loot":
			if n==3:
				if rerolls>0:
					rerolls-=1
					roll_loot()
				return
			take(options[n])
			room+=1
			if room in [1,4,5]: menu("route")
			else: enter()
		"route":
			if room==4:
				rest()
				hunt = n==1
			else:
				risk = n==1
				if not risk: hp=minf(cap,hp+30)
			enter()
		"pause":
			match n:
				0: menu("play")
				1: old_mode="pause"; menu("help")
				2: menu("abandon")
		"abandon": menu("pause" if n==0 else "title")
		"dead","won":
			if n==0: play_run()
			else: menu("title")

func _input(e):
	if e is InputEventMouseMotion or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
		for i in buttons.size():
			if buttons[i].has_point(e.position):
				cursor=i
				if e is InputEventMouseButton: choose(i)
				return
	if not e is InputEventKey or e.echo: return
	var k = e.keycode
	keys[k] = e.pressed
	if not e.pressed: return
	if k==KEY_F11:
		var w = get_window()
		w.mode = Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif k==KEY_M:
		profile.muted=not profile.muted
		fx.quiet=profile.muted
		AudioServer.set_bus_mute(0,profile.muted)
		save()
	elif k==KEY_ESCAPE:
		match mode:
			"play": menu("pause")
			"pause": menu("play")
			"help": menu(old_mode)
			"abandon": menu("pause")
			"camp","dead","won": menu("title")
	elif mode=="play":
		buffer[k]=.15
	elif buttons.size():
		if k in [KEY_UP,KEY_LEFT,KEY_W,KEY_A,KEY_DOWN,KEY_RIGHT,KEY_S,KEY_D]:
			cursor=posmod(cursor+(-1 if k in [KEY_UP,KEY_LEFT,KEY_W,KEY_A] else 1),buttons.size())
			fx.play("chime",1.5,-22)
		elif k==KEY_ENTER or k==KEY_KP_ENTER: choose(cursor)
		elif k>=KEY_1 and k<=KEY_5: choose(k-KEY_1)

func tap(k):
	return buffer.get(k,0)>0

func act(s,t):
	motion=s
	age=0
	dur=t
	ticks=0
	buffer.clear()

func cost(q):
	return (30 if q else 24) - 10*int(3 in relics)

func step_player(dt):
	age+=dt
	iframe=maxf(0,iframe-dt)
	q_cd=maxf(0,q_cd-dt)
	r_cd=maxf(0,r_cd-dt)
	chain_t-=dt
	spent-=dt
	if spent<0: sp=minf(100,sp+dt*41)
	mp=minf(100,mp+dt*(7+profile.ranks[2]*2))
	var move = int(keys.get(KEY_D,false) or keys.get(KEY_RIGHT,false))-int(keys.get(KEY_A,false) or keys.get(KEY_LEFT,false))
	if motion!="leap" and age>=dur: motion="idle"
	moving=false
	var speed=0.0
	var cancel=motion=="attack" and ticks>0 and age>.18
	if motion=="idle" or cancel:
		if (tap(KEY_K) or tap(KEY_SHIFT)) and sp>=(12 if 11 in relics else 24):
			if move: face=move
			sp-=12 if 11 in relics else 24
			spent=.46
			act("roll",.365)
			iframe=.33
			fx.play("roll")
			if 11 in relics: strike(30,148,true)
		elif tap(KEY_L) and sp>=14:
			if move: face=move
			act("guard",.43)
			sp-=14
			spent=.38
			fx.play("swing",1.35)
		elif tap(KEY_Q) and q_cd<=0 and mp>=cost(true) and y>=GROUND:
			if move: face=move
			act("leap",1)
			mp-=cost(true)
			iframe=.18
			q_cd=3*(.65 if 10 in relics else 1)
			vy=-850
			fx.play("roll",1.3)
		elif tap(KEY_R) and r_cd<=0 and mp>=cost(false):
			if move: face=move
			act("spin",.69)
			mp-=cost(false)
			iframe=.17
			r_cd=2.5*(.65 if 10 in relics else 1)
		elif motion=="idle":
			if move: face=move
			speed=move*345
			moving=move!=0
			if (tap(KEY_SPACE) or tap(KEY_UP) or tap(KEY_W)) and y>=GROUND:
				vy=-815
				fx.play("step")
			if tap(KEY_E) and hp<cap and flask>0:
				act("heal",.54)
				flask-=1
				hp=minf(cap,hp+48+20*int(9 in relics))
				burst(x,y-60,GOLD,25)
				fx.play("bell",1.34)
			elif (tap(KEY_J) or keys.get(KEY_J,false)) and sp>=14:
				if not move:
					var nearest=200
					for e in mobs:
						if abs(e.x-x)<nearest and abs(e.x-x)>6:
							nearest=abs(e.x-x)
							face=sign(e.x-x)
				chain=(chain+1)%3 if chain_t>0 else 0
				chain_t=.83
				act("attack",[.325,.35,.49][chain])
				sp-=14
				spent=.38
				fx.play("swing",1.02-chain*.12)
	match motion:
		"attack":
			speed=face*(165 if age<.14 else 0)
			if ticks==0 and age>=[.095,.11,.16][chain]:
				ticks=1
				strike([30,36,54][chain]*(1.35 if 0 in relics else 1),150+chain*8,false)
				if chain==2 and 14 in relics: wave(x,face*755,true)
		"spin":
			speed=face*136
			var total=5 if 1 in relics else 3
			if ticks<total and age>.065+.59*ticks/total:
				ticks+=1
				fx.play("swing",1.24)
				strike(29,183,true)
		"roll": speed=face*710
		"hurt": speed=-face*140
		"leap":
			speed=face*(470 if age<.34 else 258)
			if age>=.34 and ticks==0:
				ticks=1
				vy=1180
				fx.play("swing",.76)
	x=clampf(x+speed*dt,54,EDGE-54)
	vy+=dt*2080
	y+=vy*dt
	if y>=GROUND:
		y=GROUND
		vy=0
		if motion=="leap" and ticks:
			act("land",.17)
			strike(145 if 2 in relics else 94,284 if 2 in relics else 207,true)
			burst(x,y-8,ICE,38)
			shake=9
			fx.play("quake")
	if motion in ["roll","spin","leap"] and clock-shade>.043:
		trails.append([x,y,hero_frame(),face,.19])
		shade=clock
	for k in buffer.keys():
		buffer[k]-=dt
		if buffer[k]<=0: buffer.erase(k)

func strike(amount,radius,around):
	for e in mobs:
		var d=(e.x-x)*face
		if e.hp<=0 or abs(d)>radius+e.radius or (not around and d < -e.radius-16): continue
		if abs((y-59)-(e.y-(92 if e.boss else 46)))>(123 if e.boss else 83): continue
		var dmg=amount
		if motion=="attack":
			mp=minf(100,mp+(12 if 4 in relics else 4))
			if e.k==WRAITH and e.state=="recover" and (x-e.x)*e.face>0:
				dmg*=.32
				fx.play("guard")
				pop(e.x,e.y-180,"格挡",GOLD)
		wound(e,dmg)

func wound(e,amount):
	if e.hp<=0: return
	xp+=1
	var crit = rng.randf()<(.33 if 5 in relics else .08)
	var power = (1+profile.ranks[1]*.05)*(1.22 if 16 in relics else 1.0)
	if 15 in relics and hp<cap*.5: power*=1.5
	if crit: power*=1.7
	if e.state=="stun": power*=1.4
	if xp%3==0 and 12 in relics:
		amount+=38
		burst(e.x,e.y-60,ORANGE,26)
	var n=roundi(power*amount)
	e.hp-=n
	e.flash=.11
	e.guard+=n
	freeze=.058 if crit or n>=70 else .033
	shake=6 if crit else 3
	fx.play("hit",visual.randf_range(.84,1.16))
	burst(e.x,e.y-67,GOLD if crit else ICE,13)
	pop(e.x+visual.randf_range(-24,24),e.y-(178 if e.boss else 119),str(n)+("!" if crit else ""),GOLD if crit else WHITE)
	if e.hp<=0:
		kills+=1
		burst(e.x,e.y-70,GOLD,42)
		if 7 in relics: hp=minf(cap,hp+8)
		return
	if e.k==HORN and not e.broken and (x-e.x)*e.face>=0:
		e.horn+=n
		if e.horn>=280:
			e.broken=true
			stun(e,2.35)
			announce("破角   ·   倒地追击",1.8)
			burst(e.x+e.face*89,e.y-128,ORANGE,52)
			fx.play("guard",.6)
			return
	if e.state!="stun":
		if e.guard>=(e.cap*.53 if e.boss else 52):
			stun(e,1.1 if e.boss else .39)
		elif not e.boss:
			e.x=clampf(e.x+face*15,52,EDGE-52)
			if e.state=="walk": stun(e,.18)

func stun(e,duration):
	e.state="stun"
	e.t=duration
	e.guard=0
	e.hit=true

func hurt(n):
	if iframe>0 or hp<=0: return
	hp=maxf(0,hp-roundi(n*[.63,1.0,1.22][profile.difficulty]*(.75 if 6 in relics else 1)))
	iframe=.84
	act("hurt",.21)
	shake=9
	freeze=.05
	burst(x,y-65,RED_FX,17)
	fx.play("hurt")
	if hp<=0:
		fx.play("bell",.4)
		menu("dead")

func wave(px,v,ours=false):
	blasts.append({"x":px,"v":v,"t":2.6,"mine":ours,"seen":[],"pillar":false})

func pillar(px):
	blasts.append({"x":clampf(px,48,EDGE-48),"v":0,"t":1.07,"mine":false,"seen":[],"pillar":true})

func hazards(dt):
	for b in blasts:
		b.t-=dt
		b.x+=dt*b.v
		if b.mine:
			for e in mobs:
				if not e in b.seen and abs(b.x-e.x)<e.radius+30:
					b.seen.append(e)
					wound(e,52)
		elif b.pillar:
			if b.t<.27 and not b.seen.size() and abs(b.x-x)<49 and y>GROUND-205:
				hurt(16)
				b.seen.append(1)
		elif abs(b.x-x)<36 and y>GROUND-64:
			hurt(15)
			b.t=0
		if b.t<=0: blasts.erase(b)

func enemy(e,dt):
	var k=e.k
	e.t-=dt
	e.flash=maxf(0,e.flash-dt)
	var d=x-e.x
	var dist=absf(d)
	var fast=1.18 if modifier==1 else 1.0
	if e.boss and not e.phase and e.hp<=e.cap*.48:
		e.phase=true
		announce("狂怒   ·   "+NAMES[k])
		burst(e.x,e.y-80,RED_FX,34)
		fx.play("quake")
	if e.phase: fast*=1.18
	e.y=GROUND-(42+sin(elapsed*3+e.pace)*14 if k==GHOST else 0)
	match e.state:
		"walk":
			e.face=1 if d>=0 else -1
			var trigger=e.reach+(118 if k in [WOLF,RED,SIF,GHOST,HORN] else 58)
			if dist>e.reach*.76:
				e.x+=dt*e.face*e.speed*fast*e.pace
			elif dist<e.radius*.8: e.x-=dt*e.face*90
			if dist<trigger and e.t<=0 and gap<=0:
				e.pattern=[0,2,1][e.cycle%3] if e.boss else 0
				if k==WRAITH: e.pattern=e.cycle%3
				e.cycle+=1
				e.rush=(585 if k in [WOLF,RED,SIF,HORN] and e.pattern==0 else (415 if k==GHOST else 224))*fast
				e.state="wind"
				e.wind=DATA[k][4]/fast*(1.28 if e.pattern==2 else 1)
				e.t=e.wind
				e.hit=false
				e.target=x
				gap=.55
				fx.play("roll",.67,-12)
				if e.pattern==2 and k==MANUS:
					for i in [-1,0,1]: pillar(x+i*165)
		"wind":
			if e.t<=0:
				e.state="strike"
				e.t=.36
				fx.play("swing",.78)
		"strike":
			var jump=k in [WOLF,RED,SIF,HORN] and e.pattern==0
			if jump: e.y-=sin(e.t*PI/.36)*47
			e.x+=dt*e.face*e.rush
			var f=(x-e.x)*e.face
			var sweep=e.pattern==1 and k in [SIF,RED,MANUS]
			if not e.hit and f<e.reach and f>(-e.reach if sweep else -e.radius) and abs(y-e.y)<(120 if e.boss else 86):
				e.hit=true
				if motion=="guard" and age<.24 and e.pattern!=2:
					stun(e,.83 if e.boss else 1.42)
					mp=minf(100,mp+28)
					sp=100
					if 13 in relics: hp=minf(cap,hp+12)
					wound(e,64 if 13 in relics else 32)
					fx.play("guard")
					burst(x+face*48,y-65,GOLD,34)
					announce("精准招架",.65)
					act("idle",0)
					iframe=.32
					return
				elif motion=="roll" and age<.21:
					mp=minf(100,mp+14)
					pop(x,y-155,"闪身",ICE)
				else:
					var before=hp
					hurt(DATA[k][3]+(6 if e.pattern==2 else 0))
					if k==WRAITH and e.pattern==2 and hp<before:
						e.hp=mini(e.cap,e.hp+65)
						mp=maxf(0,mp-18)
						pop(e.x,e.y-154,"+65",GREEN)
			if e.t<=0:
				e.state="recover"
				e.t=(.71 if e.boss else .82)/fast
				if k==WRAITH and e.pattern==0: e.t=.12
				if e.pattern==2:
					if k in [SIF,RED,HORN]:
						wave(e.x,-338)
						wave(e.x,338)
					shake=6
					fx.play("quake")
				elif e.phase and e.pattern==1 and k in [MANUS,HORN]:
					pillar(x)
		"stun","recover":
			if e.t<=0:
				e.state="walk"
				e.t=.12
	e.x=clampf(e.x,64,EDGE-64)

func combat(dt):
	played+=dt
	elapsed+=dt
	gap-=dt
	hint_t-=dt
	spawn_t-=dt
	step_player(dt)
	camera=lerpf(camera,clampf(x-590+face*93,0,EDGE-1280),1-exp(-6*dt))
	if modifier==3 and mobs.size() and int(elapsed/3.2)>int((elapsed-dt)/3.2): pillar(x)
	for e in mobs:
		if e.hp>0: enemy(e,dt)
		if mode!="play": return
		for other in mobs:
			if other==e or e.state!="walk" or other.hp<=0: continue
			var d=e.x-other.x
			if abs(d)<e.radius+other.radius:
				e.x=clampf(e.x+dt*(125 if d>=0 else -125),64,EDGE-64)
	mobs=mobs.filter(func(e):return e.hp>0)
	if waiting.size() and (not mobs.size() or (spawn_t<0 and mobs.size()<3)):
		var px=x+530 if x<EDGE-630 else x-530
		spawn(px)
		spawn_t=1.55
		burst(px,GROUND-48,ORANGE,25)
	if mobs.size():
		hazards(dt)
	elif waves.size():
		blasts.clear()
		if not next_wave:
			next_wave=1.45
			announce("增援接近   ·   %d / %d"%[wave_index+1,wave_total],1.35)
		next_wave-=dt
		if next_wave<=0:
			next_wave=0.0
			wave_index+=1
			waiting=waves.pop_front()
			var side=1 if x<EDGE*.5 else -1
			spawn(x+side*490)
			spawn(clampf(x-side*440,80,EDGE-80) if x>450 and x<EDGE-450 else x+side*740)
			spawn_t=1.28
	else:
		blasts.clear()
		clear_t+=dt
		if clear_t>.84: clear_room()

func _physics_process(dt):
	clock+=dt
	veil=maxf(0,veil-dt)
	beat_t-=dt
	if beat_t<=0:
		beat_t=.52 if mode=="play" else .86
		var note=[1.0,.84,.75,.94][int(beat/8.0)%4]
		if beat%4==0: fx.play("low",note,-16)
		if beat%4==2: fx.play("high",note,-19)
		if mode=="play" and beat%2==0: fx.play("step",.89,-18)
		if beat%8 in [1,4,7]: fx.play("chime",note*[.5,.75,1.0,1.125][beat%4],-27)
		beat+=1
	if mode=="play":
		if freeze>0: freeze-=dt
		else: combat(dt)
		shake=maxf(0,shake-dt*39)
		for p in sparks:
			p[0]+=dt*p[2]
			p[1]+=dt*p[3]
			p[3]+=780*dt
			p[4]-=dt
		sparks=sparks.filter(func(p):return p[4]>0)
		for p in labels:
			p[1]-=88*dt
			p[4]-=dt
		labels=labels.filter(func(p):return p[4]>0)
		for p in trails: p[4]-=dt
		trails=trails.filter(func(p):return p[4]>0)
	queue_redraw()

func pop(px,py,txt,col):
	labels.append([px,py,txt,col,.64])

func burst(px,py,col,n):
	for i in n:
		sparks.append([px,py,visual.randf_range(-390,390),visual.randf_range(-495,95),visual.randf_range(.14,.52),col])

func hero_frame():
	match motion:
		"attack":
			var frames=[[4,5,6,7],[8,5,12,0],[10,5,11,8]][chain]
			if not ticks: return frames[0]
			return frames[1 if age<dur*.57 else (2 if age<dur*.82 else 3)]
		"leap": return 9 if age<.2 else (10 if age<.34 else 6)
		"spin": return [4,5,6,8,12,5][int(age*17)%6]
		"roll": return 14
		"guard": return 12
		"heal": return 15
		"land": return 11
		"hurt": return 13
	if y<GROUND: return 9 if vy<0 else 6
	if moving: return [1,2,3,2][int(elapsed*13)%4]
	return 0
