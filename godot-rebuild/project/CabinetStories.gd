extends RefCounted
## Four captions per group. Rebuild the label from existing, donated IDs.
## Browsing or carrying an item never contributes to the display count.
const FERRY := [
	["末班渡船","候船室的灯灭了，末班船却还停在岸边。它在等谁？",
	"绿窗朝着岸，灯亮着就还有船。岸上能看见它，海上却看不见。",
	"从学校跑到渡口，刚好一刻钟。老陈说，小孩子跑得比他快。",
	"夜课九点才散。船家把九点改成九点一刻，连铃都裹了布，好让小乘客睡一路。"],
	["盐场分账","领盐的人都按了手印，只有最后一行画着翅膀。",
	"那根短竹筹不拿来算工钱。碰上大潮，管账的单把它收在袖里。",
	"鱼尾印能合上。大潮日，盐场从公账里留出一筐盐，换成一篓小鱼。",
	"账上画的翅膀属于盐田边的鸟。工人喂完受伤的小鸟，才肯把最后一根竹筹交回去。"],
	["榕下茶摊","一张矮凳，一把双嘴茶壶，倒茶的人每天还要多摆一只碟。",
	"壶嘴一高一低。拿它试了试，另一头漏下的水正好能接小半碟。",
	"那只垫子上有四个小圆点，跟矮凳上的印子一样大。阿珍一看就笑了。",
	"茶摊有位不付钱的老客。它只喝凉白开，还非得看见碟子底的鱼，才肯低头。"],
	["风雨值夜","罗盘上刻着一座小屋。值夜的人明明熟得闭眼也能走回家。",
	"三朵浪花是让船往回走的记号。值夜人每天还要记下，西窗亮没亮。",
	"老陈指给我看，西窗正对着最难拐的那段堤。起雾时，灯塔反倒看不见。",
	"守西窗的人也记日子。他的本子上每天都写着，值夜人到家了没有。"],
	["堤边小戏","一只鲤鱼，一轮纸月亮。末尾那场戏的名字被雨水冲掉了。",
	"旧戏台的幕布只够挡住一双手。村里人说，那是专给孩子们搭的。",
	"停电那晚，孩子们托着纸月亮往回走。台下有人敲着蚌壳，一路给他们打拍子。",
	"最后一出叫送月亮回家。演到末尾，大人举起灯笼，照着演鲤鱼的孩子一路走到门口。"],
	["山海来信","山那头没有海。谁给那里的孩子寄去了一小瓶蓝色？",
	"蓝墨水已经快用完了。瓶底还有一粒沙，倒出来的时候，信里也落下一粒。",
	"我把信封托到光下看，纸里有一朵花的影子。原来山里也有开桂花的院子。",
	"海边寄去一瓶蓝，山里寄来一封香。两个孩子都认定，自己已经去过对方的家。"],
	["认家门","木刻上的小屋没有门牌，寄信的人只画了一只猫。",
	"瓦猫有只耳朵缺了半截。阿婆说，那可是条街上最好认的门牌。",
	"饭盒里有一道小刻痕。隔壁孩子来吃饭时，外婆就照着那道线给他盛。",
	"阿婆把画翻过来。背面是孩子歪歪扭扭的一句话，今天我也想回你们家吃饭。"]
]
const STONES := [
	["晶尖与棱","小林把晶石立起来，想知道谁先接住清晨的第一束光。",
	"尖顶、斜面、方角。把三条线画下来，隔天再看，就不容易认错了。",
	"高个子不一定先亮。挤在底下的小晶尖，也能把一束光送到旁边去。",
	"开门时，靠窗那一排先亮。转过身才发现，墙上已经有了另一座小小的村庄。"],
	["水纹与层","石头上的弯线，和退潮后留在沙里的弯线一样吗？",
	"沿着线描到背面，再绕回来。有几道线走着走着就分了家。",
	"我把岸上画的线和石头上的线叠在一起。只差一小截，就能接成一条河。",
	"纸上的八块石头排成了一条海岸。阿强一眼认出了老堤，还在拐角画了艘船。"],
	["石上花园","这片小花园不用浇水。远看一排，近看连花瓣都分得清。",
	"给它们起名字的时候，阿婆坚持要把最矮的一朵也算上。",
	"有孩子拿叶子来认亲。把叶脉放在石头边上，连分岔的地方都对得上。",
	"冬天花圃只剩下土了，孩子们还是每天来数花。今天终于数齐了。"],
	["藏在里面","隔着一层石头，能看见的最小一件东西是什么？",
	"有些亮点换个方向才会出现。我的画上就有一颗，擦了三次又添了回来。",
	"一个孩子在画里添了桨。他怕那条石头里的船，一直停在原地。",
	"今天给八幅画装了框。最后一只框里，大家坚持要多画一个趴在玻璃上的我。"],
	["晶洞里","有的潮石敲开后，里面只剩一点空隙。小林舍不得把空隙涂黑。",
	"先画洞口，再画里面的晶尖。最后留一小块白纸，给从外头照进来的光。",
	"阿强拿来一盏小灯。灯往左挪一寸，石头里的小山就到了傍晚。",
	"今天把小灯交给来看展的孩子。从日出到日落，一眨眼就走完了。"],
	["岸边形状","不用海图，能把石头按从堤头到栈桥的顺序摆好吗？",
	"有人把灯塔摆在第一块。有人说要从海上回来，最先见到的当然是浮标。",
	"两个人争了半天，一个每天从岸上往外看，一个每天从海上往回看。",
	"最后留了两条路。一条给要出发的人走，另一条留给想回家的人。"],
	["五种光","这几块石头从清早排到夜里。最后那盏灯会亮在哪里？",
	"晨星快要看不见的时候，村里第一扇窗总是刚好亮起来。",
	"水里的灯影被拉得很长。我描下那条线的时候，外头已经有人在收摊。",
	"闭馆前，我把最后一块石头挪到最靠窗的位置。它的四格小窗，正对着外婆的家。"]
]

