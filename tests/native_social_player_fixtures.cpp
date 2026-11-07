#include "World.hpp"
#include <climits>
#include <filesystem>
#include <string>
using namespace tide;
int main(int argc,char** argv){if(argc!=2)return 1;std::filesystem::create_directories(argv[1]);
 auto save=[&](World& w,const std::string& name){return w.Save((std::filesystem::path(argv[1])/(name+".txt")).string());};
 for(int id:{6,10,11})for(int h:{3,4,11,12}){World w;w.Init(20261106);w.AdvanceTo(600,0);for(auto& n:w.npcs)if(int(n.id)==id){n.relation=h*10;n.heartSeen=31;w.player={n.pos.x,n.pos.y+5};}w.AddItem(ItemId::TideFlower,1,w.AbsDay());w.AddItem(ItemId::Keepsake,1,w.AbsDay());if(!save(w,"social-"+std::to_string(id)+"-"+std::to_string(h)))return 2;}
 for(int mode=0;mode<4;++mode){World w;w.Init(123);w.AdvanceTo(1020,70);w.player=FestivalStallPlace().pos; for(auto& x:w.inv)x={}; if(mode==1)for(auto& x:w.inv)x={ItemId::Wood,1,w.AbsDay(),0};if(mode==2)w.money=INT_MAX-1;if(mode==3)w.festLootDay=w.AbsDay();if(!save(w,"festival-"+std::to_string(mode)))return 3;}
}
