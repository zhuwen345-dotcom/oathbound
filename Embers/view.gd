extends "res://arena.gd"

const KNIGHT = preload("res://art/knight.png")
const FOES = preload("res://art/foes.png")
const BEASTS = preload("res://art/beasts.png")
const WORLD = preload("res://art/world.png")
const HUNT = preload("res://art/hunt.png")
const BRIDGE = preload("res://art/bridge.png")
const DARK = Color("090f19")
const DIM = Color("b5c8ca")
# Atlas rectangles and pivot at the feet, in original image pixels.
const POSES = [
	[8,24,294,268,157],[324,42,292,241,451],[627,49,296,229,773],[954,53,296,224,1091],
	[6,312,259,302,146],[314,377,356,225,457],[635,403,310,197,763],[947,370,302,233,1087],
	[7,738,301,181,153],[315,656,308,241,477],[634,624,281,287,782],[932,712,275,206,1088],
	[6,981,302,239,147],[311,968,291,242,451],[619,1015,294,176,757],[937,1041,313,170,1100]]
const FRAMES = [
	[],
	[[22,35,369,208,202],[413,75,355,168,569],[827,33,419,203,1025]],
	[],
	[[17,249,399,231,201],[421,276,384,198,585],[810,247,441,222,1000]],
	[[20,875,330,340,154],[395,891,319,319,535],[744,919,509,287,954]],
	[[1,389,315,382,163],[362,382,350,389,518],[750,387,503,374,960]],
	[[0,821,335,366,141],[335,794,358,388,543],[715,861,538,329,924]],
	[[12,481,390,385,179],[403,477,351,383,559],[762,528,491,314,984]],
	[[0,105,399,245,185],[401,10,383,340,587],[785,113,468,237,1002]]]
const SIZES=[.55,.36,.62,.92,.42,.37,.52,.78,.93]
var font=SystemFont.new()
var title_font=SystemFont.new()
var offset=0.0

func _ready():
	font.font_names=PackedStringArray(["Microsoft YaHei","Noto Sans CJK SC","SimHei"])
	title_font.font_names=PackedStringArray(["STZhongsong","SimSun","Microsoft YaHei"])
	title_font.font_weight=700
	super()

func box(a,b,w,h,c):
	draw_rect(Rect2(a,b,w,h),c)

func line(a,b,z,h,c,w=1.0):
	draw_line(Vector2(a,b),Vector2(z,h),c,w,true)