const TIDE_POOL := ["窗边潮池",
	"潮池边搁着两张空卡片。小林说，只请两位客人住一晚。",
	"玻璃上画了一条细线。涨潮以前，还有时间把它的模样记下来。",
	"早上，卡片都画好了。小林把水桶倒向海里，桶底晃了晃，剩下一小片天。"]

# The 24px face has space for 19 full-width characters next to the plate.
# Break these short observations at the nearest clause, avoiding a one-glyph tail.
static func plate_text(text:String)->String:
	if text.length()<20 or text.length()>36 or "\n" in text: return text
	var split:=-1
	var cost:=text.length()*2
	for i:int in range(5,mini(text.length()-4,19)):
		if text[i-1] not in "。，、！？" or text.length()-i>18: continue
		var diff:=absi(text.length()-2*i)
		if diff<cost:
			cost=diff
			split=i
	return text if split<0 else text.left(split)+"\n"+text.substr(split)

static func caption(entries:Array, current:Dictionary, cabinet:int) -> String:
	if cabinet==0 and current.get("category")=="legacy_specimen":
		var beach:={}
		for row:Variant in entries:
			if row is Dictionary and row.get("donated")==true and row.get("category")=="legacy_specimen" and row.get("item_id") in [6,14]:
				beach[row.item_id]=true
		var found:=beach.size()
		var hint:="已集齐" if found==2 else "再入柜 1 件续读"
		return "小林手记  ·  %s     %d / 2     %s\n%s" % [TIDE_POOL[0],found,hint,TIDE_POOL[found+1]]
	var mineral:=cabinet==1
	var offset:=194 if mineral else 141
	var n:int=int(current.get("item_id",-1))-offset
	if n<0 or n>=53 or current.get("category")!=("mineral" if mineral else "artifact"):
		return ""
	var group:=n/8
	var first:=offset+group*8
	var total:=mini(8,53-group*8)
	var present:={}
	for row:Variant in entries:
		if not row is Dictionary or row.get("donated")!=true or not row.get("item_id") is int: continue
		var id:int=row.item_id
		if id>=first and id<first+total: present[id]=true
	var count:=present.size()
	var book:Array=(STONES if mineral else FERRY)[group]
	var text:String=book[4 if count==total else 3 if count>=3 else 2 if count>0 else 1]
	var goal:=1 if count==0 else 3 if count<3 else total
	var hint:="已集齐" if count==total else "再入柜 %d 件续读" % (goal-count)
	return "小林手记  ·  %s     %d / %d     %s\n%s" % [book[0],count,total,hint,text]
