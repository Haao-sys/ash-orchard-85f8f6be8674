extends SceneTree
## Input-level audit. The driver touches only public game controls and the elapsed time.
const Scene=preload("res://table.tscn")
const Map=preload("res://helix.gd")
const Keys:={"A":KEY_A,"Q":KEY_Q,"W":KEY_W,"E":KEY_E,"S":KEY_S,"D":KEY_D,"C":KEY_C,"F":KEY_F,".":KEY_SPACE,"V":KEY_V,"1":KEY_1,"2":KEY_2,"3":KEY_3}
var screen:=false
var board
var checks:=0
var failed:=0
func _init()->void:
    screen="screens" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
    call_deferred("drive")
func check(state:bool,why:String)->void:
    checks+=1
    if not state:
        failed+=1
        if failed<8:printerr("FAIL ",why)
func key(code:int,echo:=false,pressed:=true)->void:
    var e:=InputEventKey.new();e.pressed=pressed;e.keycode=code;e.echo=echo
    board._unhandled_input(e)
func click(p:Vector2,right:=false)->void:
    var e:=InputEventMouseButton.new();e.position=p;e.pressed=true
    e.button_index=MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
    board._unhandled_input(e)
func hover(p:Vector2)->void:
    var e:=InputEventMouseMotion.new();e.position=p
    board._unhandled_input(e)
func photo(tag:String)->void:
    if not screen:return
    board.queue_redraw()
    await process_frame
    await RenderingServer.frame_post_draw
    var dir:=ProjectSettings.globalize_path("res://shots")
    DirAccess.make_dir_recursive_absolute(dir)
    var px=root.get_texture().get_image()
    check(px!=null and px.save_png(dir+"/"+tag+".png")==OK,tag)
func drive()->void:
    board=Scene.instantiate();board.debug_pause=true
    root.add_child(board)
    await process_frame
    var a=board.world
    var initial:String=a.digest()
    board.age=.51
    await photo("01-cellar")
    for p in Map.tiles():
        check(board.hit_tile(board.pt(p))==p,"hex lookup")
    check(board.hit_tile(Vector2(1142,344))==Map.NONE,"outside")
    key(KEY_H);key(KEY_E);check(board.panel=="guide" and initial==a.digest(),"help blocks game")
    await photo("02-guide")
    click(Vector2(600,488));key(KEY_P);key(KEY_W)
    check(board.panel=="pause" and a.digest()==initial,"pause")
    key(KEY_H);key(KEY_H);check(board.panel=="pause","help returns to pause")
    click(Vector2(766,535));key(KEY_E,true);key(KEY_E,false,false)
    check(a.digest()==initial and board.panel=="field","ignore repeat and release")
    click(board.action_button(0).get_center())
    hover(board.pt(a.actor+Map.DIR[2]))
    check(board.aim=="F","button F")
    var prediction:Dictionary=board.forecast()
    check(prediction.ok and prediction.sap==2 and a.digest()==initial,"inspection is read only")
    await photo("03-direction")
    click(Vector2.ZERO,true);check(board.aim=="" and a.digest()==initial,"right cancel")
    key(KEY_F);click(board.pt(a.actor+Map.DIR[2]))
    check(a.history==["FE"] and a.sap==2 and a.steps==1,"mouse ray")
    check(a.digest()==prediction.digest,"preview agrees with click")
    key(KEY_R);check(board.panel=="confirm","retry confirm");key(KEY_ESCAPE)
    check(a.steps==1 and board.panel=="field","abort retry")
    key(KEY_R);key(KEY_ENTER)
    check(initial==a.digest(),"retry deterministic")
    key(KEY_C);click(board.pt(Map.HOME+Vector2i(2,0)))
    check(a.steps==1 and a.actor==Map.HOME+Vector2i(2,0),"blink click")
    click(board.nav_box(2).get_center())
    for k in [7,5,4,8,6,1,9]:key(KEY_0+k)
    check(board.request_seed=="754861","limit to six")
    key(KEY_BACKSPACE);key(KEY_ENTER)
    check(a.run_id==75486 and a.steps==0,"seed apply")
    key(KEY_N);click(Vector2(503,589));click(Vector2(449,493))
    click(Vector2(764,593));check(a.run_id==0,"zero seed by mouse")
    key(KEY_N);key(KEY_7);key(KEY_0);key(KEY_2);key(KEY_9)
    await photo("04-run-code")
    key(KEY_ENTER);check(a.digest()==initial,"original seed restored")
    click(board.keycap(2));check(a.history==["E"],"direction pad")
    click(board.pt(a.actor));check(a.history==["E","."],"guard via character")
    key(KEY_R);key(KEY_R)
    for j in 40:
        if a.mode!="play":break
        key(KEY_SPACE)
    check(a.mode=="lost" and a.steps==20 and a.life==0,"death on default")
    var by_guard:String=a.digest()
    key(KEY_F);key(KEY_E);check(a.digest()==by_guard,"dead input lock")
    await photo("05-ashes")
    click(board.end_box(0).get_center())
    check(a.digest()==initial,"click retry")
    var tape:=FileAccess.get_file_as_string("res://win7029-0.txt").strip_edges().split(",")
    var index:=0
    for op in tape:
        if a.mode=="draft" and a.depth%2==0:click(board.card(int(op)-1).get_center())
        else:
            for k in op:key(Keys[k])
        index+=1
        board.advance_clock(.36)
        check(a.history.size()==index and a.history[-1]==op,"input "+str(index))
        if a.mode=="draft" and a.depth==0:await photo("06-graft")
        if a.depth==3 and a.steps==68:
            hover(board.pt(a.actor))
            await photo("07-violet")
        if a.depth==4 and a.steps==82 and a.mode=="play":
            hover(board.pt(Map.STAR))
            await photo("08-crown")
    check(a.mode=="won" and a.score==1262 and a.steps==111 and a.life==21,"full run via controls")
    check(a.earned==[4,2,6,0] and a.stats.picks==11,"grafts and seeds")
    await photo("09-bloom")
    var final_state:String=a.digest()
    key(KEY_T)
    check(board.watch and a.steps==0,"start replay")
    key(KEY_SPACE);key(KEY_W);board.advance_clock(1.)
    check(board.hold and a.steps==0,"pause locks replay")
    key(KEY_RIGHT);key(KEY_RIGHT);key(KEY_RIGHT);check(board.pace==3,"speed cap")
    key(KEY_SPACE)
    var ticks:=0
    while board.watch and ticks<3500:
        ticks+=1
        board.advance_clock(.04)
        if ticks==70:await photo("10-playback")
    check(not board.watch and a.digest()==final_state,"end replay identical")
    click(board.end_box(2).get_center());key(KEY_X)
    check(a.digest()==initial and not board.watch,"abort replay")
    for k in range(20):key(KEY_SPACE)
    key(KEY_2);check(a.run_id==14948 and a.mode=="play" and a.steps==0,"second seed")
    print("SCENE ",checks," checks, ",failed," failed. Input edges, mouse ray, pause, six digits, loss, win, replay. Score 1262 in 111 turns.")
    quit(1 if failed else 0)
