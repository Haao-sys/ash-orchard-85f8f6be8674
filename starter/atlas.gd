extends Node2D
## Shared illustrated pieces, drawn without textures, fonts from the engine.
const Map=preload("res://helix.gd")
const CHALK:=Color("fff4d7")
const PARCH:=Color("ddd6bb")
const OLIVE:=Color("778969")
const FIR:=Color("213c38")
const BLUE:=Color("7edfd3")
const JADE:=Color("75dda5")
const HONEY:=Color("ffcc57")
const SUN:=Color("fff19c")
const COPPER:=Color("aa743d")
const CORAL:=Color("ff7d67")
const ROSE:=Color("c23643")
const LILAC:=Color("dfb8ff")
const DUSK:=Color("24232b")
const DARK:=Color("171822")
const INK:=Color("100f19")
const MUTE:=Color("b2b9bc")
const EDGE:=Color("655a54")
const CENTER:=Vector2(529.,487.)
const SPEED:=.19
var age:=0.0
var grid:=Map.tiles()
func pt(p:Vector2i)->Vector2:
    return CENTER+Vector2((p.x+p.y*.5)*108.,p.y*80.)
func side(p:Vector2i)->Vector2:
    return Vector2(p.x+p.y*.5,p.y*.8).normalized()
func ink(p:Vector2,s:String,size:int,col:Color,w:float=-1,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
    draw_string(ThemeDB.fallback_font,p,s,align,w,size,col)
func mid(p:Vector2,s:String,size:int,col:Color,w:=500.)->void:
    ink(p-Vector2(w*.5,0),s,size,col,w,HORIZONTAL_ALIGNMENT_CENTER)
func vbox(p:Vector2,w:float,h:float,col:Color)->void:
    draw_rect(Rect2(p,Vector2(w,h)),col)
func dot(p:Vector2,r:float,col:Color)->void:
    draw_circle(p,r,col,true,-1,true)
func oval(p:Vector2,r:Vector2,col:Color,rotation:=0.,n:=24)->void:
    var pts:=PackedVector2Array()
    for i in n:pts.append(p+(r*Vector2.from_angle(TAU*i/n)).rotated(rotation))
    draw_colored_polygon(pts,col)
func ln(a:Vector2,b:Vector2,c:Color,w:=1.)->void:
    draw_line(a,b,c,w,true)
func ring(p:Vector2,r:float,c:Color,w:=1.6)->void:
    draw_arc(p,r,0,TAU,48,c,w,true)
func outline(p:Vector2,coords:Array,col:Color,size:=1.,rotation:=0.)->void:
    var a:=PackedVector2Array()
    for j in range(0,coords.size(),2):a.append(p+Vector2(coords[j],coords[j+1]).rotated(rotation)*size)
    draw_colored_polygon(a,col)
func points(p:Vector2,coords:Array,col:Color,w:=2.,size:=1.)->void:
    var a:=PackedVector2Array()
    for j in range(0,coords.size(),2):a.append(p+Vector2(coords[j],coords[j+1])*size)
    draw_polyline(a,col,w,true)
func blend4(a:Vector2,b:Vector2,c:Vector2,d:Vector2,cy:Color,by:Color)->void:
    draw_polygon(PackedVector2Array([a,b,c,d]),PackedColorArray([cy,cy,by,by]))
func jewel(p:Vector2,r:float,c:Color)->void:
    outline(p,[0,-1,1,0,0,1,-1,0],c,r)
func crosslight(p:Vector2,r:float,c:Color)->void:
    outline(p,[0,-1,.17,-.17,.76,0,.17,.17,0,1,-.17,.17,-.76,0,-.17,-.17],c,r)
func halo(p:Vector2,r:float,c:Color,a:=.25)->void:
    for i in range(7,0,-1):dot(p,r*i/7.,Color(c,a*(8.-i)/22.))
func slab(p:Vector2,w:float,h:float,back:Color,line:Color,k:=7.)->void:
    var shape:=PackedVector2Array()
    for pt in [Vector2(k,0),Vector2(w-k,0),Vector2(w,k),Vector2(w,h-k),Vector2(w-k,h),Vector2(k,h),Vector2(0,h-k),Vector2(0,k)]:
        shape.append(p+pt)
    draw_colored_polygon(shape,back)
    shape.append(shape[0])
    draw_polyline(shape,line,1.35,true)
func hextile(pos:Vector2,rad:float,fill:Color,line:Color,width:=1.)->void:
    var verts:=PackedVector2Array()
    for i in range(6):
        verts.append(pos+Vector2(1.145,1.)*Vector2.from_angle(PI/3*i-PI/2)*rad)
    if fill.a>0:draw_colored_polygon(verts,fill)
    if line.a>0:
        verts.append(verts[0])
        draw_polyline(verts,line,width,true)
func chip(pos:Vector2,s:String,col:Color,sz:=17.,lit:=true)->void:
    var w:=maxf(32.,(s.length()+1.)*sz*.645)
    slab(pos-Vector2(w/2,sz*.88),w,sz*1.67,Color(col,.19) if lit else DUSK,col,5)
    mid(pos+Vector2(0,.3*sz),s,roundi(sz),col,w+5)
func leaf(p:Vector2,size:float,angle:float,top:Color,bottom:Color)->void:
    outline(p,[0,0,-.42,-.41,-.33,-.69,0,-1.14,.38,-.64,.31,-.31],bottom,size,angle)
    outline(p,[0,0,-.42,-.41,-.33,-.69,0,-1.14,.04,-.46],top,size,angle)
func twig(o:Vector2,n:int,step:float,incr:float,c:Color,index:float)->void:
    var b:=o
    for j in n:
        var dir:=incr+sin(j*1.55+index)*.43
        var a:=b
        b+=Vector2(0,-step).rotated(dir)
        ln(a,b,c,step*(.32-j*.215/n))
        if j%2==1:
            var d:=dir+signf(cos(j+index))*1.08
            ln(b,b+Vector2(0,-step).rotated(d),c,step*.15)
            leaf(b+Vector2(0,-step).rotated(d),step*.95,d,c.lightened(.056),c)
        if j%3==1:leaf(b,step,dir-.89,c,c.darkened(.17))
    leaf(b,step*1.25,incr+.41,c,c)
func bottle(p:Vector2,k:float,m:Color)->void:
    outline(p,[-6,-16,6,-16,6,-5,12,3,12,12,7,17,-7,17,-12,12,-12,3,-6,-5],CHALK,k)
    outline(p,[-4,-14,4,-14,4,-3,10,3,-10,3,-4,-3],Color("52717a"),k)
    outline(p,[-10,3,10,3,10,12,6,15,-6,15,-10,12],m,k)
    outline(p,[-7,-19,7,-19,7,-14,-7,-14],COPPER,k)
    ln(p+Vector2(-6,4)*k,p+Vector2(-6,10)*k,CHALK,2*k)
    dot(p+Vector2(3,6)*k,1.5*k,CHALK)
func heart(p:Vector2,k:float,col:Color)->void:
    outline(p,[0,-6,5,-11,10,-11,14,-6,14,0,0,14,-14,0,-14,-6,-10,-11,-5,-11],col,k)
    outline(p,[-11,-4,-7,-8,-4,-8,-10,-2],Color(CHALK,.67),k)
func sunburst(p:Vector2,k:float,col:Color)->void:
    for i in 8:
        var a:=TAU*i/8
        jewel(p+Vector2.from_angle(a)*k*13.4,(4.1 if i%2==0 else 2.7)*k,col)
    jewel(p,10.1*k,col)
    jewel(p,4.3*k,CHALK)
func seedling(p:Vector2,k:float)->void:
    halo(p,35*k,HONEY,.36)
    leaf(p+Vector2(0,10)*k,k*15,-1.55,JADE,FIR)
    leaf(p+Vector2(0,10)*k,k*17,1.48,JADE,FIR)
    outline(p,[0,14,-9,9,-14,1,-10,-11,0,-23,10,-11,14,1,9,9],COPPER,k)
    outline(p,[0,11,-9,5,-11,-1,-8,-10,0,-20,9,-8,11,1,6,7],HONEY,k)
    outline(p,[0,11,-5,3,-2,-14,1,-20,9,-8,2,1],SUN,k)
    crosslight(p+Vector2(-6,-3)*k,k*6,CHALK)
func small_pick(p:Vector2,kind:String,k:=1.)->void:
    if kind=="sun":sunburst(p,k,BLUE)
    if kind=="bud":seedling(p,k)
    if kind=="flask":bottle(p,k,CORAL)
    if kind=="dew":
        leaf(p+Vector2(0,8)*k,k*12,1.21,JADE,FIR)
        leaf(p+Vector2(0,8)*k,k*12,-1.21,JADE,FIR)
        heart(p,k*.85,CORAL)
func cluster(p:Vector2,n:int,tint:Color)->void:
    for i in 3:
        var d:=(i-1)*.97+sin(n*7.039+i)*.24
        leaf(p,(7.+posmod((i*4+n)*11,7)),d,tint.lightened(.19),tint)
func stair(p:Vector2,unlocked:bool)->void:
    var light:=HONEY if unlocked else Color("bc9f73")
    if unlocked:halo(p,66,HONEY,.5)
    for i in 4:
        var y:=p.y+22-i*9
        var z:=34-i*3.
        vbox(Vector2(p.x-z,y),z*2,9,INK)
        vbox(Vector2(p.x-z,y),z*2,5,light.darkened(.1*i))
    for s in [-1,1]:
        vbox(p+Vector2(-5+s*29,-24),10,38,Color("4a4741"))
        vbox(p+Vector2(-5+s*29,-24),3,38,light)
        jewel(p+Vector2(s*29,-24),8,light)
    points(p,[-29,-24,0,-43,29,-24],light,5)
    points(p,[-19,-22,0,-34,19,-22],INK,4)
    if unlocked:
        crosslight(p+Vector2(0,-20+sin(age*3)*5),13,SUN)
        points(p,[-12,-9,0,-18,12,-9],CHALK,3.)
    else:
        draw_arc(p+Vector2(0,-18),7,PI,TAU,16,light,3.,true)
        slab(p+Vector2(-11,-18),22,16,INK,light,3.)
        jewel(p+Vector2(0,-10),3,light)
func stone(p:Vector2,n:int)->void:
    var k:=.76+posmod(n,10)*.027
    oval(p+Vector2(2,14),Vector2(39.,16.)*k,Color(INK,.55))
    outline(p,[-39,12,-30,-27,-14,-45,16,-44,35,-20,38,10,13,24,-9,27],Color("242834"),k)
    outline(p,[-39,12,-30,-27,-7,-9,-10,24],Color("414959"),k)
    outline(p,[-30,-27,-14,-45,16,-44,28,-27,-7,-9],Color("697482"),k)
    outline(p,[-21,-28,0,-43,16,-44,10,-31,-7,-13],Color("909291"),k)
    outline(p,[11,12,19,-8,36,-15,38,10,26,19],Color("363748"),k)
    cluster(p+Vector2(22,17)*k,n,Color("6f764d"))
    if n%2==0:
        leaf(p+Vector2(-10,-27)*k,k*21,-1.24,Color("94ad67"),OLIVE)
        leaf(p+Vector2(-10,-27)*k,k*17,.34,OLIVE,FIR)
func vent(p:Vector2,left:int)->void:
    var bright:=left==1
    var tint:=CORAL if bright else Color("dd985e")
    oval(p+Vector2(0,7),Vector2(25,12),INK)
    oval(p+Vector2(0,5),Vector2(22,10),tint.darkened(.3))
    oval(p+Vector2(0,5),Vector2(18,8),DARK)
    if bright:
        halo(p,39.,CORAL,.34)
        for i in range(-1,2):
            var a:=p+Vector2(i*8,6)
            var k:=1.27-absf(i)*.33+.18*sin(age*7+i*2)
            outline(a,[0,4,-6,-2,-5,-11,0,-17,-2,-26,6,-15,7,-6],CORAL,k)
            jewel(a+Vector2(1,-7)*k,6*k,SUN)
    for i in left:jewel(p+Vector2((i-left*.5+.5)*9,21),3.4,tint)
func pilgrim(p:Vector2,k:=1.,swift:=0.)->void:
    oval(p+Vector2(1,16)*k,Vector2(28,10)*k,Color(INK,.57))
    var foot:=7.*sin(swift*5.)
    for s in [-1,1]:
        oval(p+Vector2(10*s,13+s*foot)*k,Vector2(7,10)*k,INK,.3*s)
        oval(p+Vector2(11*s,16+s*foot)*k,Vector2(7,5)*k,COPPER,.1*s)
    p-=Vector2(0,.8*sin(age*3.5)+swift*5)*k
    var a:=p+Vector2(-13,-6)*k
    var breeze:=sin(age*4.33)*4.-swift*8.
    outline(a,[-2,2,-17,-2,-33,breeze+5,-30,breeze-4,-40,breeze-8,-16,-13,0,-8],Color("e34736"),k)
    points(a,[-3,-6,-16,-9,-27,breeze-5],HONEY,1.6*k,k)
    outline(p,[-21,14,-12,-18,9,-23,21,11,6,19,-5,17],Color("8e2032"),k)
    outline(p,[-15,9,-10,-15,8,-17,15,7,0,14],Color("da3840"),k)
    outline(p,[-5,-8,4,-9,7,12,-4,13],Color("133743"),k)
    var satchel:=p+Vector2(-16,1)*k
    oval(satchel,Vector2(9,11)*k,COPPER)
    oval(satchel-Vector2(0,3)*k,Vector2(9,7)*k,HONEY)
    jewel(satchel,k*3.4,INK)
    var staff:=p+Vector2(22,1)*k
    ln(staff+Vector2(-1,19)*k,staff+Vector2(4,-30)*k,COPPER,k*5.7)
    ln(staff+Vector2(0,19)*k,staff+Vector2(4,-30)*k,HONEY,k*1.8)
    dot(staff+Vector2(1,-1)*k,4.6*k,CHALK)
    jewel(staff+Vector2(4,-30)*k,9*k,COPPER)
    jewel(staff+Vector2(4,-31)*k,6*k,BLUE)
    outline(p,[-17,-4,-26,-17,-21,-34,-11,-45,-18,-52,1,-49,15,-38,22,-21,16,-8,-2,-3],Color("a72a37"),k)
    outline(p,[-24,-19,-18,-36,-10,-45,-17,-52,2,-46,14,-38,20,-26,6,-28,-12,-22,-17,-12],Color("fa5545"),k)
    outline(p,[-18,-35,-10,-45,-17,-52,0,-46,9,-42,-7,-41],Color("ff8554"),k)
    oval(p+Vector2(1,-19)*k,Vector2(17,13)*k,INK,.12,18)
    points(p,[-15,-20,-10,-28,3,-32,15,-28,19,-19],HONEY,k*2.5,k)
    for s in [-1,1]:
        oval(p+Vector2(4+6*s,-18)*k,Vector2(2.25,4.15)*k,SUN)
    points(p,[-14,-9,-4,-4,5,-5,14,-9],HONEY,3*k,k)
    jewel(p+Vector2(0,-3)*k,4.05*k,SUN)
    leaf(p+Vector2(-5,-45)*k,13*k,.58,JADE,FIR)
func foe(p:Vector2,kind:String,armed:bool,sleepy:bool,k:=1.)->void:
    var strong:=kind=="Crown"
    var tint:=Color("ee7058")
    if kind=="Teller":tint=LILAC
    if kind=="Thorn":tint=Color("f3a566")
    if strong:tint=HONEY;k*=1.08
    if sleepy:tint=tint.darkened(.19)
    var dark:=tint.darkened(.59)
    oval(p+Vector2(1,16)*k,Vector2(28,10)*k,Color(INK,.51))
    if armed:halo(p,44*k,CORAL,.38)
    var wave:=sin(age*3.4+p.x*.055)
    var q:=p-Vector2(0,wave*(3 if kind=="Teller" else 1.36))*k
    if kind=="Teller":
        q.y-=k*6
        for i in 5:
            var tail:=q+Vector2((i-2)*7,9)*k
            points(tail,[0,-7,0,1,wave*4,8,wave*7-4,13-i%2*5],tint,2.7*k,k)
        for i in range(-2,3):leaf(q+Vector2(i*4,1)*k,k*28,.65*i,tint,dark)
        oval(q,Vector2(17,15)*k,INK)
        oval(q-Vector2(1,3)*k,Vector2(13,9)*k,tint)
        oval(q-Vector2(1,3)*k,Vector2(5,8)*k,INK)
        dot(q-Vector2(3,6)*k,k*3,CHALK)
        jewel(q+Vector2(0,-32)*k,6.5*k,tint)
        return
    for s in [-1,1]:
        for i in 2:
            var body:=q+Vector2(s*13,9-i*10)*k
            points(body,[0,-2,s*(11+6*i),2,s*(14+6*i),9+wave*s],INK,k*5,k)
            points(body,[0,-3,s*(11+6*i),1,s*(13+6*i),8+wave*s],dark,k*2.4,k)
        if kind=="Thorn":
            outline(q,[s*4,-8,s*30,-29,s*23,-8,s*32,2,s*11,8],dark,k)
            outline(q,[s*11,-12,s*30,-29,s*22,-8,s*14,-2],tint,k)
    oval(q+Vector2(0,-1)*k,Vector2(23,18)*k,dark)
    oval(q+Vector2(-3,-5)*k,Vector2(18,16)*k,tint)
    if strong:
        for i in range(-2,3):leaf(q,34*k,i*.657,Color("c63f39"),Color("752935"))
        outline(q,[-20,-17,-26,-41,-10,-29,0,-48,10,-29,26,-41,20,-17,0,-10],COPPER,k)
        outline(q,[-17,-19,-24,-39,-9,-25,0,-44,9,-25,24,-39,17,-19,0,-14],HONEY,k)
        jewel(q+Vector2(0,-26)*k,6*k,CORAL)
        oval(q,Vector2(19,17)*k,INK)
    else:
        leaf(q+Vector2(1,-12)*k,(21 if kind=="Thorn" else 15)*k,.23,tint.lightened(.31),dark)
        points(q,[-20,5,-10,-11,0,-15,12,-12,19,-2],dark,2*k,k)
        oval(q+Vector2(-1,1)*k,Vector2(16,12)*k,INK)
    for s in [-1,1]:
        var eye:=q+Vector2(s*6-2,1)*k
        if sleepy:ln(eye-Vector2(3,0)*k,eye+Vector2(3,0)*k,PARCH,k*2)
        else:oval(eye,Vector2(2.5,5)*k,CHALK if armed else CORAL,s*.43)
        if strong:
            outline(q,[s*15,6,s*9,12,s*17,18],CHALK,k)
func relic(p:Vector2,i:int,k:=1.)->void:
    var t:Color=[CORAL,BLUE,JADE,LILAC,HONEY,BLUE,CORAL,JADE][i]
    halo(p,k*52,t,.17)
    hextile(p,k*35,DARK,t,k*2.)
    hextile(p,k*30,Color(t,.14),Color(t,.2))
    if i==0:
        points(p,[-13,14,9,-11,16,-15,13,-6,-11,17,-13,14],t,k*3,k)
        ln(p+Vector2(-14,-1)*k,p+Vector2(1,13)*k,CHALK,3*k)
    elif i==1:bottle(p,k*1.14,BLUE)
    elif i==2:
        outline(p,[-15,-12,0,-16,15,-12,13,6,0,18,-13,6],t,k)
        outline(p,[0,-13,12,-10,9,6,0,14],FIR,k)
    elif i==3:
        for j in 6:
            var a:=p+Vector2.from_angle(j*PI/3)*k*16.
            ln(p,a,t,k*3.)
            jewel(a,k*5,t)
    elif i==4:sunburst(p,k,t)
    elif i==5:
        for j in [-1,0,1]:points(p+Vector2(j*10,0)*k,[-5,-10,3,0,-5,10],t,k*4,k)
    elif i==6:heart(p,k*1.22,t)
    else:
        for j in 5:leaf(p,17*k,j*TAU/5,t,FIR)
        dot(p,k*6,SUN)
