extends "res://atlas.gd"
## Starting kit. Read the data and the sprite palette. No expedition logic is supplied.
var seed_number:=Map.DEFAULT
var level:=0
var field:Dictionary
func rebuild()->void:
    field=Map.build(seed_number,level)
    queue_redraw()
func _ready()->void:rebuild()
func _unhandled_input(e:InputEvent)->void:
    if not e is InputEventKey or not e.pressed or e.echo:return
    if e.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5]:level=e.keycode-KEY_1
    elif e.keycode==KEY_N:seed_number=(seed_number+7919)%1000000
    elif e.keycode==KEY_R:seed_number=Map.DEFAULT;level=0
    else:return
    rebuild()
func _draw()->void:
    vbox(Vector2.ZERO,1536,960,INK)
    ink(Vector2(56,70),"Ash Orchard    /    Survey",34,HONEY)
    ink(Vector2(621,65),"Seed %06d   /   Floor %d"%[seed_number,level+1],23,CHALK)
    for p in grid:
        var a:=pt(p)
        var col:=Color(Map.COLOURS[level])
        if p in field.blocks:
            hextile(a,52,INK,EDGE)
            if field.blocks[p]=="basalt":stone(a,19)
            continue
        hextile(a,52,col,col.lightened(.25))
        if p==Map.HOME:pilgrim(a)
        if p==Map.EXIT:stair(a,false)
        if p in field.items:small_pick(a,field.items[p])
        if p in field.vents:vent(a,4-field.vents[p])
        if p in field.buds:seedling(a,1.)
        for unit in field.spawns:
            if unit[1]==p:foe(a,unit[0],false,false)
        mid(a+Vector2(0,36),"%d,%d"%[p.x,p.y],12,MUTE,73)
    vbox(Vector2(1056,0),480,960,DARK)
    ink(Vector2(1091,76),"Layout inspector",30,CHALK)
    ink(Vector2(1091,130),Map.EPITHETS[level],24,HONEY)
    ink(Vector2(1091,178),"1 to 5    Switch floor",20,PARCH)
    ink(Vector2(1091,217),"N    Next seed      R    Reset",20,PARCH)
    ink(Vector2(1091,309),"SEED POOL",16,JADE)
    for k in 8:relic(Vector2(1142+(k%4)*97,367+floori(k/4.)*88),field.draft[k])
    ink(Vector2(1091,544),"GENERATED",16,JADE)
    var rows:=["61 axial cells","%d impassable"%field.blocks.size(),"%d seeds"%field.buds.size(),"%d pickups"%field.items.size(),"%d cinder vents"%field.vents.size(),"%d enemy entries"%field.spawns.size()]
    for j in rows.size():ink(Vector2(1091,587+j*36),rows[j],22,CHALK)
    ink(Vector2(1091,863),"Build a complete expedition.",21,HONEY)
    ink(Vector2(1091,898),"See brief.md for rules and tests.",19,MUTE)
