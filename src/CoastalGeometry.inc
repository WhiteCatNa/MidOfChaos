  g.playerSpawn={60,248}; g.farmOrigin={24,262};
  g.initialTrees={{{32,238},{180,300},{224,316},{240,316}}};
  g.dockLand={104,84}; g.dockWater={104,64};
  g.landmarks.push_back({"chen_home",Scene::Overworld,{102,220},0,{0,1}});
  g.landmarks.push_back({"shan_mine_work",Scene::Overworld,{534,280},0,{0,1}});
  Move(g,"home",{60,235}); Move(g,"dock",g.dockLand);
  Move(g,"shipping",{94,250}); Move(g,"coop",{112,286}); Move(g,"barn",{140,310});
  Move(g,"pond",{168,268}); Move(g,"shop",{210,240});
  Move(g,"restaurant",{248,295}); Move(g,"saloon",{248,295});
  Move(g,"board",{304,252}); Move(g,"hall",{323,222});
  Move(g,"museum",{402,234}); Move(g,"lab",{402,234});
  Move(g,"smith",{481,233}); Move(g,"carpenter",{410,300});
  // The work station and the shed visual foot are separate semantic anchors.
  g.landmarks.push_back({"boatyard_shed",Scene::Overworld,{154,190},0,{0,1}});
  Move(g,"boatyard",{144,214}); Move(g,"joja",{479,282});
  Move(g,"minecart",{532,260}); Move(g,"mine",{558,286}); Move(g,"bus",{612,286});
  Move(g,"greenhouse",{28,330}); Move(g,"dike_sit",{286,194});
  Move(g,"shell_bed",{492,144}); Move(g,"festival",{250,214});
  Move(g,"shrine",{36,222}); Move(g,"movie",{340,310}); Move(g,"sewer",{338,338});
  // Near the south boundary, leave these rooms toward the open east side.
  for(auto& p:g.landmarks)if(p.id=="sewer"||p.id=="movie")p.exitNormal={1,0};
  Move(g,"wizard",{610,218}); Move(g,"quarry",{586,322});
  Move(g,"island",{52,202}); Move(g,"elder",{152,198});
  Move(g,"cart",{363,217}); Move(g,"horse",{204,286}); Move(g,"hutch",{190,310});
  Move(g,"scarecrow",{20,262}); Move(g,"strange_plant",{184,200}); Move(g,"bird",{78,250});
  Move(g,"outdoor_stove",{78,248}); Move(g,"outdoor_bed",{52,248});
  Move(g,"outdoor_journal",{190,250});
  Move(g,"hive",{120,334}); Move(g,"tapper",{176,308});
  Move(g,"keg",{184,334}); Move(g,"jar",{200,334});
  Move(g,"mushroom_box",{216,334}); Move(g,"recycle",{232,334});
  // The quay is a working surface. Away from it the street follows the
  // head of the inlet, then splits around the inn and the garden square.
  // Every branch shares a node with its parent, including the farm gate.
  g.roads={
    {"main_street",{{94,250},{104,250},{144,250},{165,246},{184,247},{210,249},{218,247},{229,240}},8},
    {"sea_boardwalk",{{104,250},{104,220},{104,214},{104,180},{104,132},{104,84}},8},
    {"chen_home_lane",{{104,220},{102,220}},4},
    {"harbor_work_yard",{{104,214},{144,214}},8},
    {"boatyard_street_link",{{144,214},{144,250}},6},
    {"shop_front_link",{{210,249},{210,240}},5},
    {"river_access",{{229,240},{229,224},{229,180}},5},
    {"market_rise",{{229,240},{246,233},{263,229},{280,231},{295,241},{304,252}},7},
    {"market_approach",{{218,247},{219,255},{217,273},{219,285},{225,295}},6},
    {"market_south",{{225,295},{235,301},{248,303},{263,304},{277,301},{289,295}},7},
    {"saloon_front_link",{{248,303},{248,295}},5},
    {"market_lane",{{289,295},{289,285},{292,274},{304,252}},7},
    {"lake_access",{{289,295},{293,309},{292,328}},4},
    {"dike_service_lane",{{246,233},{250,214},{260,205},{274,202},{286,204},{293,212},{294,224},{295,241}},4},

    // The board is on the public side of the hall. The Friday cart
    // approaches from the seawall. A second footpath goes to the cinema.
    {"civic_connector",{{304,252},{313,242},{323,235}},7},
    {"hall_board_link",{{323,235},{323,222}},5},
    {"civic_street",{{323,235},{337,237},{351,245},{367,249},{386,247},{402,244},{418,244},{430,249}},7},
    {"cart_lane",{{351,245},{359,232},{363,217}},4},
    {"market_museum_connector",{{292,274},{307,267},{328,260},{341,254},{351,245}},6},
    {"museum_door_link",{{402,244},{402,234}},5},
    {"movie_lane",{{289,295},{301,311},{316,319},{340,320},{356,318},{374,312},{394,310},{410,310}},5},
    {"movie_door_link",{{340,320},{340,310}},5},
    {"garden_walk",{{386,247},{379,260},{378,277},{381,296},{374,312}},4},

    // The foundry shares the ore siding. Haulers reach the carpenter or
    // the store from either side without cutting across the market square.
    {"foundry_lane",{{430,249},{447,251},{464,247},{481,245},{500,246},{518,251},{532,260}},6},
    {"smith_front_link",{{481,245},{481,233}},5},
    {"east_avenue",{{430,249},{439,261},{444,277},{442,292},{431,303}},6},
    {"carpenter_lane",{{431,303},{421,309},{410,310}},5},
    {"carpenter_front_link",{{410,310},{410,300}},5},
    {"joja_front_link",{{442,292},{455,294},{479,293},{496,294},{514,291},{532,284}},6},
    {"joja_door_link",{{479,293},{479,282}},5},
    {"mine_service_yard",{{532,284},{534,273}},8},
    {"minecart_service_link",{{534,273},{532,260}},5},
    {"east_mountain",{{532,284},{546,286},{558,286},{575,290},{586,291},{600,289},{612,286}},6},
    {"quarry_link",{{586,291},{589,303},{586,322}},4},
    {"upper_lane",{{518,251},{531,241},{546,238},{562,241},{580,251},{595,252},{608,245},{612,232},{610,218}},4},
    {"cliff_steps",{{595,252},{585,263},{582,277},{586,291}},4},
    {"back_lane",{{374,312},{375,328},{381,341},{394,345},{407,344},{421,339},{435,340},{449,344},{462,341},{474,332},{481,317},{479,293}},4},

    // A dirt lane serves both sheds from outside the planted field.
    {"home_front_link",{{94,250},{82,251},{68,248},{60,246},{56,246}},5},
    {"home_door_link",{{60,246},{60,235}},5},
    {"farm_gate_link",{{56,246},{55,253},{56,259}},4},
    {"western_daily_loop",{{94,250},{96,260},{93,275},{94,286},{96,294},{100,306},{99,313},{91,321}},5},
    {"coop_front_link",{{96,294},{104,295},{112,293}},4},
    {"coop_door_link",{{112,293},{112,286}},4},
    {"barn_front_link",{{99,313},{114,316},{126,320},{140,319}},5},
    {"barn_door_link",{{140,319},{140,310}},4},
    {"pond_lane",{{165,246},{155,256},{152,269},{156,279},{165,284},{180,282},{199,275},{217,273}},4},
    {"greenhouse_link",{{91,321},{80,329},{63,333},{42,331},{28,332}},4}};
  // Ocean is bounded by the live per-x tide line in addition to this catalogue polygon.
  // A walk surface never changes the underlying water body or the typhoon restriction.
  g.waterBodies={
    {"ocean",FishSpotKind::Ocean,{{0,0},{640,0},{640,184},{0,184}}},
    {"river",FishSpotKind::River,{{238,0},{250,0},{250,96},{248,180},{236,200},{238,220},{230,224},{226,200},{236,180},{238,96}}},
    {"lake",FishSpotKind::Lake,{{272,312},{284,312},{288,320},{288,338},{282,344},{272,340},{268,328}}}};
  g.walkSurfaces={
    {"sea_pier",{{98,80},{110,80},{110,204},{98,204}},true},
    {"river_approach",{{224,176},{234,176},{234,228},{224,228}},true}};
  auto extraBase=[&](const char* id,float half,float depth){
    g.buildingBases.push_back({id,Required(g,id).pos,-half,half,-depth,-3});};
  extraBase("boatyard",30,10);
  extraBase("hall",20,12); extraBase("movie",20,12); extraBase("carpenter",16,12);
  extraBase("joja",20,12); extraBase("greenhouse",12,12); extraBase("hutch",11,10);
  for(auto& b:g.buildingBases)
    b.pos=Required(g,b.id=="boatyard"?"boatyard_shed":b.id).pos;
  // Private yards face the footpaths. These walls have no public room
  // transition, and never appear in the list of actionable doors.
  g.buildingBases.push_back({"book_court",{397,339},-14,14,-10,-3});
  g.buildingBases.push_back({"herb_court",{449,336},-16,16,-10,-3});
  g.buildingBases.push_back({"miner_court",{549,230},-15,15,-11,-3});
  g.buildingBases.push_back({"sail_court",{586,242},-14,14,-11,-3});
  g.npcAnchors={{"chen_dike",NpcId::Chen,{270,194},24,{128,204}},
    {"lin_flats",NpcId::Lin,{156,136},32,{300,130}},
    {"qiang_boatyard",NpcId::Qiang,{144,214},24,{340,228}},
    {"zhen_day",NpcId::Zhen,{279,286},24,{248,220}},
    {"zhen_evening",NpcId::Zhen,{260,306},24,{248,236}},
    {"po_market",NpcId::Po,{182,246},16,{160,216}},
    {"lin_lab",NpcId::Lin,{390,242},16,{424,228}},
    {"zhou_route",NpcId::Zhou,{303,296},16,{120,268}},
    {"mei_herbs",NpcId::Mei,{448,345},14,{360,268}},
    {"mei_walk",NpcId::Mei,{286,273},14,{216,216}},
    {"yun_books",NpcId::Yun,{401,345},14,{440,268}},
    {"mayor_hall",NpcId::Mayor,{316,236},16,{200,216}},
    {"teacher_hall",NpcId::Teacher,{336,235},16,{280,268}},
    {"fu_market",NpcId::Fu,{288,276},14,{200,260}},
    {"inn_tables",NpcId::Inn,{233,302},14,{262,220}},
    {"smith_work",NpcId::SmithNpc,{469,241},14,{420,260}},
    {"tao_boat",NpcId::Tao,{160,214},12,{354,228}},
    {"cart_keeper",NpcId::Cart,{364,232},12,{564,280}},
    {"kid_school",NpcId::Kid,{297,300},12,{292,268}},
    {"summer_easel",NpcId::Painter,{390,258},12,{500,204}},
    {"summer_room",NpcId::Painter,{233,304},12,{},true},
    {"he_morning",NpcId::He,{91,274},12,{500,250}},
    {"he_afternoon",NpcId::He,{188,284},12,{520,240}},
    {"jun_hall",NpcId::Jun,{336,248},12,{200,300}},
    {"jun_night",NpcId::Jun,{312,264},12,{180,288}},
    {"joja_clerk",NpcId::JojaClerk,{466,291},12,{360,300}},
    {"xian_tower",NpcId::Xian,{607,231},12,{560,208}},
    {"xian_walk",NpcId::Xian,{527,221},12,{516,204}},
    // Private front steps are distinct from public work stations.
    {"zhen_home",NpcId::Zhen,{260,306},12,{},true},
    {"lin_home",NpcId::Lin,{414,241},12,{},true},
    {"qiang_home",NpcId::Qiang,{144,210},12,{},true},
    {"po_home",NpcId::Po,{85,220},12,{},true},
    {"fu_home",NpcId::Fu,{164,296},12,{},true},
    {"zhou_home",NpcId::Zhou,{218,266},12,{},true},
    {"teacher_home",NpcId::Teacher,{424,342},12,{},true},
    {"mayor_home",NpcId::Mayor,{347,235},12,{},true},
    {"ji_home",NpcId::Ji,{152,210},12,{},true},
    {"hai_home",NpcId::Hai,{360,195},12,{},true},
    {"mei_home",NpcId::Mei,{468,341},12,{},true},
    {"yun_home",NpcId::Yun,{382,344},12,{},true},
    {"shan_home",NpcId::Shan,{549,237},12,{},true},
    {"he_home",NpcId::He,{172,286},12,{},true},
    {"tao_home",NpcId::Tao,{423,307},12,{},true},
    {"jun_home",NpcId::Jun,{487,294},12,{},true},
    {"xian_home",NpcId::Xian,{586,250},12,{},true},
    {"clerk_home",NpcId::JojaClerk,{501,292},12,{},true},
    {"kid_home",NpcId::Kid,{386,316},12,{},true},
    {"smith_home",NpcId::SmithNpc,{493,242},12,{},true},
    {"inn_home",NpcId::Inn,{222,306},12,{},true}};
  g.fishingSites[0].standing={104,150}; g.fishingSites[0].cast={104,64};
  g.fishingSites[1].standing={230,180}; g.fishingSites[1].cast={242,180};
  g.fishingSites[2].standing={292,328}; g.fishingSites[2].cast={280,328};
  // Tidal habitats retain their original domain, phase and state; never move them
  // using player walkability. Player-owned land objects are migrated separately.
  g.resourceRegions.back()={"production",{16,248,240,348}};
