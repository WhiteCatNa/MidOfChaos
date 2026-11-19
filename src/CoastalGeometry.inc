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
  // The market lane follows one edge of the public space. The dike-side
  // service lane leaves the village street before the saloon and rejoins beyond the board.
  g.roads={
    {"main_street",{{94,250},{109,247},{121,243},{136,241},{152,245},{168,249},
      {184,253},{202,252},{214,246},{220,243},{226,242},{230,245},{234,251},{234,263}},8},
    {"market_approach",{{234,263},{238,273},{247,282},{259,286},{265,284}},7},
    {"market_lane",{{265,284},{277,283},{286,277},{293,267},{298,258},{304,252}},6},
    {"saloon_front_link",{{265,284},{265,276}},4},
    {"civic_street",{{304,252},{314,251},{321,245},{325,237},{328,232},{340,227},
      {353,225},{368,225},{383,227},{397,230},{412,231},{425,230},{430,230},
      {435,232},{439,239},{440,251},{439,265},{439,278}},6},
    {"hall_board_link",{{328,232},{324,228},{320,222}},4},
    {"smith_front_link",{{435,232},{435,228}},4},
    {"museum_front_link",{{321,245},{323,255},{329,265},{338,274},
      {348,279},{358,280},{365,276}},4},
    {"dike_service_lane",{{226,242},{234,237},{239,231},{242,220},{246,211},
      {254,205},{267,202},{281,202},{290,207},{295,215},{298,223},{308,229},
      {318,231},{328,232}},4},
    {"lake_access",{{277,283},{283,291},{289,301},{294,313},{292,328}},4},
    {"home_front_link",{{94,250},{82,248},{72,246},{65,243},{62,239},{60,235}},5},
    {"chen_home_lane",{{94,250},{92,242},{92,234},{96,226},{102,220}},3},
    {"farm_gate_link",{{72,246},{63,247},{54,251},{47,259}},4},
    {"western_daily_loop",{{94,250},{96,265},{96,276},{97,290},{96,305},
      {100,316},{109,323},{122,326},{136,324},{141,318},{140,310}},5},
    {"greenhouse_link",{{100,316},{94,322},{82,327},{67,329},{51,333},{37,334},{28,330}},4},
    {"coop_front_link",{{97,290},{105,291},{112,286}},4},
    {"sea_boardwalk",{{109,247},{111,232},{107,218},{104,202},{104,180},
      {104,156},{104,132},{104,108},{104,84}},8},
    {"harbor_work_yard",{{111,232},{117,223},{126,217},{135,215},{144,214}},8},
    {"boatyard_street_link",{{144,214},{151,220},{156,228},{156,237},{152,245}},5},
    {"shop_front_link",{{202,252},{207,247},{210,240}},4},
    {"river_access",{{226,242},{229,237},{230,228},{229,214},{230,196},{230,180}},5},
    {"carpenter_front_link",{{439,278},{436,289},{432,300},{423,304},{410,300}},4},
    {"south_lane",{{423,304},{408,311},{390,318},{370,323},{348,322},{330,320}},4},
    {"joja_front_link",{{439,278},{451,282},{461,282},{475,280},{487,286},{501,292},
      {516,286},{525,278}},6},
    {"mine_service_yard",{{525,278},{532,273},{541,273}},8},
    {"minecart_service_link",{{532,273},{532,260}},4},
    {"east_mountain",{{541,273},{550,279},{558,286},{574,292},{588,298},{600,295},{612,286}},5},
    {"quarry_link",{{574,292},{580,301},{582,310},{586,322}},3}};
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
