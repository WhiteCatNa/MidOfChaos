  g.playerSpawn={60,248}; g.farmOrigin={24,262};
  g.initialTrees={{{32,238},{180,300},{224,316},{240,316}}};
  g.dockLand={104,84}; g.dockWater={104,64};
  g.landmarks.push_back({"chen_home",Scene::Overworld,{102,220},0,{0,1}});
  g.landmarks.push_back({"shan_mine_work",Scene::Overworld,{534,280},0,{0,1}});
  Move(g,"home",{60,235}); Move(g,"dock",g.dockLand);
  Move(g,"shipping",{94,250}); Move(g,"coop",{112,286}); Move(g,"barn",{140,310});
  Move(g,"pond",{168,268}); Move(g,"shop",{210,240});
  Move(g,"restaurant",{265,276}); Move(g,"saloon",{265,276});
  Move(g,"board",{304,252}); Move(g,"hall",{320,222});
  Move(g,"museum",{365,276}); Move(g,"lab",{365,276});
  Move(g,"smith",{435,228}); Move(g,"carpenter",{410,300});
  // The work station and the shed visual foot are separate semantic anchors.
  g.landmarks.push_back({"boatyard_shed",Scene::Overworld,{154,190},0,{0,1}});
  Move(g,"boatyard",{144,214}); Move(g,"joja",{475,280});
  Move(g,"minecart",{532,260}); Move(g,"mine",{558,286}); Move(g,"bus",{612,286});
  Move(g,"greenhouse",{28,330}); Move(g,"dike_sit",{286,194});
  Move(g,"shell_bed",{492,144}); Move(g,"festival",{250,214});
  Move(g,"shrine",{36,222}); Move(g,"movie",{330,320}); Move(g,"sewer",{338,338});
  // Near the south boundary, leave these rooms toward the open east side.
  for(auto& p:g.landmarks)if(p.id=="sewer"||p.id=="movie")p.exitNormal={1,0};
  Move(g,"wizard",{610,218}); Move(g,"quarry",{586,322});
  Move(g,"island",{52,202}); Move(g,"elder",{152,198});
  Move(g,"cart",{372,210}); Move(g,"horse",{204,286}); Move(g,"hutch",{190,310});
  Move(g,"scarecrow",{20,262}); Move(g,"strange_plant",{184,200}); Move(g,"bird",{78,250});
  Move(g,"outdoor_stove",{78,248}); Move(g,"outdoor_bed",{52,248});
  Move(g,"outdoor_journal",{190,250});
  Move(g,"hive",{120,334}); Move(g,"tapper",{176,308});
  Move(g,"keg",{184,334}); Move(g,"jar",{200,334});
  Move(g,"mushroom_box",{216,334}); Move(g,"recycle",{232,334});
  // Structured 5-zone coastal town plan: crisp village boulevards, straight
  // quay & market plazas, farmstead service lanes, and mountain ore tracks.
  g.roads={
    {"main_street",{{94,250},{104,250},{144,250},{210,250},{229,250},{240,250}},8},
    {"sea_boardwalk",{{104,250},{104,220},{104,214},{104,180},{104,132},{104,84}},8},
    {"chen_home_lane",{{104,220},{102,220}},4},
    {"harbor_work_yard",{{104,214},{144,214}},8},
    {"boatyard_street_link",{{144,214},{144,250}},6},
    {"shop_front_link",{{210,250},{210,240}},5},
    {"river_access",{{229,250},{229,224},{229,180}},5},
    {"market_approach",{{240,250},{240,286}},8},
    {"market_south",{{240,286},{265,286},{296,286}},8},
    {"saloon_front_link",{{265,286},{265,276}},5},
    {"market_lane",{{265,286},{286,286},{296,274},{304,262},{304,252}},7},
    {"lake_access",{{286,286},{292,306},{292,328}},4},
    {"dike_service_lane",{{240,250},{244,230},{250,212},{260,204},{286,204},{294,214},{294,236},{304,252}},5},
    {"civic_connector",{{304,252},{312,244},{320,236}},7},
    {"civic_street",{{320,236},{365,236},{435,236}},7},
    {"hall_board_link",{{320,236},{320,222}},4},
    {"smith_front_link",{{435,236},{435,228}},4},
    {"east_avenue",{{435,236},{438,260},{438,282},{438,284}},7},
    {"market_museum_connector",{{296,286},{296,282}},6},
    {"museum_front_link",{{296,282},{365,282},{438,282}},6},
    {"museum_door_link",{{365,282},{365,276}},4},
    {"carpenter_front_link",{{438,284},{438,302}},5},
    {"carpenter_lane",{{438,302},{410,302}},4},
    {"south_lane",{{410,302},{410,324}},5},
    {"movie_lane",{{410,324},{330,324}},5},
    {"movie_door_link",{{330,324},{330,320}},4},
    {"home_front_link",{{94,250},{60,250},{56,250}},5},
    {"home_door_link",{{60,250},{60,235}},5},
    {"farm_gate_link",{{56,250},{56,259}},4},
    {"western_daily_loop",{{94,250},{94,290},{94,324}},5},
    {"coop_front_link",{{94,290},{112,290}},4},
    {"coop_door_link",{{112,290},{112,286}},4},
    {"barn_front_link",{{94,324},{140,324}},5},
    {"barn_door_link",{{140,324},{140,310}},4},
    {"greenhouse_link",{{94,324},{84,332},{28,332}},4},
    {"joja_front_link",{{438,284},{475,284},{532,284}},7},
    {"joja_door_link",{{475,284},{475,280}},4},
    {"mine_service_yard",{{532,284},{532,274}},8},
    {"minecart_service_link",{{532,274},{532,260}},5},
    {"east_mountain",{{532,284},{558,286},{586,286},{612,286}},6},
    {"quarry_link",{{586,286},{586,322}},4}};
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
  g.npcAnchors={{"chen_dike",NpcId::Chen,{270,194},24},
    {"lin_flats",NpcId::Lin,{156,136},32},
    {"qiang_boatyard",NpcId::Qiang,{144,214},24},
    {"zhen_day",NpcId::Zhen,{265,286},24},
    {"zhen_evening",NpcId::Zhen,{285,292},24}};
  g.fishingSites[0].standing={104,150}; g.fishingSites[0].cast={104,64};
  g.fishingSites[1].standing={230,180}; g.fishingSites[1].cast={242,180};
  g.fishingSites[2].standing={292,328}; g.fishingSites[2].cast={280,328};
  // Tidal habitats retain their original domain, phase and state; never move them
  // using player walkability. Player-owned land objects are migrated separately.
  g.resourceRegions.back()={"production",{16,248,240,348}};
