#include "Catalog.hpp"
#include "Content.hpp"

#include <array>
#include <vector>

namespace tide {
namespace {

constexpr ItemInfo kItems[] = {
    {ItemId::None, "空", "", 0},
    {ItemId::Clam, "蛤蜊", "埋在泥里的普通蛤。", 6},
    {ItemId::FlowerClam, "花蛤", "壳上有细纹，沙地里最多。", 8},
    {ItemId::RazorClam, "蛏子", "清明前后最肥。", 12},
    {ItemId::Snail, "海螺", "潮沟里一颗一颗。", 5},
    {ItemId::Urchin, "海胆", "礁石缝里，扎手。", 14},
    {ItemId::Starfish, "海星", "小林说别卖，放回去更好。", 3},
    {ItemId::Octopus, "章鱼", "翻石头偶尔能碰到。", 22},
    {ItemId::Grouper, "石斑", "躲在石头底下。", 28},
    {ItemId::Crab, "螃蟹", "深水桩的笼子里最常见。", 16},
    {ItemId::Oyster, "牡蛎", "木桩上挂着养的。", 10},
    {ItemId::Seaweed, "海藻", "天气一变，长势就不一样。", 4},
    {ItemId::Sandworm, "沙虫", "钓鱼的好饵。", 4},
    {ItemId::Fish, "海鱼", "延绳上碰运气。", 15},
    {ItemId::RareSpecimen, "稀有标本", "给小林看，他会眼睛发亮。", 0},
    {ItemId::SeedClam, "蛤苗", "埋下去，等三天。", 4},
    {ItemId::OysterSpat, "牡蛎苗", "挂到木架上。", 5},
    {ItemId::BoiledClam, "盐水蛤蜊", "最简单的鲜。", 36},
    {ItemId::SteamedCrab, "清蒸螃蟹", "秋天的蟹黄最满。", 24},
    {ItemId::GrandmaClam, "外婆的蛤蜊汤", "手账里那一页。", 50},
    {ItemId::GrandmaCrab, "蟹粉豆腐", "要秋天的蟹，和一点耐心。", 48},
    {ItemId::RiceWine, "米酒", "外婆坛子里剩下的。", 60},
    {ItemId::Tea, "粗茶", "铺子里随时能泡。", 0},
    {ItemId::Driftwood, "浮木", "阿强也许用得上。", 2},
    {ItemId::Bottle, "塑料瓶", "捡起来，海会干净一点。", 0},
    {ItemId::ForeignShell, "外地贝壳", "不知道从哪漂来的。", 4},
    {ItemId::Buoy, "浮标", "漆已经掉了。", 3},
    {ItemId::Plank, "带字木板", "字被水泡花了。", 2},
    {ItemId::SeedVial, "瓶中种子", "种在堤坝边试试。", 0},
    {ItemId::DiaryPage, "航海日记残页", "还能辨认几行字。", 0},
    {ItemId::Bait, "鱼饵", "老陈和阿海都用这个。", 5},
    {ItemId::BirdGift, "海鸟衔来的东西", "一小片亮鳞，或一根好线。", 0},
    {ItemId::InjuredBird, "受伤的海鸟", "翅膀湿透。先安置，别装进竹筐。", 0},
    {ItemId::SeedGreens, "青菜籽", "春天撒下去，浇水就会长。", 4},
    {ItemId::SeedMelon, "甜瓜籽", "夏天的畦。", 6},
    {ItemId::SeedTaro, "芋头种", "秋天埋。", 6},
    {ItemId::SeedRadish, "萝卜籽", "冬天也能出芽。", 4},
    {ItemId::CropGreens, "青菜", "畦里刚拔的。", 8},
    {ItemId::CropMelon, "甜瓜", "夏天的甜。", 16},
    {ItemId::CropTaro, "芋头", "煮一煮就软。", 14},
    {ItemId::CropRadish, "萝卜", "脆的。", 10},
    {ItemId::Keepsake, "红线", "灯会摊子上能求一根。十二颗心再送。", 0},
    {ItemId::CopperOre, "铜矿", "潮窟浅层敲出来的。", 8},
    {ItemId::IronOre, "铁矿", "潮窟中层更硬。", 12},
    {ItemId::GoldOre, "金砂", "深层岩壁里会亮一下。", 20},
    {ItemId::CrystalOre, "砗磲晶", "深穴才有。", 40},
    {ItemId::Geode, "潮石", "敲开才知道里面是什么。", 15},
    {ItemId::CopperBar, "铜锭", "铁匠炉里炼的。", 40},
    {ItemId::IronBar, "铁锭", "比铜硬。", 60},
    {ItemId::GoldBar, "金锭", "工具升到这一档就不轻。", 120},
    {ItemId::CrystalBar, "砗磲锭", "镇上最硬的金属。", 260},
    {ItemId::Egg, "鸡蛋", "鸡舍里捡的。", 8},
    {ItemId::Milk, "鲜奶", "牲口棚里挤的。", 14},
    {ItemId::Wool, "羊毛", "还能织。", 12},
    {ItemId::Roe, "鱼子", "鱼塘隔夜会结一层。", 18},
    {ItemId::Wood, "木材", "山上捡的，也能换。", 2},
    {ItemId::Stone, "石块", "砌灶、砌箱都用。", 2},
    {ItemId::Fertilizer, "肥泥", "撒在畦上，收成会多一捧。", 10},
    {ItemId::SprinklerKit, "潮灌", "放在畦上，自己浇。", 80},
    {ItemId::ScarecrowKit, "草人", "乌鸦会绕开。", 40},
    {ItemId::ChestKit, "木箱", "放下就能装东西。", 20},
    {ItemId::WeaponPole, "竹矛", "潮窟里防身。", 30},
    {ItemId::Sap, "树脂", "果树上一碗一碗。", 6},
    {ItemId::Fruit, "时鲜果", "自家树上的。", 12},
    {ItemId::FriedEgg, "煎蛋", "鸡窝里捡的，锅里一煎。", 18},
    {ItemId::FishSoup, "鱼汤", "海鱼配海藻。", 32},
    {ItemId::TideFlower, "潮花", "四颗心，送出去就是约会。", 0},
    {ItemId::TideFoam, "潮沫", "潮沫棚里过夜结的。", 12},
    {ItemId::AgedWine, "陈酿", "酱窖里沉过的米酒或果酒。", 180},
    {ItemId::Pickle, "腌果", "酱窖或灶上都能做。", 55},
};
static_assert(sizeof(kItems) / sizeof(kItems[0]) == static_cast<size_t>(ItemId::Pickle) + 1,
              "kItems must match original named items through Pickle");
constexpr bool ItemsOrdered() {
  for (size_t i = 0; i < sizeof(kItems) / sizeof(kItems[0]); ++i)
    if (static_cast<size_t>(kItems[i].id) != i) return false;
  return true;
}
static_assert(ItemsOrdered(), "kItems must be indexed by int(ItemId)");

const Recipe kRecipes[] = {
    {ItemId::BoiledClam, "盐水蛤蜊", "水开，盐，蛤。就这样。", {ItemId::Clam, ItemId::None, ItemId::None}, {4, 0, 0}, false, Season::Spring, true, BuffId::Fishing, 5, false},
    {ItemId::BoiledClam, "盐水花蛤", "花蛤更适合这样煮。", {ItemId::FlowerClam, ItemId::None, ItemId::None}, {4, 0, 0}, false, Season::Spring, true, BuffId::Fishing, 6, false},
    {ItemId::SteamedCrab, "清蒸螃蟹", "蟹要活的，锅要热的。", {ItemId::Crab, ItemId::None, ItemId::None}, {1, 0, 0}, false, Season::Spring, true, BuffId::Defense, 8, false},
    {ItemId::Tea, "粗茶", "开水就行。", {ItemId::None, ItemId::None, ItemId::None}, {0, 0, 0}, false, Season::Spring, true, BuffId::None, 0, false},
    {ItemId::GrandmaClam, "外婆的蛤蜊汤", "手账写：姜两片，蛤一捧，别煮老。", {ItemId::Clam, ItemId::Seaweed, ItemId::None}, {6, 1, 0}, true, Season::Spring, true, BuffId::Luck, 10, true},
    {ItemId::GrandmaCrab, "蟹粉豆腐", "秋蟹黄肥的时候才像那么回事。", {ItemId::Crab, ItemId::None, ItemId::None}, {2, 0, 0}, true, Season::Autumn, false, BuffId::Attack, 12, true},
    {ItemId::RiceWine, "温一壶米酒", "坛子见底之前，还能温出几壶。", {ItemId::None, ItemId::None, ItemId::None}, {0, 0, 0}, false, Season::Winter, true, BuffId::Speed, 6, false},
    {ItemId::FriedEgg, "煎蛋", "鸡窝里捡的，锅里一煎。", {ItemId::Egg, ItemId::None, ItemId::None}, {1, 0, 0}, false, Season::Spring, true, BuffId::Mining, 6, false},
    {ItemId::FishSoup, "鱼汤", "海鱼配海藻，汤是白的。", {ItemId::Fish, ItemId::Seaweed, ItemId::None}, {1, 1, 0}, false, Season::Spring, true, BuffId::Fishing, 10, true},
    {ItemId::Pickle, "腌果", "时鲜果加一把盐。", {ItemId::Fruit, ItemId::None, ItemId::None}, {2, 0, 0}, false, Season::Spring, true, BuffId::Speed, 5, false},
    {ItemId::FriedEgg, "蛋炒青菜", "蛋和畦里的菜。", {ItemId::Egg, ItemId::CropGreens, ItemId::None}, {1, 1, 0}, false, Season::Spring, true, BuffId::Attack, 8, false},
    {ItemId::FishSoup, "鱼子粥", "鱼子下锅，汤更厚。", {ItemId::Roe, ItemId::Seaweed, ItemId::None}, {1, 1, 0}, false, Season::Spring, true, BuffId::Luck, 10, true},
};

const CraftRecipe kCraft[] = {
    {ItemId::ChestKit, "木箱", "木头和石头钉起来。", {ItemId::Wood, ItemId::Stone, ItemId::None}, {20, 5, 0}},
    {ItemId::Fertilizer, "肥泥", "海藻沤一夜。", {ItemId::Seaweed, ItemId::None, ItemId::None}, {2, 0, 0}},
    {ItemId::ScarecrowKit, "草人", "木头扎海藻。", {ItemId::Wood, ItemId::Seaweed, ItemId::None}, {10, 1, 0}},
    {ItemId::SprinklerKit, "潮灌", "铜锭铁锭各一块。", {ItemId::CopperBar, ItemId::IronBar, ItemId::None}, {1, 1, 0}},
    {ItemId::WeaponPole, "竹矛", "浮木削尖。", {ItemId::Driftwood, ItemId::Wood, ItemId::None}, {1, 4, 0}},
    {ItemId::TideFlower, "潮花", "时鲜果扎一把。", {ItemId::Fruit, ItemId::None, ItemId::None}, {2, 0, 0}},
    {ItemId::HiveKit, "蜂箱", "木头和花。", {ItemId::Wood, ItemId::TideFlower, ItemId::None}, {20, 1, 0}},
    {ItemId::TapperKit, "树液采集器", "铜碗挂树上。", {ItemId::CopperBar, ItemId::Wood, ItemId::None}, {1, 8, 0}},
    {ItemId::KegKit, "酿酒桶", "木头箍铁。", {ItemId::Wood, ItemId::IronBar, ItemId::None}, {30, 1, 0}},
    {ItemId::JarKit, "制罐机", "石头和木头。", {ItemId::Stone, ItemId::Wood, ItemId::None}, {20, 10, 0}},
    {ItemId::MushroomBoxKit, "蘑菇箱", "木头和肥泥。", {ItemId::Wood, ItemId::Fertilizer, ItemId::None}, {15, 1, 0}},
    {ItemId::IncubatorKit, "孵化器", "木头和铜。", {ItemId::Wood, ItemId::CopperBar, ItemId::None}, {20, 1, 0}},
    {ItemId::RecycleKit, "回收机", "铁锭。", {ItemId::IronBar, ItemId::Stone, ItemId::None}, {1, 10, 0}},
    {ItemId::Sword, "竹剑", "韧竹削成护身的短剑。", {ItemId::Wood, ItemId::Driftwood, ItemId::None}, {12, 2, 0}},
    {ItemId::Dagger, "短匕", "铜刃配木柄。", {ItemId::CopperBar, ItemId::Wood, ItemId::None}, {1, 4, 0}},
    {ItemId::Hammer, "石锤", "石头箍在硬木柄上。", {ItemId::Stone, ItemId::HardWood, ItemId::None}, {18, 3, 0}},
    {ItemId::Sling, "弹弓", "布条和硬木做的远手。", {ItemId::Cloth, ItemId::HardWood, ItemId::None}, {1, 2, 0}},
    {ItemId::ShoeLeather, "皮鞋", "厚布纳成耐走的鞋。", {ItemId::Cloth, ItemId::Wood, ItemId::None}, {2, 4, 0}},
    {ItemId::ShoeTide, "潮靴", "潮沫封住鞋面的针脚。", {ItemId::Cloth, ItemId::TideFoam, ItemId::None}, {2, 2, 0}},
    {ItemId::ShoeMine, "矿靴", "铁片护住脚背。", {ItemId::Cloth, ItemId::IronBar, ItemId::None}, {2, 2, 0}},
    {ItemId::RingAtk, "攻戒", "铜圈里嵌一粒史莱姆晶。", {ItemId::CopperBar, ItemId::Slime, ItemId::None}, {1, 3, 0}},
    {ItemId::RingDef, "守戒", "铁圈里压进细石。", {ItemId::IronBar, ItemId::Stone, ItemId::None}, {1, 8, 0}},
    {ItemId::RingMagnet, "磁戒", "铜铁相咬，能牵动小物。", {ItemId::CopperBar, ItemId::IronBar, ItemId::None}, {1, 1, 0}},
    {ItemId::RingGlow, "光戒", "晶矿磨亮后嵌进铜圈。", {ItemId::CrystalOre, ItemId::CopperBar, ItemId::None}, {1, 1, 0}},
    {ItemId::Wood, "整理浮木", "把浮木整理成一根木材。", {ItemId::Driftwood, ItemId::None, ItemId::None}, {1, 0, 0}},
    {ItemId::Bait, "鱼饵", "把沙虫制成鱼饵。", {ItemId::Sandworm, ItemId::None, ItemId::None}, {1, 0, 0}},
    {ItemId::Cloth, "织布", "两份羊毛纺成布料。", {ItemId::Wool, ItemId::None, ItemId::None}, {2, 0, 0}},
    {ItemId::Mayo, "蛋黄酱", "两枚鸡蛋拌成蛋黄酱。", {ItemId::Egg, ItemId::None, ItemId::None}, {2, 0, 0}},
    {ItemId::Cheese, "奶酪", "鲜奶凝成奶酪。", {ItemId::Milk, ItemId::None, ItemId::None}, {1, 0, 0}},
    {ItemId::FertilizerFine, "优质肥", "肥泥拌贝壳碎屑。", {ItemId::Fertilizer, ItemId::Clam, ItemId::None}, {1, 1, 0}},
    {ItemId::FertilizerBest, "高级肥", "优质肥掺入砗磲晶。", {ItemId::FertilizerFine, ItemId::CrystalOre, ItemId::None}, {1, 1, 0}},
    {ItemId::SpeedGro, "生长激素", "海藻配铜矿催芽。", {ItemId::Seaweed, ItemId::CopperOre, ItemId::None}, {2, 1, 0}},
    {ItemId::SprinklerFine, "优质潮灌", "潮灌加固金锭。", {ItemId::SprinklerKit, ItemId::GoldBar, ItemId::None}, {1, 1, 0}},
    {ItemId::SprinklerBest, "砗磲质潮灌", "优质潮灌配砗磲锭。", {ItemId::SprinklerFine, ItemId::CrystalBar, ItemId::None}, {1, 1, 0}},
    {ItemId::AutoFeedKit, "自动喂食器", "铁锭和木料做自动食槽。", {ItemId::IronBar, ItemId::Wood, ItemId::None}, {2, 20, 0}},
    {ItemId::AutoCollectKit, "自动收集器", "金锭和布做收货箱。", {ItemId::GoldBar, ItemId::Cloth, ItemId::None}, {1, 1, 0}},
};

// Collection reading is independent of discovery labels and plot journal pages.
struct LostBookReading { const char* title; const char* text; };
constexpr LostBookReading kLostBookReadings[] = {
    {"等潮的时候",
     "老陈把竹竿横放在堤边，鞋尖碰了碰水。小林已经提起篮子，正要往滩上走，老陈叫住他：“先等等，刚才那道浪还没退干净。”\n\n小林低头看表，又看海。过了一会儿，水真的退回去一截，露出一小片深色的沙。他把表揣好，捡起篮子，走了两步又回头问：“现在呢？”\n\n“现在走。”老陈站起来，把竹竿递给他，“回来也看一眼，别只记着出去。”"},
    {"石头底下的客人",
     "阿婆翻开一块石头，底下的海螺缩在水边。小林蹲下来画它，刚画好半个壳，一滴水落到纸上，把那条线洇开了。\n\n“这回画成两只了。”阿婆看着纸上的墨影笑。小林没有急着擦，先把石头轻轻放回去，再在旁边补了一笔：水滴，不是第二只海螺。"},
    {"两行记号",
     "小林把两张记号纸并排放在桌上：上面各画着一道弯线，连转弯的方向都一样。阿珍送来一只洗净的碗，瞥了一眼：“这是记了两遍？”\n\n“我原来也这么想。”小林把两张纸靠拢，“你看这一张，弯线末尾多了一道短岔，另一张没有。”\n\n阿珍拿碗沿压住被风吹起的纸角，凑近看了看：“这回看见了。你先记清楚，碗等会儿还我。”小林笑着应下，在短岔旁边补了一个小点。"},
    {"留着那截弯木",
     "阿桃搬来一摞浮木，挑出一截弯的，犹豫着放到旁边。阿强看见了，没让她扔，只说：“先搁墙边，别挡路。”\n\n后来修一只小凳子，直木削了两回都不合，阿桃忽然想起那一截。她把弯木拿来比了比，角度正好；阿强看了一眼，把尺子递给她，让她自己量。"},
    {"一筐新鲜",
     "阿珍把刚送来的海货倒进浅盘，忽然从筐底拣出一片叶子。来送货的人不好意思地伸手要拿，她先用水冲了冲盘沿，说：“这片可不能下锅。”\n\n对方愣了一下，才发现她在开玩笑。两人把余下的东西仔细挑好，空筐交还时，阿珍还记得把叶子放在最上面。"},
    {"堤上的两行脚印",
     "退潮后，阿海沿堤边走了一段，发现身后多了一行小脚印。他回头时，乐乐正踩着他留下的大脚印往前跳，跳到一半，鞋尖没够着。\n\n阿海把步子放短了些。两行脚印于是又并到一处，直到堤边转弯，才一大一小分开。"},
    {"雨后的沙",
     "雨刚停，阿婆就领着乐乐看沙面。一个小泡鼓起来，乐乐伸手去指，还没碰到，它已经破了。\n\n“它跑啦！”乐乐盯着那一小点湿沙。阿婆没有马上回答，等旁边又冒出一个泡，才说：“再看，这回慢一点。”"},
    {"风里写字",
     "小周在门口写地址，纸被风掀起来两次。第三次，她干脆把笔横在纸上，先追出门捡回吹走的信封。\n\n回来时，信封边角沾了点沙。她轻轻弹掉，把地址写得比刚才更大：“字清楚一点，总能找到人。”"},
    {"桌上的热汤",
     "阿婆尝了一口汤，没立刻说话。阿珍看着她，又看了看灶上的锅：“是不是淡了？”\n\n阿婆把勺子放下，伸手把旁边一只空碗拉近：“味道正好。再盛一点，给晚来的留着。”阿珍这才松了口气，转身去拿汤勺。"},
    {"最后一壶水",
     "阿禾浇完田，壶里还剩浅浅一层。乐乐跟在后面问：“这一点够做什么？”\n\n阿禾没有回答，走到田埂边，把水慢慢倒给一棵叶尖发软的小苗。她晃了晃空壶：“刚好够它喝一口。”乐乐跑去水边，替她把壶盖捡了回来。"},
    {"岔路口的记号",
     "阿山把一小块石头放在岔路旁，又退开几步看。同行的人问他是不是怕认错路，他说：“怕。路一多，我也会走岔。”\n\n说完他把石头转了一面，露出一道浅浅的白纹：“这样回来时，从那边也看得见。”同行的人看了两眼，跟着他继续往前走。"},
    {"灯罩上的盐",
     "阿吉擦灯罩时，总先擦自己够得着的那一边。那天风大，另一边的盐还没擦净，灯光便在玻璃上晕成一小团。\n\n阿珍路过，替他扶住晃动的梯子：“你这边擦得亮，那边还像起了雾。”阿吉换了个位置，伸长手把最后一块也擦干净。\n\n他退下来，隔着几步又看了一眼。光这回透亮了。阿吉把布搭在梯子上，望向海面：“晚归的人从那边看，应该也清楚了。”"},
    {"两件之间",
     "桌上并排放着两件看着相近的东西。离得远时几乎分不清，拿到光下，一件边缘圆些，另一件上有一道细细的弯纹。\n\n记笔记的人先把相同的地方写在一行，再把不同的地方分开记。等旁边的人来看，也能顺着那两行字，找到他刚才看到的细节。"},
    {"漏光的网眼",
     "老陈把网提起来对着太阳，阿海在另一边捏住网角。两人看了半天都说没有破，等网放回桌上，一根线头却挂住了杯把。\n\n“在这儿等着呢。”阿海把线头递过去。老陈补好那一处，再提起来看了一遍，这回杯子没再跟着动。"},
    {"风过门前",
     "夜里的风过去，几家门前都落了叶子。有人拿着扫帚出来，先扫自家台阶，又顺手把隔壁门口那一小堆拢到一起。\n\n墙角还靠着一只被风带来的空筐。大家认得那是谁家的，路过时就捎回去；主人把筐接过来，拍掉底下的沙，向送来的人道了谢。"},
    {"没写完的账",
     "小云翻到一本旧账本的末页，发现中间夹着一片压平的小叶子。她把叶子拿出来，书页上留下一道浅浅的影。\n\n一旁的人要接过去，她却先找来一张干净纸，把叶子垫好：“账本可以继续记，这一片先别弄碎。”她合上本子，把纸轻轻夹在封面里。"},
    {"空着的座位",
     "饭菜端上桌，阿珍发现还空着一张凳子，便把汤碗往中间挪了挪。阿梅进门时，手里还拎着没来得及放下的包。\n\n“给你留了。”阿珍替她把碗推过去。阿梅坐下先喝了一口，才想起道谢；阿珍笑她：“这句不着急，你先趁热吃。”"},
    {"筐里的气味",
     "阿福整理菜摊时，总先闻一闻刚掀开的筐。乐乐学他，鼻子凑得太近，差点碰倒一把带水的青菜。\n\n阿福托住筐沿，递给他一片完整的叶子：“闻出来了吗？”乐乐认真想了想，说像下过雨的院子。阿福没说对不对，只把叶子放回了筐里。"},
    {"潮窟里的回声",
     "阿山在潮窟里说了句“到了”，回声晚了一点才从暗处传来。同行的人以为前面还有谁，停下脚步，举灯往里照。\n\n阿山也听见了，没有催。他等那阵回声静下去，才敲了敲身旁的岩壁：“这一段就是这样，先看好脚下。”"},
    {"借来的船",
     "阿海把船系好时，发现绳结打得和出门前不一样。他伸手解了两次，才把湿绳从木桩上松下来。\n\n岸上的阿强看了一眼：“结是牢的，下回留个头。”阿海重新绕了一遍，特意把绳头多留出一截，拉给他看。阿强点点头，两人便各自忙去了。"},
    {"写给下一位",
     "小云把散开的纸页重新理齐，发现末尾还空着半页。乐乐问：“不写满吗？”\n\n“先留着。”小云把纸推到他面前，“以后见到有意思的事，还能接着记。”乐乐拿起笔，想了半天，只在角落画了一条弯弯的水线。小云看了，没有替他把余下的空白填上。"},
};
static_assert(sizeof(kLostBookReadings) / sizeof(kLostBookReadings[0]) == kLostBookN);

// Repeatable secret-note reading and observation prose; no gameplay state here.
struct SecretNoteReading { const char* title; const char* text; const char* observation; };
constexpr SecretNoteReading kSecretNoteReadings[] = {
    {"堤上的位置",
     "潮上来时，先别追着水线走。去堤上坐一会儿，让海自己把远近说清楚。",
     "你坐下后才看清，浪总是先碰到堤前那片深色的水。"},
    {"石头的另一面",
     "翻开一块礁石看看，走之前再把它放回原处。底下的住客也要有屋顶。",
     "石头回到原处，边缘的一小圈水慢慢静下来。"},
    {"贝壳床的沙",
     "东边有一处贝壳床。若有人告诉你怎么找到它，挖开一小处，看看沙里细细粗粗的颗粒。",
     "刚挖开的沙里，细粒和粗粒混在一起。你记住了这处贝壳床。"},
    {"一口气",
     "滩上有时会冒出一个小泡。看到它，先记住位置，再挖开那一小处。\n\n不用忙着替它想好下面是什么；等你挖过，泡会自己消失。",
     "泡不见了，刚才那一点动静也停了下来。沙下有时有东西，有时只是一口气。"},
    {"退潮留下的路",
     "水退到能走下滩的时候，找一处普通沙地挖一挖。\n\n沙底不一定藏着东西。空出来的一小处，也能告诉你刚才水走到过这里。",
     "你把沙拨开，脚边留下一小处新挖过的痕迹。退下去的水把这里暂时交给了你。"},
    {"水带来的木头",
     "潮水有时会把木头送到堤边。碰见的时候，拾一块起来看看。\n\n它离开原来的地方很久了，到了岸上，才轮到你决定它下一步去哪儿。",
     "你换了个握法，掌心顺着浮木的弯处慢慢合拢。"},
    {"瓶子在岸上",
     "水边若有瓶子，别急着猜里面装过什么。先把它从岸上拾起来。\n\n留在水里的东西和拿在手里的东西，看起来会有些不同。",
     "你把瓶子扶正，手指沿着瓶身抹去一层水。"},
    {"重读航海残页",
     "有些字到了岸上，已经被水泡得认不全了。你若在手账里见过航海残页，可以再翻回那一页。\n\n不必把缺掉的字猜出来；先看看留下来的部分，想想纸是怎样到这片岸边的。",
     "你又读了一遍残留的字。纸上的空白还在，却不妨碍你记住它曾经漂到这里。"},
    {"堤边看天气",
     "想找老陈说话，可以先看看天气，再去堤边走走。\n\n风暴和台风来的时候，他不会像平常那样到堤边钓鱼；天合适、又碰上他在的时候，走近问候一声。",
     "今天堤边有老陈。你抬头看了一眼天，也记住了他会挑天气出门。"},
    {"退潮时的小林",
     "想在滩上碰见小林，先看看水有没有退。\n\n水退开后，他有时会到礁石区附近。若真的看见他在那里，走近打个招呼，再看看脚下露出来的滩。",
     "水退开了，小林也在滩上。你们站的地方，刚才还不一定能走到。"},
    {"船坞旁的阿强",
     "船坞在主街上。想问木头怎么变成能出海的东西，可以去船坞附近找找阿强。\n\n先看清他是不是在，再走近说话；船不是说造就能立刻造好的。",
     "你在船坞旁见到了阿强。想起一件能用的东西，总要有人耐心把它做出来。"},
    {"餐厅前的阿珍",
     "阿珍在意送来的东西新不新鲜。白天经过她的餐厅，可以留意门前有没有她的身影。\n\n如果正好遇见，就打声招呼。今天说什么，留给她自己决定。",
     "你在餐厅附近向阿珍打了个招呼，身旁就是她平日经营的餐厅。"},
    {"电视里的明天",
     "屋里的电视有时说顺，有时说不顺，也有平常的时候。\n\n看一眼它对明天的说法，再去忙手头的事。别把一句运势，当成一定会发生的事。",
     "你听完电视对明天的说法，把它记在心里。接下来的日子，还要自己一步步过。"},
    {"灶台边的一顿",
     "带回来的东西，不一定都要立刻卖掉。家里有灶台，备齐材料时可以做一份吃的。\n\n不必照着别人的口味猜；先看清眼前能做什么，再把材料交给灶火。",
     "一份吃的做好了。原来带回家的材料，也可以在这里变成一顿饭。"},
    {"工作台上的工序",
     "家里的工作台上，可以把几样东西做成另一件。开始之前，先把所需材料数一遍。\n\n真正动手以后，再看看手里的材料变成了什么；有些活儿，就是这样一件一件做出来的。",
     "这道工序做完了。原先分开拿着的材料，已经成了你选的那件东西。"},
    {"空畦里的种子",
     "一块翻好的空畦，不必一直空着。看看手边有什么合适的种子，再选一格种下去。\n\n不是每粒种子都愿意在每个季节发芽；若眼前还不合适，就等合适的时候再来。",
     "种子进了土，这一格有了要等的东西。它长成什么，还要看以后的照料。"},
    {"这一格的水",
     "种下去以后，别只顾着看它长高。回到那一畦，看看土是不是还需要水。\n\n干的时候浇一次，已经浇过的就留给明天。你总会慢慢认得这一格的日子。",
     "这一格浇过了。你记住眼前这片土，明天再来时，还能认出今天照料过的地方。"},
    {"收起一日的成果",
     "有一日回来看田，长熟的那一格终于可以收了。\n\n动手前给背包留一点地方。收起来的这一份，和种下去那天隔着许多次照看。",
     "你从那一格收起了成熟的作物。种下时看不见的日子，都留在了这一次收成里。"},
    {"猫愿意靠近时",
     "回家以后，若猫就在屋里，可以走近摸摸它。\n\n不必把手停留太久；它愿意的时候会回应，不想再被打扰时，也该让它自己待着。",
     "你轻轻摸了摸猫，掌心记住了这一小会儿的温暖。"},
    {"潮窟里的回音",
     "潮窟里有能敲开的矿石。准备好了工具和力气，再挑一块完整的试试。\n\n不必猜里面是什么；石头开了，先听听这一声在洞里落下来。",
     "石头应声裂开。你在碎开的矿石旁停了一下，听见敲击的声音渐渐散开。"},
    {"向下一层",
     "潮窟的路向下，一层接着一层。找到楼梯的时候，先看看自己还有没有继续走的余力。\n\n准备好了就下一层；到了下面，再认一认刚到的地方。",
     "你走到了下一层。回头看看来时的方向，才发现刚才的楼梯已经留在了上面。"},
    {"回到地面的电梯",
     "走深了，也别忘记潮窟里有一条回地面的路。\n\n走到已经开通的电梯旁，选地面。门打开之后，再把外面的风和洞里的空气分开想一想。",
     "电梯把你送回了地面。离开潮窟后，海风的味道又近了一些。"},
    {"柜子里留下的位置",
     "有些东西从滩上、从石头里来，最后留在标本屋的柜子里。\n\n去打开一只柜子，选一件已经捐出的标本看看。它离开原来的地方以后，有人在这里替它留了位置。",
     "你停在一件已捐出的标本前。它现在有了可以被人再次看见的位置。"},
    {"潮石敲开的声音",
     "有一种石头，外面看不出里面藏着什么。若你有潮石，可以带去铁匠铺的铁砧。\n\n留好背包空间，等它敲开，再看这一次得到的是什么。每一块都不必长成同一种样子。",
     "潮石敲开了。你看见这一次留下的东西，也记住了它原来藏在一层石壳里。"},
    {"潮窟水面的鱼影",
     "洞里也有水，潮窟的钓点就在水边。若那一处能钓，就带好钓具，在那里试一杆。\n\n等鱼真的收上来，再看看这份收获；洞里的水与海面离得不近，各有各的样子。",
     "这一杆在潮窟的水边有了收获。你看着手里的鱼，想起自己刚才站在洞里的那一片水旁。"},
};
static_assert(sizeof(kSecretNoteReadings) / sizeof(kSecretNoteReadings[0]) == kSecretNoteN);

const JournalPage kPages[] = {
    {"开篇",
     "孩子，铺子和滩涂都交给你了。\n\n没有什么要你去完成。把这片滩涂照顾好，它会回报你的。\n\n潮水每天都不在同一个时辰。你跟着它走就行。\n\n—— 外婆",
     Flag::ShopOpened, true},
    {"潮汐",
     "这片海一天两涨两落，但不是按钟点来的。今天卯时退，明天可能要等到巳时。\n\n涨潮时别下滩。整理渔网，和人说话，看海。偶尔潮水会把别处的东西送上来。\n\n退潮才是干活的时候。",
     Flag::FirstHighTide, false},
    {"赶海",
     "泥要看颜色。发黑的地方藏蛤，发亮的沙地找花蛤。螺在潮沟，海胆贴礁石。\n\n别一次掏空。留一点，明天还在。",
     Flag::FirstForage, false},
    {"清明蛏",
     "清明前后挖蛏最好。竹签斜着探，遇到硬壳再下手。挖完把洞填上，沙才不会塌。",
     Flag::Qingming, false},
    {"石头",
     "翻开的石头下面是别人的家。石斑、海星、偶尔章鱼。看过、拿过，要把石头放回去。\n\n不放回去的滩，过两季会变得很安静。",
     Flag::FirstRock, false},
    {"雨后",
     "下雨后天的沙地会冒泡。那是蛤蜊在呼吸。找气泡挖下去，比瞎挖准得多。",
     Flag::FirstRain, false},
    {"老陈",
     "他清晨坐在堤坝上。话少，但这片海的脾气他都知道。台风那天他不会出来——看见堤坝空着，就别出门。\n\n米酒是开门的钥匙。",
     Flag::MetChen, false},
    {"阿珍",
     "她只要新鲜的。隔夜的，她闻得出来。和她熟了，她会提前说城里兴什么。",
     Flag::MetZhen, false},
    {"小林",
     "外来的学生，租在镇上写论文。帮他采标本，他教你认那些叫不出名字的东西。稀有的，别急着卖。",
     Flag::MetLin, false},
    {"阿强",
     "船和架子他都能做。但不是给钱就干活的人。先把浮木收好，再把话说明白。朋友做成了，龙骨自然会给你。",
     Flag::MetQiang, false},
    {"贝壳床",
     "阿婆说：沙地靠东，下雨后冒泡最多的那一小片。别一次挖完，它是老滩。",
     Flag::PoToldShellBed, false},
    {"大潮",
     "老陈说的大退，礁石东侧会露出平时看不见的沟。去一次就明白了。",
     Flag::ChenToldTide, false},
    {"蛤蜊汤",
     "姜两片，蛤一捧，海藻少许。水开下蛤，壳张就起锅。不要胡椒，不要葱花。她写：鲜是自己的味道。",
     Flag::JournalSoup, false},
    {"秋蟹",
     "养了半年的，或笼子里最沉的那两只。豆腐在铺子后厨有一块。秋天以外做，黄是空的。",
     Flag::CookedGrandma, false},
    {"航海残页",
     "字被水泡过。拼起来，像是一个走错海峡的人，把种子和日记都交给了潮水。",
     Flag::Diary1, false},
    {"残页二",
     "写着一条偏南的航路，和一句：种子怕晒，怕淡水，不怕盐。",
     Flag::Diary2, false},
    {"残页三",
     "最后能认的字：若有人捡到，种在会淹的地方。它认得潮。",
     Flag::Diary3, false},
    {"失落书·农事", "畦要浇，肥分三档。生长激素能少等一天。", Flag::FirstForage, false},
    {"失落书·潮窟", "每五层电梯，每十层箱子。深穴没有电梯。", Flag::EnteredMine, false},
    {"失落书·讨海", "竿、饵、钩会改绿条。传奇鱼一生一条。", Flag::FirstForage, false},
    {"失落书·外岛", "阿强修好的远礁船先带人登岛。金潮果不是船票：十枚通火礁，三十枚亮雾灯人的牌。", Flag::IslandOpen, false},
};

// Compact Npc tables: indexed by static_cast<int>(NpcId), O(1) without switch.
constexpr const char* kNpcNames[] = {
    "老陈", "阿珍", "小林", "阿强", "阿婆", "阿福",
    "小周", "林姨", "村长", "画家", "阿吉", "阿海",
    "阿梅", "小云", "阿山", "阿禾", "阿桃", "阿军",
    "仙婆", "潮贸店员", "货郎", "乐乐", "铁匠", "客栈",
    "潜水员", "鹦鹉人", "海边老人", "雾灯人",
};
constexpr const char* kNpcRoles[] = {
    "退休渔夫", "海鲜餐厅", "生物学研究生", "修船", "隔壁", "卖菜",
    "邮局", "小学", "村长", "夏天来避暑", "灯塔", "码头",
    "医生", "书店经营者", "矿工", "花畦", "造船学徒", "民兵",
    "巫师塔", "潮贸", "行商", "孩子", "铁匠铺", "客栈老板",
    "潜水", "外岛", "潮誓坠", "赌场",
};
constexpr Vec2 kNpcHomes[] = {
    {88, 200}, {248, 236}, {424, 236}, {336, 236}, {536, 236}, {200, 268},
    {120, 280}, {280, 280}, {200, 300}, {500, 188}, {36, 212}, {400, 192},
    {180, 292}, {220, 292}, {260, 292}, {300, 292}, {340, 292}, {380, 292},
    {160, 312}, {232, 312}, {380, 204}, {140, 300}, {264, 312}, {448, 280},
    {24, 220}, {176, 276}, {312, 220}, {360, 300},
};
constexpr ItemId kNpcPreferredGift[] = {
    ItemId::RiceWine,  ItemId::FlowerClam, ItemId::RareSpecimen, ItemId::Driftwood,
    ItemId::BoiledClam, ItemId::Seaweed,    ItemId::Tea,         ItemId::Tea,
    ItemId::SteamedCrab, ItemId::ForeignShell, ItemId::Fish,     ItemId::Bait,
    ItemId::Cloth, ItemId::Tea, ItemId::Stone, ItemId::Fruit, ItemId::Wool, ItemId::SteamedCrab,
    ItemId::PrismShard, ItemId::Wine, ItemId::ForeignShell, ItemId::FriedEgg, ItemId::CopperBar,
    ItemId::Tea, ItemId::Urchin, ItemId::Fruit, ItemId::ForeignShell, ItemId::Slime,
};
static_assert(sizeof(kNpcNames) / sizeof(kNpcNames[0]) == static_cast<size_t>(NpcId::COUNT),
              "kNpcNames size mismatch");
static_assert(sizeof(kNpcRoles) / sizeof(kNpcRoles[0]) == static_cast<size_t>(NpcId::COUNT),
              "kNpcRoles size mismatch");
static_assert(sizeof(kNpcHomes) / sizeof(kNpcHomes[0]) == static_cast<size_t>(NpcId::COUNT),
              "kNpcHomes size mismatch");
static_assert(sizeof(kNpcPreferredGift) / sizeof(kNpcPreferredGift[0]) ==
                  static_cast<size_t>(NpcId::COUNT),
              "kNpcPreferredGift size mismatch");

}  // namespace

const ItemInfo& GetItem(ItemId id) {
  const int i = static_cast<int>(id);
  if (i < 0 || i >= static_cast<int>(ItemId::COUNT)) return kItems[0];
  if (i <= static_cast<int>(ItemId::Pickle)) return kItems[i];
  if (i < static_cast<int>(ItemId::NAMED_COUNT)) return LookupNamedExtra(id);
  static const auto genItems = [] {
    constexpr int kBase = static_cast<int>(ItemId::NAMED_COUNT);
    constexpr int kGenN = static_cast<int>(ItemId::COUNT) - kBase;
    std::array<ItemInfo, kGenN> arr{};
    for (int k = 0; k < kGenN; ++k) {
      FillGeneratedItem(static_cast<ItemId>(kBase + k), arr[static_cast<size_t>(k)]);
    }
    return arr;
  }();
  return genItems[static_cast<size_t>(i - static_cast<int>(ItemId::NAMED_COUNT))];
}

const char* ItemName(ItemId id) { return GetItem(id).name; }

int SellPrice(ItemId id, int freshnessDays, int quality) {
  int p = GetItem(id).sellPrice;
  if (IsSeafood(id) && freshnessDays > 0 && p > 0) {
    const int64_t decay = static_cast<int64_t>(freshnessDays) * 3;
    p = decay >= p ? 1 : static_cast<int>(p - decay);
  }
  if (id == ItemId::Bottle) return 0;
  p = static_cast<int>(p * QualityPriceMul(quality) + 0.5f);
  return p;
}

const Recipe* Recipes(int* count) {
  static const std::vector<Recipe> all = [] {
    std::vector<Recipe> v;
    const int n0 = static_cast<int>(sizeof(kRecipes) / sizeof(kRecipes[0]));
    const int n1 = ExtraRecipeCount();
    v.reserve(static_cast<size_t>(n0 + n1));
    v.insert(v.end(), kRecipes, kRecipes + n0);
    const Recipe* extra = ExtraRecipes();
    v.insert(v.end(), extra, extra + n1);
    return v;
  }();
  if (count) *count = static_cast<int>(all.size());
  return all.data();
}

const CraftRecipe* CraftRecipes(int* count) {
  if (count) *count = static_cast<int>(sizeof(kCraft) / sizeof(kCraft[0]));
  return kCraft;
}

const JournalPage* JournalPages(int* count) {
  static const std::vector<JournalPage> all = [] {
    std::vector<JournalPage> v;
    const int n0 = static_cast<int>(sizeof(kPages) / sizeof(kPages[0]));
    v.reserve(static_cast<size_t>(n0 + 5));
    v.insert(v.end(), kPages, kPages + n0);
    AppendGeneratedJournal(v);
    return v;
  }();
  if (count) *count = static_cast<int>(all.size());
  return all.data();
}

const char* LostBookReadingTitle(int i) {
  return i >= 0 && i < kLostBookN ? kLostBookReadings[i].title : "";
}

const char* LostBookReadingText(int i) {
  return i >= 0 && i < kLostBookN ? kLostBookReadings[i].text : "";
}

const char* SecretNoteReadingTitle(int i) {
  return i >= 0 && i < kSecretNoteN ? kSecretNoteReadings[i].title : "";
}

const char* SecretNoteReadingText(int i) {
  return i >= 0 && i < kSecretNoteN ? kSecretNoteReadings[i].text : "";
}

const char* SecretNoteReadingObservation(int i) {
  return i >= 0 && i < kSecretNoteN ? kSecretNoteReadings[i].observation : "";
}

const char* NpcName(NpcId id) {
  const int i = static_cast<int>(id);
  if (i < 0 || i >= static_cast<int>(NpcId::COUNT)) return "";
  return kNpcNames[i];
}

const char* NpcRole(NpcId id) {
  const int i = static_cast<int>(id);
  if (i < 0 || i >= static_cast<int>(NpcId::COUNT)) return "";
  return kNpcRoles[i];
}

static Vec2 LegacyNpcHome(NpcId id) {
  const int i = static_cast<int>(id);
  if (i < 0 || i >= static_cast<int>(NpcId::COUNT)) return {320, 240};
  return kNpcHomes[i];
}

bool NpcInTown(NpcId id, Season season) {
  if (id == NpcId::Painter) return season == Season::Summer;
  return true;
}

static Vec2 LegacyNpcPlaceAt(NpcId id, const Clock& c, const DayForecast& f, bool lowTide, uint64_t flags) {
  const int m = SafeMinuteInt(c.minute);
  if (!NpcInTown(id, GetSeason(c.day))) return {-999, -999};
  if ((f.weather == Weather::Storm || f.weather == Weather::Typhoon) &&
      id != NpcId::Cart && id != NpcId::Parrot && id != NpcId::QQ &&
      !(id == NpcId::Diver && HasFlag(flags, Flag::IslandOpen)) &&
      !(id == NpcId::Lin && lowTide)) {
    return LegacyNpcHome(id);
  }

  switch (id) {
    case NpcId::Chen:
      if (!f.chenFishes) return LegacyNpcHome(id);
      if (m >= 5 * 60 && m < 8 * 60 + 30) return {128, 204};
      return LegacyNpcHome(id);
    case NpcId::Zhen:
      if (m >= 10 * 60 && m < 14 * 60) return {248, 220};
      if (m >= 16 * 60 && m < 20 * 60) return {248, 236};
      return LegacyNpcHome(id);
    case NpcId::Lin:
      if (lowTide && m >= 9 * 60 && m < 17 * 60) return {300, 130};
      if (m >= 9 * 60 && m < 18 * 60) return {424, 228};
      return LegacyNpcHome(id);
    case NpcId::Qiang:
      if (m >= 8 * 60 && m < 17 * 60) return {340, 228};
      return LegacyNpcHome(id);
    case NpcId::Po:
      if (m >= 7 * 60 && m < 10 * 60) return {160, 216};
      if (lowTide && m >= 14 * 60 && m < 16 * 60) return {536, 152};
      return LegacyNpcHome(id);
    case NpcId::Fu:
      if (m >= 6 * 60 + 30 && m < 11 * 60) return {200, 260};
      return LegacyNpcHome(id);
    case NpcId::Zhou:
      if (m >= 9 * 60 && m < 16 * 60) return {120, 268};
      return LegacyNpcHome(id);
    case NpcId::Teacher:
      if (m >= 7 * 60 && m < 16 * 60) return {280, 268};
      return LegacyNpcHome(id);
    case NpcId::Mayor:
      if (m >= 9 * 60 && m < 12 * 60) return {200, 216};
      return LegacyNpcHome(id);
    case NpcId::Painter:
      if (m >= 8 * 60 && m < 18 * 60) return {500, 204};
      return LegacyNpcHome(id);
    case NpcId::Ji:
      if (m >= 16 * 60 && m < 19 * 60) return {40, 192};
      return LegacyNpcHome(id);
    case NpcId::Hai:
      if (m >= 6 * 60 && m < 14 * 60) return {400, 192};
      return LegacyNpcHome(id);
    case NpcId::Mei:  // 阿梅 诊所医生
      if (m >= 9 * 60 && m < 17 * 60) return {360, 268};
      if (m >= 17 * 60 && m < 19 * 60) return {216, 216};  // 傍晚散步
      return LegacyNpcHome(id);
    case NpcId::Yun:  // 小云 书店
      if (m >= 10 * 60 && m < 18 * 60) return {440, 268};
      return LegacyNpcHome(id);
    case NpcId::Shan:  // 阿山 矿工
      if (m >= 7 * 60 && m < 16 * 60) return {420, 300};  // 矿井附近
      if (lowTide && m >= 16 * 60 && m < 18 * 60) return {316, 140};  // 退潮采集
      return LegacyNpcHome(id);
    case NpcId::He:  // 阿禾 农田
      if (m >= 6 * 60 && m < 12 * 60) return {500, 250};  // 早上田里
      if (m >= 14 * 60 && m < 17 * 60) return {520, 240};  // 下午田边
      return LegacyNpcHome(id);
    case NpcId::Tao:  // 阿桃 木工学徒
      if (m >= 8 * 60 && m < 17 * 60) return {354, 228};  // 船坞帮工
      return LegacyNpcHome(id);
    case NpcId::Jun:  // 阿军 卫兵（不可婚）
      if (m >= 8 * 60 && m < 20 * 60) return {200, 300};  // 公所门口守卫
      if (m >= 20 * 60 || m < 6 * 60) return {180, 288};  // 夜巡
      return LegacyNpcHome(id);
    case NpcId::Xian:  // 仙婆 巫师
      if (m >= 10 * 60 && m < 17 * 60) return {560, 208};  // 塔前
      if (m >= 18 * 60 && m < 20 * 60) return {516, 204};  // 黄昏户外
      return LegacyNpcHome(id);
    case NpcId::JojaClerk:  // 潮贸店员
      if (m >= 9 * 60 && m < 21 * 60) return {360, 300};  // 潮贸商店
      return LegacyNpcHome(id);
    case NpcId::Cart:  // 行商 旅行货车
      if (IsTravelCartDay(c.day) && m >= 8 * 60 && m < 17 * 60) return {564, 280};  // 每周五来
      return {-999, -999};  // 不在镇上
    case NpcId::Kid:  // 乐乐 孩子
      if (m >= 8 * 60 && m < 15 * 60) return {292, 268};  // 学校
      if (m >= 15 * 60 && m < 18 * 60) return {200, 200};  // 放学玩耍
      return LegacyNpcHome(id);
    case NpcId::SmithNpc:  // 铁匠
      if (m >= 9 * 60 && m < 18 * 60) return {420, 260};  // 铁匠铺
      return LegacyNpcHome(id);
    case NpcId::Inn:  // 客栈老板
      if (m >= 11 * 60 && m < 22 * 60) return {262, 220};  // 餐厅营业
      return LegacyNpcHome(id);
    case NpcId::Diver:  // 潜水员 夜市/外岛
      if (f.weather != Weather::Storm && f.weather != Weather::Typhoon &&
          IsNightMarketDay(c.day) && m >= 18 * 60 && m < 24 * 60)
        return {100, 200};  // 夜市摊
      if (HasFlag(flags, Flag::IslandOpen)) return {-999, -999};  // 去了外岛
      return LegacyNpcHome(id);
    case NpcId::Parrot:  // 鹦鹉人 外岛
      return {-999, -999};  // 外岛或不在镇上
    case NpcId::GrannyShop:  // 海边老人 卖潮誓坠
      if (m >= 10 * 60 && m < 17 * 60) return {36, 200};  // 海边摊位
      return LegacyNpcHome(id);
    case NpcId::QQ:  // 雾灯人 赌场/任务
      return {-999, -999};  // 难以捉摸
    default:
      return LegacyNpcHome(id);
  }
}

static Vec2 ClearNpcFoot(LayoutId layout,Vec2 p){
  if(layout==LayoutId::Legacy||p.x<0||p.y<Geometry(layout).villageTop)return p;
  // Keep the schedule/time/semantic destination; place its foot just in front
  // when translating a legacy home would embed it in the new building base.
  for(int step=0;step<32&&GeometryBuildingContains(layout,p,1.f);++step)p.y+=1.f;
  return p;
}

namespace {

struct LayoutPlaces {
  Place shop, home, restaurant, boatyard, lab, dikeSit, shellBed;
  Place stove, bed, journal, strangePlant, questBoard, shippingBin, festivalStall;
  Place boatDock, mineEntrance, coop, barn, smith, carpenter, saloon, hall, museum, greenhouse;
  Place fishPond, travelCart, horse, scarecrow, hutch;
  Vec2 chenHome{};
  Vec2 shanMineWork{};
  Vec2 chenDike{};
  Vec2 linFlats{};
  Vec2 qiangBoatyard{};
  Vec2 zhenDay{};
  Vec2 zhenEvening{};
  std::array<Vec2, static_cast<size_t>(NpcId::COUNT)> npcHomes{};
  bool hasChenHome = false;
  bool hasShanMineWork = false;
  bool hasChenDike = false;
  bool hasLinFlats = false;
  bool hasQiangBoatyard = false;
  bool hasZhenDay = false;
  bool hasZhenEvening = false;
};

Place ResolvePlace(LayoutId layout, const char* key, const char* label) {
  const auto* p = FindLandmark(layout, key);
  return p ? Place{label, p->pos, p->radius} : Place{label, {}, 0.f};
}

LayoutPlaces BuildLayoutPlaces(LayoutId layout) {
  LayoutPlaces lp{};
  lp.shop = ResolvePlace(layout, "shop", "渔具铺");
  lp.home = ResolvePlace(layout, "home", "外婆的小屋");
  lp.restaurant = ResolvePlace(layout, "restaurant", "阿珍的餐厅");
  lp.boatyard = ResolvePlace(layout, "boatyard", "船坞");
  lp.lab = ResolvePlace(layout, "lab", "小林租的房子");
  lp.dikeSit = ResolvePlace(layout, "dike_sit", "堤坝");
  lp.shellBed = ResolvePlace(layout, "shell_bed", "贝壳床");
  lp.stove = ResolvePlace(layout, "outdoor_stove", "灶台");
  lp.bed = ResolvePlace(layout, "outdoor_bed", "床");
  lp.journal = ResolvePlace(layout, "outdoor_journal", "外婆的手账");
  lp.strangePlant = ResolvePlace(layout, "strange_plant", "堤坝花畦");
  lp.questBoard = ResolvePlace(layout, "board", "告示板");
  lp.shippingBin = ResolvePlace(layout, "shipping", "出货箱");
  lp.festivalStall = ResolvePlace(layout, "festival", "灯笼摊");
  lp.boatDock = ResolvePlace(layout, "dock", "小船");
  lp.mineEntrance = ResolvePlace(layout, "mine", "潮窟");
  lp.coop = ResolvePlace(layout, "coop", "鸡舍");
  lp.barn = ResolvePlace(layout, "barn", "牲口棚");
  lp.smith = ResolvePlace(layout, "smith", "铁匠铺");
  lp.carpenter = ResolvePlace(layout, "carpenter", "木工棚");
  lp.saloon = ResolvePlace(layout, "saloon", "阿珍的餐厅");
  lp.hall = ResolvePlace(layout, "hall", "公所");
  lp.museum = ResolvePlace(layout, "museum", "标本屋");
  lp.greenhouse = ResolvePlace(layout, "greenhouse", "暖棚");
  lp.fishPond = ResolvePlace(layout, "pond", "鱼塘");
  lp.travelCart = ResolvePlace(layout, "cart", "货郎担");
  lp.horse = ResolvePlace(layout, "horse", "骡");
  lp.scarecrow = ResolvePlace(layout, "scarecrow", "草人");
  lp.hutch = ResolvePlace(layout, "hutch", "潮沫棚");
  if (const auto* p = FindLandmark(layout, "chen_home")) {
    lp.chenHome = p->pos;
    lp.hasChenHome = true;
  }
  if (const auto* p = FindLandmark(layout, "shan_mine_work")) {
    lp.shanMineWork = p->pos;
    lp.hasShanMineWork = true;
  }
  if (const auto* p = FindNpcAnchor(layout, "chen_dike")) {
    lp.chenDike = p->pos;
    lp.hasChenDike = true;
  }
  if (const auto* p = FindNpcAnchor(layout, "lin_flats")) {
    lp.linFlats = p->pos;
    lp.hasLinFlats = true;
  }
  if (const auto* p = FindNpcAnchor(layout, "qiang_boatyard")) {
    lp.qiangBoatyard = p->pos;
    lp.hasQiangBoatyard = true;
  }
  if (const auto* p = FindNpcAnchor(layout, "zhen_day")) {
    lp.zhenDay = p->pos;
    lp.hasZhenDay = true;
  }
  if (const auto* p = FindNpcAnchor(layout, "zhen_evening")) {
    lp.zhenEvening = p->pos;
    lp.hasZhenEvening = true;
  }
  for (int i = 0; i < static_cast<int>(NpcId::COUNT); ++i) {
    const auto id = static_cast<NpcId>(i);
    if (layout == LayoutId::Coastal && id == NpcId::Chen && lp.hasChenHome) {
      lp.npcHomes[static_cast<size_t>(i)] = lp.chenHome;
    } else if (layout == LayoutId::Coastal && id == NpcId::Zhou) {
      lp.npcHomes[static_cast<size_t>(i)] = {218.f, 266.f};
    } else {
      lp.npcHomes[static_cast<size_t>(i)] =
          ClearNpcFoot(layout, GeometryMapLegacyPoint(layout, kNpcHomes[i]));
    }
  }
  return lp;
}

const LayoutPlaces& PlacesFor(LayoutId layout) {
  static const LayoutPlaces legacy = BuildLayoutPlaces(LayoutId::Legacy);
  static const LayoutPlaces coastal = BuildLayoutPlaces(LayoutId::Coastal);
  if (layout == LayoutId::Legacy) return legacy;
  if (layout == LayoutId::Coastal) return coastal;
  Geometry(layout);  // Validate unknown IDs by throwing std::invalid_argument.
  return coastal;
}

}  // namespace

Vec2 NpcHome(NpcId id, LayoutId layout) {
  const auto& lp = PlacesFor(layout);
  const int i = static_cast<int>(id);
  if (i >= 0 && i < static_cast<int>(NpcId::COUNT)) return lp.npcHomes[static_cast<size_t>(i)];
  return ClearNpcFoot(layout, GeometryMapLegacyPoint(layout, LegacyNpcHome(id)));
}
Vec2 NpcPlaceAt(NpcId id, const Clock& c, const DayForecast& f, bool lowTide, uint64_t flags, LayoutId layout) {
  const auto p = LegacyNpcPlaceAt(id, c, f, lowTide, flags);
  if (layout == LayoutId::Legacy || p.x < 0 || p.y < 0) return p;
  const auto& lp = PlacesFor(layout);
  if (id == NpcId::Shan && p.x == 420 && p.y == 300 && lp.hasShanMineWork) return lp.shanMineWork;
  if (id == NpcId::Chen && p.x == 128 && p.y == 204 && lp.hasChenDike) return lp.chenDike;
  if (id == NpcId::Lin && p.x == 300 && p.y == 130 && lp.hasLinFlats) return lp.linFlats;
  if (id == NpcId::Qiang && p.x == 340 && p.y == 228 && lp.hasQiangBoatyard) return lp.qiangBoatyard;
  if (id == NpcId::Zhen && p.x == 248 && p.y == 220 && lp.hasZhenDay) return lp.zhenDay;
  if (id == NpcId::Zhen && p.x == 248 && p.y == 236 && lp.hasZhenEvening) return lp.zhenEvening;
  if (layout == LayoutId::Coastal) {
    if (id == NpcId::Cart && p.x == 564 && p.y == 280) return {388.f, 210.f};
    if (id == NpcId::Tao && p.x == 354 && p.y == 228) return {160.f, 214.f};
    if (id == NpcId::SmithNpc && p.x == 420 && p.y == 260) return {454.f, 236.f};
    if (id == NpcId::Kid && p.x == 292 && p.y == 268) return {297.f, 300.f};
  }
  const auto home = LegacyNpcHome(id);
  if (p.x == home.x && p.y == home.y) {
    const int i = static_cast<int>(id);
    if (i >= 0 && i < static_cast<int>(NpcId::COUNT)) return lp.npcHomes[static_cast<size_t>(i)];
  }
  return ClearNpcFoot(layout, GeometryMapLegacyPoint(layout, p));
}

ItemId PreferredGift(NpcId id) {
  const int i = static_cast<int>(id);
  if (i < 0 || i >= static_cast<int>(NpcId::COUNT)) return ItemId::None;
  return kNpcPreferredGift[i];
}

int GiftRelationBoost(NpcId id, ItemId gift) {
  if (gift == ItemId::None) return 0;
  return GiftBoostForTaste(GiftTasteOf(id, gift), false);
}

std::vector<Line> TalkLines(NpcId id, const Clock& c, const DayForecast& f, int relation,
                            uint64_t flags, bool giftedJustNow, ItemId gift) {
  std::vector<Line> L;
  const char* n = NpcName(id);
  const Season season = GetSeason(c.day);
  const int m = SafeMinuteInt(c.minute);

  if (giftedJustNow) {
    if (id == NpcId::Chen && gift == ItemId::RiceWine) {
      L.push_back({n, "……嗯。今晚前后会有一波大退。礁石东侧，沟会露出来。去吧。"});
      return L;
    }
    if (id == NpcId::Lin && gift == ItemId::RareSpecimen) {
      L.push_back({n, "这是鳞笠藤壶的近亲，这片滩涂记录里几乎没有。你翻石头的时候认一下壳上的纹。"});
      return L;
    }
    if (id == NpcId::Qiang && gift == ItemId::Driftwood) {
      if (relation >= 28) {
        L.push_back({n, "木头倒是好木头。行，明天来，小船给你上好。不是钱的事。"});
      } else {
        L.push_back({n, "先放着。船的事，以后再说。"});
      }
      return L;
    }
    if (id == NpcId::Po && (gift == ItemId::BoiledClam || gift == ItemId::GrandmaClam)) {
      L.push_back({n, "还是这个味道。贝壳床啊……沙地靠东，下雨后冒泡最多的那一小片。别一次挖完。"});
      return L;
    }
    switch (GiftTasteOf(id, gift)) {
      case GiftTaste::Love: L.push_back({n, "这个最好。"}); break;
      case GiftTaste::Like: L.push_back({n, "喜欢。难得有人记得。"}); break;
      case GiftTaste::Dislike: L.push_back({n, "……也不是不能收。"}); break;
      case GiftTaste::Hate: L.push_back({n, "拿走。这个不必。"}); break;
      default: L.push_back({n, "收下了。难得。"}); break;
    }
    return L;
  }

  switch (id) {
    case NpcId::Chen:
      if (!f.chenFishes) {
        L.push_back({n, "这种天不要下海。"});
      } else if (m < 8 * 60 + 30) {
        if (relation < 8) L.push_back({n, "……潮水还早。"});
        else L.push_back({n, "钩在下面。你要是问今天，看云比看表准。"});
      } else {
        L.push_back({n, "不钓了。风转了。"});
      }
      break;
    case NpcId::Zhen:
      if (relation < 10) L.push_back({n, "货要新鲜。死了的别拿来。"});
      else if (season == Season::Summer)
        L.push_back({n, "城里这阵子兴海葡萄。你那绳子再养一周，正好赶上。"});
      else if (season == Season::Autumn)
        L.push_back({n, "蟹要肥的。空壳我看都不看。"});
      else
        L.push_back({n, "今天厨房还缺一筐花蛤。有就送来。"});
      break;
    case NpcId::Lin:
      if (relation < 8)
        L.push_back({n, "这块滩涂的物种组成很有意思。你要是碰到叫不出名字的，可以带来。"});
      else
        L.push_back({n, "退潮后一小时，礁石区的多样性最高。别把石头翻乱。"});
      break;
    case NpcId::Qiang:
      if (HasFlag(flags, Flag::QiangWillBuild) && !HasFlag(flags, Flag::BoatReady))
        L.push_back({n, "明日来取。别催。"});
      else if (relation < 20)
        L.push_back({n, "船不是钱的事。你先在这片滩上站稳。"});
      else
        L.push_back({n, "架子要刷就刷干净。牡蛎最讨厌懒人。"});
      break;
    case NpcId::Po:
      if (!HasFlag(flags, Flag::PoToldShellBed))
        L.push_back({n, "你外婆在的时候，沙地东边那片贝壳床是留给年节的。你若是问，我就当没听见——除非你还记得她的汤。"});
      else
        L.push_back({n, "慢慢来。滩涂急不得。"});
      break;
    case NpcId::Fu:
      L.push_back({n, "菜是菜，海是海。你若有海藻，我拿青菜跟你换。"});
      break;
    case NpcId::Zhou:
      if (relation < 10) L.push_back({n, "城里来的信很少。漂流瓶不算邮递。"});
      else L.push_back({n, "你外婆以前每周都写信寄到城里。现在这些信还在邮局抽屉里。"});
      break;
    case NpcId::Teacher:
      L.push_back({n, "孩子们下午会来堤坝看潮。你要是摆摊，别占路。"});
      break;
    case NpcId::Mayor:
      L.push_back({n, "铺子开着就好。这镇子靠的不是热闹，是还在。"});
      break;
    case NpcId::Painter:
      if (relation < 10) L.push_back({n, "水色一天要换三次。我追不上，只好把傍晚留下来。"});
      else L.push_back({n, "夏天快结束了。画完这一幅，我也该走了。你要是想要，留一张给你。"});
      break;
    case NpcId::Ji:
      if (relation < 10) L.push_back({n, "灯还亮着。你们在滩上，我在这看着。"});
      else L.push_back({n, "小时候也想出海。后来发现，守着一盏灯也挺好。"});
      break;
    case NpcId::Hai:
      if (relation < 10) L.push_back({n, "深水桩要用小船。没船就别逞能，潮会骗人。"});
      else L.push_back({n, "你外婆年轻时比谁都敢下水。我们这些人都是她教出来的。"});
      break;
    case NpcId::Mei:
      if (relation < 10) L.push_back({n, "镇上人少，病也少。倒是台风前后要小心。"});
      else L.push_back({n, "你要是累了就来诊所坐坐。有时候休息比吃药管用。"});
      break;
    case NpcId::Yun:
      if (relation < 10) L.push_back({n, "书店开着，但镇上读书的人不多。你要借书随时来。"});
      else L.push_back({n, "你外婆以前常来借海洋生物图鉴。她说认得名字，东西就不会白拿。"});
      break;
    case NpcId::Shan:
      if (relation < 10) L.push_back({n, "潮窟越往下走越深。工具不够好，别硬撑。"});
      else L.push_back({n, "第一百层下面还有深穴。不是谁都能下去的地方。"});
      break;
    case NpcId::He:
      if (relation < 10) L.push_back({n, "田要看天，海要看潮。你懂一样，另一样也不难。"});
      else L.push_back({n, "今年收成还行。分你一袋种子，明年试试看。"});
      break;
    case NpcId::Tao:
      if (relation < 10) L.push_back({n, "跟阿强学手艺。他说要先学会听木头说话。"});
      else L.push_back({n, "你那小船是阿强的得意作。我要学十年才能做出那样的。"});
      break;
    case NpcId::Jun:
      L.push_back({n, "镇上太平。这份工作更像是站岗而已。"});
      break;
    case NpcId::Xian:
      if (relation < 10) L.push_back({n, "潮汐的力量比你想象的更古老。尊重它，它会回应。"});
      else L.push_back({n, "你身上有外婆的影子。她当年也是这样，不问神灵，只问潮水。"});
      break;
    case NpcId::JojaClerk:
      L.push_back({n, "潮贸的服务很方便。办张会员卡吧。"});
      break;
    case NpcId::Cart:
      L.push_back({n, "稀罕货这周就这些。下周再来看看。"});
      break;
    case NpcId::Kid:
      L.push_back({n, "放学了！老师说退潮时能看到好多贝壳！"});
      break;
    case NpcId::SmithNpc:
      if (relation < 10) L.push_back({n, "工具要升级就拿来。铜铁金砗磲，一档比一档硬。"});
      else L.push_back({n, "你这把锄用得够狠。再给你淬一次火。"});
      break;
    case NpcId::Inn:
      L.push_back({n, "今天的特价是盐水蛤蜊。新鲜的，阿珍刚送来的。"});
      break;
    case NpcId::Diver:
      L.push_back({n, "熔岩壶是潜水时捡到的。卖你一个，记得小心熔岩。"});
      break;
    case NpcId::Parrot:
      L.push_back({n, "呱——金潮果！十枚金潮果开火礁的路！"});
      break;
    case NpcId::GrannyShop:
      L.push_back({n, "红线是老传统了。十二颗心，诚心诚意，才能送出手。"});
      break;
    case NpcId::QQ:
      L.push_back({n, "……有些事，做完了才知道值不值。"});
      break;
    default:
      L.push_back({n, "潮还好。人还在。"});
      break;
  }
  return L;
}

const char* MobName(MobKind kind) {
  static const char* names[] = {"青潮沫", "蓝潮沫", "赤潮沫", "紫潮沫", "金潮沫", "洞蝠",
      "雾灵", "骨卫", "裹布人", "尘灵", "岩蛇", "火翼龙"};
  const int index = static_cast<int>(kind);
  return index >= 0 && index <= int(MobKind::Dragon) ? names[index] : "洞中生灵";
}

const char* MineStoryTitle(int chapter) {
  static const char* titles[] = {"洞里还有住客", "潮声的回音", "旧矿工的路标", "灯下的名字",
      "深处的一点金光", "先照顾好自己", "它也想回家", "带回去的约定"};
  return chapter >= 0 && chapter < kMineStoryCount ? titles[chapter] : "潮窟见闻";
}
const char* MineStoryText(int chapter) {
  static const char* lines[] = {
      "青苔后传来窸窣声。外婆在手账里写过：洞里的住客怕突然的脚步。看清它蓄力的动作，退开半步，再出手。",
      "动静平息，石缝里响起潮声。原来外婆说的海底回音，就藏在村子的脚下。回去可以问问老陈。",
      "第二十层，旧木柱上刻着一只小船。老陈年轻时也来过这里。顺着路标走，别把回程的力气都用完。",
      "尘灵扑过来，灯下露出木牌上的字：给后来的人留一盏灯。你把倒下的灯扶正，想起外婆总替晚归的人留门。",
      "金色的矿脉后，风带着海盐味。外婆当年带回的第一颗矿石，也许就在这样的石缝里。村子的故事还没有讲完。",
      "手心被震得发麻。手账边角有外婆的小字：挖得到的石头，明天还在；平安回来的人，才等得到下一次退潮。",
      "它重伤后忽然掉头，钻向暗处。你没有听见胜利的欢呼，只听见越来越远的脚步。原来洞里的住客，也有想回去的地方。",
      "铜矿在灯下泛着暖色。老陈托你带回的不是一块贵重的石头，而是年轻时那段下矿、听潮、平安回家的日子。"};
  return chapter >= 0 && chapter < kMineStoryCount ? lines[chapter] : "";
}

Place ShopRect(LayoutId layout) { return PlacesFor(layout).shop; }
Place HomeRect(LayoutId layout) { return PlacesFor(layout).home; }
Place RestaurantRect(LayoutId layout) { return PlacesFor(layout).restaurant; }
Place BoatyardRect(LayoutId layout) { return PlacesFor(layout).boatyard; }
Place LabRect(LayoutId layout) { return PlacesFor(layout).lab; }
Place DikeSit(LayoutId layout) { return PlacesFor(layout).dikeSit; }
Place ShellBed(LayoutId layout) { return PlacesFor(layout).shellBed; }
Place StovePlace(LayoutId layout) { return PlacesFor(layout).stove; }
Place BedPlace(LayoutId layout) { return PlacesFor(layout).bed; }
Place JournalPlace(LayoutId layout) { return PlacesFor(layout).journal; }
Place StrangePlantSpot(LayoutId layout) { return PlacesFor(layout).strangePlant; }
Place QuestBoardPlace(LayoutId layout) { return PlacesFor(layout).questBoard; }
Place ShippingBinPlace(LayoutId layout) { return PlacesFor(layout).shippingBin; }
Place FestivalStallPlace(LayoutId layout) { return PlacesFor(layout).festivalStall; }
Place BoatDock(LayoutId layout) { return PlacesFor(layout).boatDock; }
Place MineEntrance(LayoutId layout) { return PlacesFor(layout).mineEntrance; }
Place CoopRect(LayoutId layout) { return PlacesFor(layout).coop; }
Place BarnRect(LayoutId layout) { return PlacesFor(layout).barn; }
Place SmithRect(LayoutId layout) { return PlacesFor(layout).smith; }
Place CarpenterRect(LayoutId layout) { return PlacesFor(layout).carpenter; }
Place SaloonRect(LayoutId layout) { return PlacesFor(layout).saloon; }
Place HallRect(LayoutId layout) { return PlacesFor(layout).hall; }
Place MuseumRect(LayoutId layout) { return PlacesFor(layout).museum; }
Place GreenhouseRect(LayoutId layout) { return PlacesFor(layout).greenhouse; }
const std::vector<FishSpotDef>& FishSpots(LayoutId layout) {
  auto make=[](LayoutId id){
    static constexpr const char* names[]={"钓点","河边钓点","湖边钓点","矿洞钓点","深穴钓点","水道钓点","荒滩钓点"};
    constexpr size_t kNameCount = sizeof(names) / sizeof(names[0]);
    std::vector<FishSpotDef> result; size_t i=0;
    for(const auto& p:Geometry(id).fishingSites) {
      const char* label = i < kNameCount ? names[i] : "钓点";
      ++i;
      result.push_back({p.scene,{label,p.standing,p.radius},p.kind});
    }
    return result;
  };
  static const auto legacy=make(LayoutId::Legacy),coastal=make(LayoutId::Coastal);
  if(layout==LayoutId::Legacy)return legacy;
  if(layout==LayoutId::Coastal)return coastal;
  Geometry(layout); // Validate before selecting, including unknown IDs.
  return coastal;
}

FishSpotKind FishWaterAt(Scene scene, Vec2 pos, LayoutId layout) {
  const auto& spots = FishSpots(layout);
  const FishSpotDef* nearest = nullptr;
  float bestDistSq = 48.f * 48.f;
  for (const auto& spot : spots) {
    if (spot.scene != scene) continue;
    // Each interior has one water type. Keep legacy scripted fishing poses
    // valid while actual player interactions use the landmark's smaller radius.
    if (scene != Scene::Overworld) return spot.water;
    const float d2 = DistSq(pos, spot.place.pos);
    if (d2 <= bestDistSq) { nearest = &spot; bestDistSq = d2; }
  }
  return nearest ? nearest->water : (spots.empty() ? FishSpotKind::Ocean : spots.front().water);
}

Place FishSpotPlace(LayoutId layout) { return FishSpots(layout).front().place; }
Place FishPondPlace(LayoutId layout) { return PlacesFor(layout).fishPond; }
Place TravelCartPlace(LayoutId layout) { return PlacesFor(layout).travelCart; }
Place HorsePlace(LayoutId layout) { return PlacesFor(layout).horse; }
Place ScarecrowPlace(LayoutId layout) { return PlacesFor(layout).scarecrow; }
Place HutchRect(LayoutId layout) { return PlacesFor(layout).hutch; }
Place InteriorBed() { return {"床", {36, 40}, 12}; }
Place InteriorStove() { return {"灶台", {112, 40}, 12}; }
Place InteriorJournal() { return {"外婆的手账", {72, 52}, 10}; }
Place InteriorDoor() { return {"门", {80, 88}, 20}; }
Place InteriorCounter() { return {"柜台", {80, 48}, 14}; }
Place InteriorCraft() { return {"工作台", {128, 40}, 12}; }
Place InteriorChest() { return {"木箱", {128, 64}, 12}; }
Place InteriorPet() { return {"猫", {48, 64}, 10}; }
Place InteriorChild() { return {"孩子", {96, 56}, 10}; }
Place InteriorAnvil() { return {"铁砧", {80, 48}, 14}; }
Place InteriorDesk() { return {"木工桌", {80, 48}, 14}; }
Place InteriorWoodPile() { return {"木材 十根120金", {128, 72}, 10}; }
Place InteriorBar() { return {"酒柜", {80, 48}, 14}; }
Place InteriorBundle() { return {"公所木牌", {80, 44}, 16}; }
Place InteriorMuseum() { return {"文物柜", {80, 44}, 16}; }
Place InteriorMuseumMineral() { return {"矿物柜", {128, 44}, 16}; }
Place InteriorLadder() { return {"往下", {120, 36}, 12}; }
Place InteriorCellarDoor() { return {"酱窖", {24, 88}, 12}; }
Place InteriorHutchPen() { return {"潮池", {80, 48}, 14}; }
Place InteriorCask(int i) {
  const float x[] = {40.f, 80.f, 120.f};
  return {"酒坛", {x[ClampInt(i, 0, 2)], 44.f}, 12};
}
Vec2 InteriorSpawn(Scene s) {
  (void)s;
  return {80, 72};
}

Vec2 FarmCellPos(int col, int row, LayoutId layout) { return GeometryFarmCell(layout,col,row);
}

Vec2 GhCellPos(int col, int row) {
  return {kGhOriginX + float(col) * float(kTile) + float(kTile) * 0.5f,
          kGhOriginY + float(row) * float(kTile) + float(kTile) * 0.5f};
}

Vec2 IslandFarmCellPos(int i) {
  i = ClampInt(i, 0, kIslandFarmN - 1);
  return {16.f + float(i % 4) * float(kTile) + float(kTile) * 0.5f,
          62.f + float(i / 4) * float(kTile) + float(kTile) * 0.5f};
}

Vec2 FruitTreePos(int i, LayoutId layout) {
  return Geometry(layout).initialTrees[ClampInt(i,0,kFruitTreeN-1)];
}

int HeartsOf(int relation) { return ClampInt(relation / kRelationPerHeart, 0, kHeartMax); }

const char* QuestKindName(QuestKind k) {
  switch (k) {
    case QuestKind::Deliver: return "送货";
    case QuestKind::Gather: return "收集";
    case QuestKind::Talk: return "传话";
    case QuestKind::Story: return "心事";
    default: return "";
  }
}

const char* ProfessionName(SkillId id, bool ten, int branch) {
  const int b = branch;
  if (id == SkillId::Farming) {
    if (!ten) return b == 2 ? "圈养" : "畦主";
    return b == 2 ? "早熟" : "巧手";
  }
  if (id == SkillId::Mining) {
    if (!ten) return b == 2 ? "晶石" : "多矿";
    return b == 2 ? "掘宝" : "炉匠";
  }
  if (id == SkillId::Foraging) {
    if (!ten) return b == 2 ? "双拾" : "林子";
    return b == 2 ? "全砗磲" : "硬木";
  }
  if (id == SkillId::Fishing) {
    if (!ten) return b == 2 ? "笼手" : "渔获";
    return b == 2 ? "宝箱" : "钓手";
  }
  if (!ten) return b == 2 ? "眼快" : "狠手";
  return b == 2 ? "厚气" : "蛮力";
}

const char* HeartEventText(NpcId id, int hearts) {
  // 2心事件
  if (hearts == 2) {
    switch (id) {
      case NpcId::Chen: return "老陈把烟袋放下。说你外婆走的那年，潮也这样。他抬头看了看云。";
      case NpcId::Zhen: return "阿珍把一碟小菜推过来。不收钱。她说，你外婆以前也爱这一口。";
      case NpcId::Lin: return "小林让你看一页笔记。字很密，海很空。他说你外婆教过他认潮水。";
      case NpcId::Qiang: return "阿强在刨木头。他头也不抬地说：你那铺子，门框该换了。";
      case NpcId::Po: return "阿婆问你，外婆的蛤蜊汤还记得味道吗。她说记得就好。";
      case NpcId::Fu: return "阿福把一把青菜递过来。说地里多的，拿去。不要钱。";
      case NpcId::Mei: return "阿梅给你看诊所后院的药草。她说有些东西，海边也有。";
      case NpcId::Yun: return "小云从书架上抽出一本旧书。说你外婆常借这本。现在给你。";
      case NpcId::Shan: return "阿山从矿里上来，手里攥着一块石头。他说，送你的。";
      case NpcId::He: return "阿禾站在田埂上。她说，外婆以前也种过这块地。收成都不错。";
      case NpcId::Tao: return "阿桃在船坞帮忙。她说，阿强很少夸人，但他说你做得不错。";
      case NpcId::Painter: return "画家放下画笔。她说，这片海的颜色，她追了一个夏天。";
      case NpcId::Zhou: return "小周把信封的边角压平：“海风一大，地址最容易被吹皱。字要写清，信才找得到人。”";
      case NpcId::Ji: return "阿吉抬头望了望天：“灯要常擦。盐落在玻璃上，远处的人看见的光就淡了。”";
      case NpcId::Hai: return "阿海说：“深水桩离岸远。没有船的时候，站在岸上看一看就够了，别硬下去。”";
      default: return "对方看了你一眼。比昨天长。";
    }
  }

  // 4心事件
  if (hearts == 4) {
    switch (id) {
      case NpcId::Chen: return "他说想带你去看一次真正的退潮。不是赶海，是看。他说你外婆懂这个。";
      case NpcId::Zhen: return "她问你晚上铺子灭灯没有。语气像在问天气。然后说，一个人要小心。";
      case NpcId::Lin: return "小林指着礁石区的一片水洼。他说那里有你外婆发现的物种，还没命名。";
      case NpcId::Qiang: return "阿强停下手里的活。他说，你那船，龙骨是你外婆留的料。现在该给你了。";
      case NpcId::Po: return "阿婆把你拉到一边。她说，外婆的贝壳床在沙地东边。雨后去挖，会有花蛤。";
      case NpcId::Fu: return "阿福说他年轻时想出海，但腿脚不好。你外婆总给他带海货。现在他还你菜。";
      case NpcId::Mei: return "阿梅说，镇上人少，她有时候很闲。如果你累了，诊所的门一直开着。";
      case NpcId::Yun: return "小云翻开一本旧账本。上面是你外婆借过的所有书。她说，现在轮到你了。";
      case NpcId::Shan: return "阿山说，矿下一百层有条暗河。他带你下去过一次，水声像潮汐。";
      case NpcId::He: return "阿禾分给你一包种子。她说，这是外婆留的老品种，别的地方没有了。";
      case NpcId::Tao: return "阿桃带你看船坞后面的木料堆。她说，阿强把最好的木头藏在这里。";
      case NpcId::Painter: return "画家说，她要走了。但她把这个夏天的画留给你。她说，这是你外婆的海。";
      case NpcId::Zhou: return "小周说：“有些信到了镇上，收信的人却搬走了。我会先收好，等有人问起。”";
      case NpcId::Ji: return "阿吉说：“小时候我总想出海。后来发现，有人在岸上看着，回来的人才更安心。”";
      case NpcId::Hai: return "阿海说：“绳子要先看磨损。潮水会替人省力，也会把逞强的人带远。”";
      default: return "你们沿着堤走了一段。谁也没提明天。";
    }
  }

  // 6心事件
  if (hearts == 6) {
    switch (id) {
      case NpcId::Chen: return "老陈把一根老竿塞给你。说这是你外婆的。现在给你，别弄丢了。";
      case NpcId::Zhen: return "阿珍说，她年轻时也想去城里。但你外婆说，这片海更需要懂它的人。";
      case NpcId::Lin: return "小林的论文写完了。他说，致谢里写了你外婆的名字。没有她，写不出来。";
      case NpcId::Qiang: return "阿强把一块刨好的木头塞给你。说手熟了，心也会稳。他难得笑了一下。";
      case NpcId::Po: return "阿婆说，你外婆走的那天，她在贝壳床边坐了一夜。潮水来了又去。";
      case NpcId::Fu: return "阿福说，他这辈子没出过海，但不后悔。地里的菜，也是一种守望。";
      case NpcId::Mei: return "阿梅说，她来镇上三年了。这里人少，但心近。她说，会一直开着诊所。";
      case NpcId::Yun: return "小云说，书店不赚钱，但她不关。因为你外婆说过，镇上需要一家书店。";
      case NpcId::Shan: return "阿山说，他在矿下见过奇怪的光。他不知道那是什么，但不害怕。";
      case NpcId::He: return "阿禾说，她爷爷和你外婆是老相识。两家人种的地，挨着潮水，也挨着彼此。";
      case NpcId::Tao: return "阿桃说，她想学会造船。不为别的，就是想留在这里，像你外婆一样。";
      case NpcId::Painter: return "画家又回来了。她说，这片海，她还没画够。也许，永远画不够。";
      case NpcId::Zhou: return "小周想起外婆寄往城里的信：“她每周都写。信里有时只说今天的潮水，像是怕远处的人忘了这里。”";
      case NpcId::Ji: return "阿吉想了想：“守灯不是站着等。我得看风、看浪，也得留神有没有船还没回来。”";
      case NpcId::Hai: return "阿海提起外婆：“她教我们先看水，再下水。敢下去之前，得知道什么时候该回来。”";
      default: return "有一句话说到一半停了。海风把它吹走。";
    }
  }

  // 8心事件
  if (hearts == 8) {
    switch (id) {
      case NpcId::Chen: return "八颗心。老陈说，你外婆在的时候，他也这样陪过她看潮。现在该你了。";
      case NpcId::Zhen: return "八颗心。阿珍说，她的餐厅，你随时可以来。就像你外婆一样。";
      case NpcId::Lin: return "八颗心。小林说，他会留在镇上。因为这片滩涂，还有很多秘密。";
      case NpcId::Qiang: return "八颗心。阿强说，船造好了。龙骨是你外婆的，船身是他的，现在是你的。";
      case NpcId::Po: return "八颗心。阿婆说，你外婆留下的，不只是铺子，还有这片滩涂的记忆。";
      case NpcId::Fu: return "八颗心。阿福说，地里的菜，海里的货，都是一样的。都是活着的证明。";
      case NpcId::Mei: return "八颗心。阿梅说，她想一直开着诊所。因为这里需要她，就像需要你一样。";
      case NpcId::Yun: return "八颗心。小云说，书店会一直开着。因为这是你外婆的愿望。";
      case NpcId::Shan: return "八颗心。阿山说，他在矿下找到了一条暗河。那里的水，流向大海。";
      case NpcId::He: return "八颗心。阿禾说，她会一直种地。因为这片土地，和潮水一样，值得守护。";
      case NpcId::Tao: return "八颗心。阿桃说，她学会了造船。第一条船，她想送给你。";
      case NpcId::Painter: return "八颗心。画家说，她决定留下来。因为这片海，她还没画完。";
      case NpcId::Zhou: return "小周说：“我以前总怕信送得太慢。后来才明白，能让人知道还有人惦记，就已经很要紧。”";
      case NpcId::Ji: return "阿吉说：“有时整晚都没船，我也会把灯照常点好。没人经过的那一晚，也值得平安。”";
      case NpcId::Hai: return "阿海说：“以前我只想着多跑一趟。遇过一次坏天气后，我学会把回程也算进今天。”";
      default: return "八颗心。灯会的红线，就是为这一刻留的。";
    }
  }

  // 10心事件
  if (hearts == 10) {
    switch (id) {
      case NpcId::Chen: return "十颗心。老陈说，潮涨潮落，人都还在。你外婆走了，但你回来了。";
      case NpcId::Zhen: return "十颗心。阿珍说，她的餐厅，你的铺子，都是镇上的灯。不能灭。";
      case NpcId::Lin: return "十颗心。小林说，他会留在这里。因为这片滩涂，就是他的论文，也是他的家。";
      case NpcId::Qiang: return "十颗心。阿强说，他这辈子造过很多船，但你的这条，他最满意。";
      case NpcId::Po: return "十颗心。阿婆说，你外婆走的时候，她说过，铺子会有人回来的。现在，你回来了。";
      case NpcId::Fu: return "十颗心。阿福说，他这辈子种地，你外婆这辈子赶海，都是一样的。都是守着这片地方。";
      case NpcId::Mei: return "十颗心。阿梅说，她会一直在镇上。因为这里需要医生，也需要朋友。";
      case NpcId::Yun: return "十颗心。小云说，书店不关。因为这是镇上唯一的灯塔，在陆地上的那种。";
      case NpcId::Shan: return "十颗心。阿山说，他在矿下找到了一条路，通向海。他说，所有的路，最后都通向海。";
      case NpcId::He: return "十颗心。阿禾说，她会一直种地。因为这片土地，和你外婆一样，值得守护一辈子。";
      case NpcId::Tao: return "十颗心。阿桃说，她学会了造船，也学会了留下。因为这里，就是家。";
      case NpcId::Painter: return "十颗心。画家说，她不走了。因为这片海，她一辈子也画不完。";
      case NpcId::Zhou: return "小周笑了笑：“哪天你想给远处的人写信，慢慢写。我会认真看清地址。”";
      case NpcId::Ji: return "阿吉看着你：“你要出门就按自己的打算去。天晚了，记得给自己留回来的时间。”";
      case NpcId::Hai: return "阿海笑道：“各人出门都有各人的打算。风不合适，我们就留到下一趟。”";
      default: return "十颗。潮涨潮落，人都还在。";
    }
  }

  // 12心事件（结婚后）
  if (hearts >= 12) {
    switch (id) {
      case NpcId::Chen: return "十二颗心。老陈说，灯还亮着，话反而少了。但他每天都来看你们。";
      case NpcId::Zhen: return "十二颗心。阿珍说，你们的婚宴，她包了。因为你外婆当年也这样说过。";
      case NpcId::Lin: return "十二颗心。小林说，他的论文，你们一起写。因为这片滩涂，是你们的。";
      case NpcId::Qiang: return "十二颗心。阿强说，他会造更多船。因为你们的孩子，也需要船。";
      case NpcId::Po: return "十二颗心。阿婆说，你外婆在天上看着，她会笑的。";
      case NpcId::Fu: return "十二颗心。阿福说，他的菜，你们的海货，镇上的灯，都还亮着。";
      case NpcId::Mei: return "十二颗心。阿梅说，诊所会一直开着。因为你们，镇上又多了一个家。";
      case NpcId::Yun: return "十二颗心。小云说，书店会一直开着。因为你们的孩子，也需要书。";
      case NpcId::Shan: return "十二颗心。阿山说，矿下的暗河，他想带你们一起去看。那里很安静。";
      case NpcId::He: return "十二颗心。阿禾说，她的田，你们的海，都是这片土地的一部分。会一直在。";
      case NpcId::Tao: return "十二颗心。阿桃说，她会一直造船。因为你们的家，需要更多的船。";
      case NpcId::Painter: return "十二颗心。画家说，她最好的画，是你们的婚礼。她会一直留着。";
      case NpcId::Zhou: return "小周说：“门口有风，信可以先放在屋里。等我们都闲下来，再一起回。”";
      case NpcId::Ji: return "阿吉说：“今晚该我照看灯，回来的时候会轻一点，免得吵醒你。”";
      case NpcId::Hai: return "阿海说：“今天做什么都行。出门前说一声，晚点回来也有个照应。”";
      default: return "十二颗。灯还亮着，话反而少了。";
    }
  }

  return "心事还在路上。";
}

const char* IntroLetter() {
  return "孩子：\n\n钥匙在抽屉第二层。铺子的门有点沉，侧着肩推。\n\n滩涂荒了两年，别着急。先跟潮水熟起来。\n\n把这片滩涂照顾好，它会回报你的。\n\n外婆";
}

const char* TitlePoem() {
  return "没有宏大目标，也没有要拯救的世界。\n就是把这片地方慢慢打理好。";
}

void AllContentStrings(std::vector<const char*>& out) {
  for (int i = 0; i <= int(MobKind::Dragon); ++i) out.push_back(MobName(static_cast<MobKind>(i)));
  for (int i = 0; i < kMineStoryCount; ++i) { out.push_back(MineStoryTitle(i)); out.push_back(MineStoryText(i)); }
  auto add = [&](const char* s) {
    if (s && *s) out.push_back(s);
  };
  add("潮间带");
  add("继续");
  add("新的一天");
  add("读档");
  add("存档");
  add("离开");
  add("打开手账");
  add("背包");
  add("烹饪");
  add("睡觉");
  add("睡到天亮");
  add("睡到下次退潮");
  add("交谈");
  add("赠送");
  add("翻开");
  add("放回去");
  add("挖掘");
  add("收获");
  add("种植");
  add("刷附着物");
  add("查看笼子");
  add("拾起");
  add("看海");
  add("上船");
  add("下船");
  add("开门");
  add("出售");
  add("零钱");
  add("环保");
  add("涨潮");
  add("退潮");
  add("满潮");
  add("干潮");
  add("滩涂");
  add("渔具铺");
  add("第一年");
  add("第");
  add("年");
  add("日");
  add("时");
  add("清晨 上午 正午 午后 傍晚 夜里 深夜");
  add("晴阴雨大风台风春夏秋冬");
  add("子丑寅卯辰巳午未申酉戌亥");
  add(IntroLetter());
  add(TitlePoem());
  add("把这片滩涂照顾好，它会回报你的。");
  add("该回家了。手脚沉了。");
  add("石头没放回去。潮水会记住。");
  add("燕子飞得低。");
  add("老陈今天没来钓鱼。");
  add("沙滩上多了些东西。");
  add("雨停了，沙地在冒泡。");
  add("海藻长高了一截。");
  add("铺子里来人了。");
  add("第二年来了。滩涂比去年热闹一些。");
  add("学会了赶海的基本功。");
  add("镇上的人，都认得了。");
  add("手账里的味道，做出来了。");
  add("冬日的铺子，又开始聚人。");
  add("受伤的海鸟在后仓养着。");
  add("它飞走了。也许还会回来。");
  add("需要退潮才能下滩。");
  add("没有小船，深水去不了。");
  add("阿珍摇头：不新鲜。");
  add("关系还不够。阿强不接这种活。");
  add("E 互动   J 手账   Tab 背包   C 烹饪   Esc 暂停   F2 两人");
  add("WASD 走动   在堤坝上看海，时间会走得慢而清楚。");
  add(ShopRect().name);
  add(HomeRect().name);
  add(RestaurantRect().name);
  add(BoatyardRect().name);
  add(LabRect().name);
  add(DikeSit().name);
  add(ShellBed().name);
  add(StovePlace().name);
  add(BedPlace().name);
  add(JournalPlace().name);
  add(StrangePlantSpot().name);
  add("灶台 竹筐 暂停 小屋 阿珍餐厅 船坞 花畦 礁石 气泡 延绳 摆摊 种下 清理 看看 放下");
  add("空蛤蜊床 空牡蛎架 空海藻绳 空蟹笼 坏掉的架子 成熟了 还在长 受伤的海鸟 小船 养着的海鸟");
  add("捡回的瓶子 滩涂生机 不太新鲜 睡一会儿 走进铺子 从上次醒来 收起信 回去 记下今天");
  add("没有失败。只有做得好，和更好。上下选择 还没到这一页 手账会慢慢展开");
  add("四下无人 回来了 记下了 没能写下来 天亮了 包里没有合适的礼物 醒来时潮水正在往外走");
  add("Enter 走进铺子 从上次醒来 睡到天亮 睡到下次退潮 卖给阿珍 在铺子换物资 合上");
  add("钥匙还是热的。铺子的门，侧着肩就能推开。门开了。有人路过会进来。");
  add("需要蛤苗 赶海时能捡到 埋下去 等三天 挂上了 每周记得刷一次 绳子沉下去了 看天吃饭");
  add("清干净了 还可以再用 附着物刷掉了 牡蛎松了一口气 空的 深水桩就是这样 还在长 大约");
  add("沙地 挖一挖 沙是松的，底下没有。坛子见底了。壶还温着。");
  add("潮水把别处的东西送到堤边。");
  add("没力气了。力气用尽了。回去睡一觉。告示板 力气 成亲 锄好了 种下了 浇过了");
  add("接下了 交差了 心还不够 还缺一根红线 家里已经有人了 红线 青菜籽 甜瓜籽 芋头种 萝卜籽");
  add("送货 收集 传话 进行中 未接 已完成 睡一觉，力气会回来。报酬");
  add(QuestBoardPlace().name);
  add(ShippingBinPlace().name);
  add(FestivalStallPlace().name);
  add(BoatDock().name);
  add(MineEntrance().name);
  add(CoopRect().name);
  add(BarnRect().name);
  add(SmithRect().name);
  add(CarpenterRect().name);
  add(SaloonRect().name);
  add(HallRect().name);
  add(MuseumRect().name);
  add(InteriorMuseum().name);
  add(InteriorMuseumMineral().name);
  add(GreenhouseRect().name);
  add(HutchRect().name);
  add("进屋 出门 出货箱 存入 灯笼摊 秋汛 灯会 快捷栏 柜台 门 潮窟 鸡舍 牲口棚 铁匠 公所");
  add("潮沫棚 酱窖 潮花 定情 专精 心事");
  add("睡一觉，力气会回来。出货箱结了账。灯会的摊子。红线也在这里。今晚灯是给海看的。");
  add(FishSpotPlace().name);
  add(FishPondPlace().name);
  add("不太新鲜 生机 瓶子 力气 气血 农事 开石 拾荒 讨海 防身");
  for (const auto& it : kItems) add(it.name), add(it.desc);
  for (int i = 0, n = (int)(sizeof(kRecipes) / sizeof(kRecipes[0])); i < n; ++i)
    add(kRecipes[i].name), add(kRecipes[i].desc);
  for (int i = 0, n = (int)(sizeof(kCraft) / sizeof(kCraft[0])); i < n; ++i)
    add(kCraft[i].name), add(kCraft[i].desc);
  int jn = 0;
  const JournalPage* jp = JournalPages(&jn);
  for (int i = 0; i < jn; ++i) add(jp[i].title), add(jp[i].body);
  for (int i = 0; i < kLostBookN; ++i)
    add(LostBookReadingTitle(i)), add(LostBookReadingText(i));
  for (int i = 0; i < kSecretNoteN; ++i) {
    add(SecretNoteReadingTitle(i));
    add(SecretNoteReadingText(i));
    add(SecretNoteReadingObservation(i));
  }
  for (int i = 0; i < (int)NpcId::COUNT; ++i) {
    add(NpcName(static_cast<NpcId>(i)));
    add(NpcRole(static_cast<NpcId>(i)));
  }
  Clock dummy;
  DayForecast f;
  for (int i = 0; i < (int)NpcId::COUNT; ++i) {
    auto lines = TalkLines(static_cast<NpcId>(i), dummy, f, 50, ~0ull, false, ItemId::None);
    for (auto& ln : lines) add(ln.text);
    auto g = TalkLines(static_cast<NpcId>(i), dummy, f, 50, ~0ull, true, PreferredGift(static_cast<NpcId>(i)));
    for (auto& ln : g) add(ln.text);
  }
  add(DawnOmenText(f));
  add(WeatherName(Weather::Clear));
  for (int s = 0; s < (int)SkillId::COUNT; ++s) {
    const auto id = static_cast<SkillId>(s);
    add(ProfessionName(id, false, 1));
    add(ProfessionName(id, false, 2));
    add(ProfessionName(id, true, 1));
    add(ProfessionName(id, true, 2));
  }
  add(HeartEventText(NpcId::Chen, 2));
  add(HeartEventText(NpcId::Zhen, 4));
  add(HeartEventText(NpcId::Qiang, 6));
  add(HeartEventText(NpcId::Lin, 8));
  add(HeartEventText(NpcId::Chen, 10));
  add(TidePhaseName(TidePhase::Rising));
  add(TidePhaseName(TidePhase::High));
  add(TidePhaseName(TidePhase::Falling));
  add(TidePhaseName(TidePhase::Low));
  add(TideHint(TideInfo{}));
  add("潮汐预告");
  add("全自动 寻路 走过去 赶海 挖沙 看海 卖货 回家 睡觉 出门 老陈 手动了 走不过去");
}

}  // namespace tide
