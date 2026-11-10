#include "World.hpp"
#include <climits>
#include <filesystem>
#include <iostream>
using namespace tide;
int main(int argc,char** argv){if(argc!=2)return 2;std::filesystem::create_directories(argv[1]);
 for(int mode=0;mode<7;++mode){World w;w.Init(20261106);w.AdvanceTo(600,4);w.player=TravelCartPlace().pos;
  if(mode==1)++w.clock.day;
  if(mode==2)w.money=39;
  if(mode==3)for(auto& s:w.inv)s={ItemId::Wood,1,w.AbsDay(),0};
  // An active cast must be a real recoverable fishing session, not a bare
  // fishGameId at the cart: the v1 loader correctly cancels that old fixture.
  if(mode==4){w.player=FishSpotPlace().pos;if(!w.TryBeginFishing(0).ok){std::cerr<<"cannot begin busy fixture\n";return 5;}}
  if(mode==5)w.player={160,236};
  if(mode==6){for(auto& s:w.inv)s={ItemId::Wood,1,w.AbsDay(),0};w.inv[0]={ItemId::HookBarbed,4,w.AbsDay(),0};}
  auto path=(std::filesystem::path(argv[1])/("supply-"+std::to_string(mode)+".txt")).string();if(!w.Save(path))return 3;World read;read.Init(1);if(!read.Load(path)){std::cerr<<"fixture load failed "<<mode<<"\n";return 4;}
 }
 std::cout<<"SUPPLY_FIXTURES count=7 save_load_valid=1\n";
}