func txt(s,a,b,size=18,c=WHITE,align=0,f=font):
	var width=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pos=Vector2(round(a-width*align),round(b))
	draw_string(f,pos+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(0,0,0,.72*c.a))
	draw_string(f,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func jewel(a,b,r,c):
	draw_colored_polygon(PackedVector2Array([Vector2(a,b-r),Vector2(a+r,b),Vector2(a,b+r),Vector2(a-r,b)]),c)

func bar(a,b,w,h,ratio,c):
	box(a-2,b-2,w+4,h+4,Color("10131be8"))
	box(a,b,w,h,Color("332c35"))
	box(a,b,w*clampf(ratio,0,1),h,c)
	line(a,b,a+w*clampf(ratio,0,1),b,c.lightened(.48))
	line(a,b+h+1,a+w,b+h+1,Color("958771"))

func shade_band(top,bottom,opacity,reverse=false):
	for i in 48:
		var v=i/47.0
		var h=(bottom-top)/48.0
		box(0,round(top+i*h),1280,round(top+(i+1)*h)-round(top+i*h),Color(.008,.015,.035,opacity*pow(v if reverse else 1-v,1.65)))

func landscape(b,scroll,pan):
	var bg=HUNT if b==2 else WORLD
	var width=1860 if b==2 else 3360
	var left= -clampf(pan+scroll*.38+(860 if b!=2 else 0),0,width-1280)
	draw_texture_rect_region(bg,Rect2(left,-4,width,598),Rect2(0,0 if b==2 else 362*b,2172,724 if b==2 else 361))
	box(0,0,1280,603,Color(.015,.026,.055,.14))
	box(0,584,1280,136,DARK)
	var base=[99,404,705][b]
	draw_texture_rect_region(BRIDGE,Rect2(-scroll-8,513,1820,219),Rect2(0,base-31,1774,214))
	shade_band(565,720,.94,true)
	shade_band(0,210,.78)
	var wind_time=clock if mode=="title" else elapsed
	for i in 73:
		var px=fposmod(i*159.57-wind_time*(7+i%17)-scroll*(.45+i%4*.23),1290)
		var py=fposmod(i*87.7+sin(wind_time+i)*16+wind_time*(10+i%21)*(1 if b==0 else -1),600)
		var c=Color([GOLD,ICE,ORANGE][b],.38+sin(i+wind_time*2)*.25)
		line(px,py,px+2+i%4,py+sin(i+wind_time)*3,c,1+i%3)

func sprite(sheet,r,px,py,dir,s,tint=Color.WHITE,angle=0.0):
	var origin=Vector2(r[0]-r[4],-r[3])
	draw_set_transform(Vector2(px,py-r[3]*s*.48),angle,Vector2(dir*s,s))
	origin.y+=r[3]*.48
	draw_texture_rect_region(sheet,Rect2(origin,Vector2(r[2],r[3])),Rect2(r[0],r[1],r[2],r[3]),tint)
	draw_set_transform(Vector2.ZERO)

func shadow(px,w):
	draw_set_transform(Vector2(px,GROUND+1),0,Vector2(1,.115))
	draw_circle(Vector2.ZERO,w,Color(0,0,0,.58))
	draw_set_transform(Vector2.ZERO)

func crescent(px,py,dir,r,a,b,color,squash=1.0):
	for layer in 3:
		var points=PackedVector2Array()
		var thick=[.29,.145,.045][layer]
		for i in 33:
			var t=i/32.0
			var theta=lerpf(a,b,t)
			points.append(Vector2(px+dir*r*cos(theta),py+squash*r*sin(theta)))
		for i in range(32,-1,-1):
			var t=i/32.0
			var theta=lerpf(a,b,t)
			var rr=r*(1-sin(PI*t)*thick)
			points.append(Vector2(px+dir*rr*cos(theta),py+squash*rr*sin(theta)))
		draw_colored_polygon(points,[Color(color,.24),Color(color,.69),Color(WHITE,.94)][layer])

func hero():
	var px=x-offset
	var pose=hero_frame()
	shadow(px,67)
	for p in trails:
		sprite(KNIGHT,POSES[p[2]],p[0]-offset,p[1],p[3],.55,Color(.39,.81,1,p[4]*2))
	var angle=0.0
	if motion=="roll": angle=TAU*age*face/dur
	if motion=="leap": angle=TAU*minf(age/.38,1.0)*face
	var dir=face
	if motion=="spin" and int(age*9)%2: dir=-face
	var tint=Color(2.5,1.05,1.05) if motion=="hurt" else Color.WHITE
	if iframe>0 and motion=="idle": tint.a=.72+.18*sin(clock*45)
	sprite(KNIGHT,POSES[pose],px,y,dir,.55,tint,angle)
	if motion=="attack" and ticks and age<dur*.81:
		var theta=clampf((age-.07)/dur*2,0,1)*2.3-.67
		crescent(px,y-73,face,146+chain*9,theta-2.1,theta,ICE,-.79 if chain==1 else .79)
	elif motion=="guard":
		crescent(px,y-63,face,102,-1.06,1.06,GOLD if age<.24 else DIM,.93)
	elif motion=="spin":
		for i in 2: crescent(px,y-67,face,181,age*27+i*PI,age*27+2.87+i*PI,ICE,.35)
	elif motion=="land":
		for d in [-1,1]: crescent(px,y,d,(284 if 2 in relics else 207)*(.5+.5*age/dur),-1.6,0,ICE,.23)
	elif motion=="leap" and ticks:
		crescent(px,y-75,face,146,-2.1,.64,ICE)
	elif motion=="heal":
		for i in 6: line(px-32+i*13,y-age*200,px-32+i*13,y-age*200-29,GOLD,2)

func monster(e):
	var px=e.x-offset
	var wind=e.state=="wind"
	var attack=e.state=="strike"
	var crouch=e.state=="stun"
	var pose=2 if attack else (1 if wind or crouch else 0)
	var k=e.k
	var r=FRAMES[WOLF if k==RED else k][pose]
	var s=SIZES[k]
	var col=Color(1.65,.53,.32) if k==RED else Color.WHITE
	if e.flash>0: col*=Color(2.9,2.4,2.4)
	if e.phase: col*=Color(1.22,.82,.8)
	var walk=e.state=="walk" and abs(e.x-x)>e.reach*.76
	var py=e.y-abs(sin(elapsed*10))*7 if walk else e.y
	var high=e.y-r[3]*s
	shadow(px,e.radius+14)
	if wind:
		var red=e.pattern==2
		var c=RED_FX if red else GOLD
		var reach=e.reach+e.rush*.36
		var start=px if e.face>0 else px-reach
		if e.pattern==1 and k in [SIF,RED,MANUS]:
			start=px-reach
			reach*=2
		box(start,GROUND-9,reach,9,Color(c,.21))
		box(start,GROUND-5,reach*(1-e.t/e.wind),4,c)
		var label=["突袭","横扫","危"][e.pattern]
		if k==WRAITH: label=["连斩","斩击","危 · 吸魂"][e.pattern]
		if k==MANUS: label=["重拳","横扫","危 · 深渊"][e.pattern]
		txt(label,px,high-33,21,c,.5)
		jewel(px,high-17,6,c)
	sprite(BEASTS if k in [HORN,GHOST,WRAITH] else FOES,r,px,py,e.face,s,col,.09*e.face if crouch else 0.0)
	if attack:
		crescent(px,py-70,e.face,e.reach+24,-1.9+(.36-e.t)*3,.4+(.36-e.t)*3,ORANGE if k!=GHOST else ICE,.59)
	if not e.boss: bar(px-32,high-6,64,4,e.hp/float(e.cap),RED_FX)
	if crouch and e.boss: txt("失衡",px,high-16,18,GOLD,.5)
	if px<-25 or px>1305:
		txt("◀" if px<0 else "▶",25 if px<0 else 1255,480,23,ORANGE,.5)

func scene():
	offset=camera+sin(clock*236)*shake
	landscape(biome,offset,120+room*34)
	for b in blasts:
		var px=b.x-offset
		if b.pillar:
			if b.t>.27:
				box(px-49,GROUND-210,98,210,Color(RED_FX,.13))
				line(px-49,GROUND,px+49,GROUND,RED_FX,4)
				jewel(px,GROUND-220,7,RED_FX)
			else:
				for i in 8:
					var dx=px-44+i*12
					line(dx,GROUND,px+sin(i)*18,GROUND-194-sin(i*14)*22,Color(RED_FX,.74),10)
				line(px,GROUND,px,GROUND-211,WHITE,6)
		else: crescent(px,GROUND-38,sign(b.v),46,-1.69,1.51,ICE if b.mine else ORANGE)
	for e in mobs: monster(e)
	hero()
	for p in sparks:
		var a=Vector2(p[0]-offset,p[1])
		draw_line(a,a+Vector2(p[2],p[3])*.03,Color(p[5],minf(p[4]*4,1)),2,true)
	for p in labels: txt(p[2],p[0]-offset,p[1],23,Color(p[3],minf(1,p[4]*4)),.5)
	if motion=="hurt": box(0,0,1280,720,Color(.8,.08,.05,.1))
	hud()

func hud():
	box(0,0,1280,111,Color(.015,.027,.045,.36))
	txt("亚尔特留斯",38,38,21,WHITE)
	txt("%d  /  %d"%[ceili(hp),cap],347,37,17,WHITE,1)
	bar(39,51,308,12,hp/cap,Color("de4955"))
	bar(39,71,247,8,mp/100,Color("3f9cf9"))
	bar(39,87,235,6,sp/100,GREEN)
	txt("%d FP"%int(mp),349,84,14,ICE,1)
	txt("第 %02d 幕    /    08"%(room+1),1240,36,16,GOLD,1)
	txt(zone(),1240,68,24,WHITE,1,title_font)
	txt("余烬  %d     ·     遗物  %d"%[profile.bank,relics.size()],1240,94,15,DIM,1)
	for i in 8:
		jewel(536+i*30,42,8 if room==i else 4,GOLD if i<=room else Color("706870"))
		if i<7: line(545+i*30,42,557+i*30,42,Color("978365"))
	if hint_t>0: txt(hint,640,176,29,Color(WHITE,minf(1,hint_t*3)),.5,title_font)
	if clear_t>0 and mode=="play": txt("前路已开",640,273,36,GOLD,.5,title_font)
	for i in 3:
		var a=32+i*149
		var cd=[q_cd,r_cd,0][i]
		var ready=cd<=0 and (mp>=cost(i==0) if i<2 else flask>0)
		var c=[ICE,ICE,GOLD][i] if ready else DIM
		box(a,618,139,67,Color("080f1dea"))
		line(a,618,a+139,618,c,2)
		txt(["Q","R","E"][i],a+22,660,24,c,.5)
		txt(["狼跳","旋转斩","原素瓶"][i],a+46,645,18)
		txt(("%.1f 秒"%cd if cd>0 else "%d FP"%cost(i==0)) if i<2 else "%d / 3"%flask,a+46,672,16,c)
	var elites=mobs.filter(func(m):return m.boss)
	if elites:
		var e=elites[0]
		var extra="狂怒" if e.phase else "守关者"
		if e.k==HORN: extra="已破角" if e.broken else "角耐久  %d"%maxi(0,280-e.horn)
		txt(NAMES[e.k],533,636,21,WHITE)
		txt(extra,1235,636,17,GOLD,1)
		bar(534,650,700,13,e.hp/float(e.cap),Color("c04052"))
		bar(534,673,700,4,e.guard/(e.cap*.53),GOLD)
	else:
		txt("第 %d / %d 波     ·     剩余敌人   %d"%[wave_index,wave_total,mobs.size()+waiting.size()],1238,642,20,WHITE,1)
		txt("J  挥剑      K  翻滚      L  招架      空格  跳跃      Esc  暂停",1238,676,16,DIM,1)

func button(a,b,w,h,s,small=false):
	var i=buttons.size()
	buttons.append(Rect2(a,b,w,h))
	var selected=cursor==i
	var col=GOLD if selected else DIM
	box(a,b,w,h,Color("d6b473") if selected else Color("101a25ec"))
	line(a,b+h,a+w,b+h,Color("ae9360"))
	if selected:
		jewel(a+20,b+h*.5,5,DARK)
		draw_string(font,Vector2(a+40,b+h*.5+7),s,HORIZONTAL_ALIGNMENT_LEFT,-1,17 if small else 20,DARK)
	else:
		txt(s,a+40,b+h*.5+7,17 if small else 20,col)
	txt(str(i+1),a+w-16,b+h*.5+6,14,Color("867456") if selected else DIM,1)

func title():
	landscape(0,0,240+sin(clock*.14)*38)
	for i in 128: box(i*7,0,7.2,720,Color(.013,.029,.048,.97*(1-pow(i/128.0,2.3))))
	shadow(881,142)
	sprite(KNIGHT,POSES[0],894,563,1,1.64,Color.WHITE,sin(clock*1.7)*.007)
	txt("O A T H B O U N D     /     深 渊 回 响",97,120,18,GOLD)
	txt("誓火",86,236,99,WHITE,0,title_font)
	line(97,268,448,268,Color("ad9059"))
	jewel(459,268,5,GOLD)
	txt("余烬  %d      最远  %d / 8      通关  %d"%[profile.bank,profile.best,profile.victories],98,306,17)
	var titles=["踏入深渊","余烬篝火","战斗手册","难度    "+["余火","标准","深渊"][profile.difficulty],"退出游戏"]
	for i in 5: button(96,341+i*59,355,48,titles[i])
	txt("方向键选择   /   回车确认",98,678,16,DIM)
	txt("M   "+("开启声音" if profile.muted else "静音")+"       F11   全屏",1220,678,16,DIM,1)

func overlay():
	var text_top={"loot":"择取遗物","route":"命运岔口","camp":"余烬篝火","pause":"誓火未熄","help":"战斗手册","abandon":"结束本次远征？","won":"深渊已息","dead":"誓约未竟"}[mode]
	if mode in ["camp","help"]: landscape(0,0,376)
	else: scene()
	box(0,0,1280,720,Color("030810d9"))
	txt("O A T H B O U N D",640,89,15,GOLD,.5)
	txt(text_top,640,163,46,WHITE,.5,title_font)
	match mode:
		"loot":
			txt("第 %d 幕完成    ·    生命 %d / %d    ·    获得的遗物持续至本局结束"%[room+1,ceil(hp),cap],640,215,18,DIM,.5)
			for i in options.size():
				var data=BOONS[options[i]]
				var a=101+i*364
				var c=GOLD if cursor==i else DIM
				buttons.append(Rect2(a,268,348,235))
				box(a,268,348,235,Color("222834") if cursor==i else Color("0c1421"))
				draw_rect(Rect2(a,268,348,235),c,false,1.5)
				jewel(a+174,306,10,c)
				jewel(a+174,306,6,DARK)
				txt("0%d  /  "%(i+1)+data[2],a+174,349,16,c,.5)
				txt(data[0],a+174,405,32,WHITE,.5,title_font)
				txt(data[1],a+174,461,17,c,.5)
			button(453,560,374,52,"重选一次     ·     剩余 %d"%rerolls)
		"route":
			var cross=room==4
			txt("篝火已点燃，恢复全部生命与原素瓶" if cross else "选择本幕将要面对的挑战",640,224,20,DIM,.5)
			button(340,305,600,62,"直达小隆德   ·   前往沉没的旧城" if cross else "隐蔽小径   ·   恢复 30 生命")
			button(340,396,600,62,"异界狩猎   ·   击败熔岩脊兽，获得熔角" if cross else "血色猎场   ·   多一名敌人，额外 2 余烬和 1 次重选",true)
			txt("正面击破双角可令巨兽倒地。凯旋后再次补给。" if cross else "两条路均通向 "+zone(),640,529,18,GOLD,.5)
		"camp":
			txt("持有 %d 余烬    ·    以下强化永久生效"%profile.bank,640,220,21,GOLD,.5)
			for i in 3:
				var lv=profile.ranks[i]
				button(375,274+i*71,530,55,UPGRADES[i]+"      %d/5      "%lv+("已满" if lv==5 else "消耗 %d"%[3+lv*2]))
			button(375,515,530,55,"返回")
		"help":
			var rows=[
				["移动","A / D 或方向键移动，空格或 W 跳跃。"],
				["巨剑","按住 J 三段连斩。命中后可接翻滚、招架和技能。"],
				["防守","K 翻滚，L 在命中前招架。红色危招只能闪避。"],
				["技能","Q 狼跳下劈，R 旋转斩。普攻命中会恢复蓝条。"],
				["追击","积满敌方金色失衡条后，可造成 1.4 倍伤害。"],
				["补给","E 使用原素瓶。击败希夫后可以在篝火补满。"],
				["轮回","清场获得余烬。倒下后失去本局遗物，余烬可用于永久强化。"],
				["界面","Esc 暂停，M 静音，F11 全屏。鼠标或数字键可直接选择。"]]
			for i in rows.size():
				txt(rows[i][0],284,228+45*i,19,GOLD)
				txt(rows[i][1],374,228+45*i,18)
			button(475,605,330,54,"返回")
		"pause":
			for i in 3: button(190,254+73*i,352,53,["继续战斗","战斗手册","放弃本局"][i])
			txt("本局遗物   /   %d"%relics.size(),652,237,20,GOLD)
			for i in relics.size():
				var row=BOONS[relics[i]]
				txt(row[0]+"    "+row[1],652,282+i*38,17)
		"abandon":
			txt("已获得的余烬会保留，本局遗物将消散。",640,265,20,DIM,.5)
			button(450,353,380,56,"返回暂停")
			button(450,433,380,56,"结束并返回标题")
		"won","dead":
			txt(zone()+"    ·    第 %d 幕    ·    %02d 分 %02d 秒"%[room+1,int(played/60),int(played)%60],640,245,21,WHITE,.5)
			txt("斩敌 %d     遗物 %d     收获余烬 %d"%[kills,relics.size(),earned],640,307,23,GOLD,.5)
			button(450,395,380,58,"再启轮回")
			button(450,478,380,58,"返回标题")
	if mode not in ["dead","won"]: txt("方向键选择   /   回车确认",640,679,15,DIM,.5)

func _draw():
	buttons.clear()
	if mode=="play": scene()
	elif mode=="title": title()
	else: overlay()
	if veil>0: box(0,0,1280,720,Color(0,0,0,veil*1.9))
	if not saved_ok: txt("存档写入失败",640,27,17,RED_FX,.5)

