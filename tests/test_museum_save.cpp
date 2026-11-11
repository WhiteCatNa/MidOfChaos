#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <sstream>
using namespace tide;
namespace {
int checks=0,failures=0;
#define CHECK(c) do{++checks;if(!(c)){++failures;std::printf("MUSEUM_SAVE_FAIL line=%d %s\n",__LINE__,#c);}}while(false)
std::string path(const char* name) {
  if(const char* dir=std::getenv("MOC_MUSEUM_EVIDENCE_DIR")) {
    std::filesystem::create_directories(dir);
    return (std::filesystem::path(dir)/(std::string(name)+".txt")).string();
  }
  return tide_test::SavePath(name);
}
std::string read(const std::string& p){std::ifstream in(p,std::ios::binary);std::ostringstream out;out<<in.rdbuf();return out.str();}
void write(const std::string& p,const std::string& text){std::ofstream out(p,std::ios::binary);out<<text;CHECK(out.good());}
std::string bytes(const World& w){const auto p=tide_test::SavePath("museum-state");CHECK(w.Save(p));auto s=read(p);std::remove(p.c_str());return s;}
void record_integrity() {
  World source;source.Init(1111);source.inv={};
  for(auto id:{ItemId::ArtFirst,ItemId::MinFirst}) {
    source.inv[0]={id,1,source.AbsDay(),0};source.hotbarSel=0;
    CHECK(source.TryDonateMuseum(nullptr));
  }
  const auto good=path("valid-s11");CHECK(source.Save(good));const auto text=read(good);
  World roundtrip;CHECK(roundtrip.Load(good));CHECK(bytes(roundtrip)==bytes(source));
  const auto row="museum "+std::to_string(int(ItemId::MinFirst))+"\n";
  const auto pos=text.find(row);CHECK(pos!=std::string::npos);if(pos==std::string::npos)return;
  for(const auto& bad: {std::pair<const char*,ItemId>{"duplicate-s11",ItemId::ArtFirst},
                        {"non-specimen-s11",ItemId::Clam}}) {
    auto altered=text;altered.replace(pos,row.size(),"museum "+std::to_string(int(bad.second))+"\n");
    const auto p=path(bad.first);write(p,altered);
    World guard;guard.Init(99);guard.money=123;const auto before=bytes(guard);
    const bool accepted=guard.Load(p);std::printf("MUSEUM_SAVE_PROBE %s accepted=%d file=%s\n",bad.first,int(accepted),p.c_str());
    CHECK(!accepted);CHECK(bytes(guard)==before);
  }
  // Preserve the original raw-integer range guard before narrowing to ItemId:uint16_t.
  for(const auto& bad: {std::pair<const char*,int>{"overflow-positive-s11",65542},
                        {"overflow-negative-s11",-65530}}) {
    auto altered=text;altered.replace(pos,row.size(),"museum "+std::to_string(bad.second)+"\n");
    const auto p=path(bad.first);write(p,altered);
    World guard;guard.Init(99);guard.money=123;const auto before=bytes(guard);
    const bool accepted=guard.Load(p);std::printf("MUSEUM_SAVE_PROBE %s accepted=%d file=%s\n",bad.first,int(accepted),p.c_str());
    CHECK(!accepted);CHECK(bytes(guard)==before);
  }
  for(bool duplicate:{false,true}) {
    World invalid=source;invalid.museum[1]=duplicate?ItemId::ArtFirst:ItemId::Clam;
    const auto p=path(duplicate?"save-duplicate-guard":"save-invalid-kind-guard");write(p,"original record\n");
    CHECK(!invalid.Save(p));CHECK(read(p)=="original record\n");
  }
}
void complete_and_legacy() {
  World all;all.Init(77);all.museum={};all.museumN=0;
  for(int i=0;i<kArtifactN;++i)all.museum[all.museumN++]=ItemId(int(ItemId::ArtFirst)+i);
  for(int i=0;i<kMineralN;++i)all.museum[all.museumN++]=ItemId(int(ItemId::MinFirst)+i);
  all.museum[all.museumN++]=ItemId::Starfish;all.museum[all.museumN++]=ItemId::RareSpecimen;
  CHECK(all.museumN==108 && all.MuseumArtifactCount()==53 && all.MuseumMineralCount()==53);
  const auto good=path("complete-s11");CHECK(all.Save(good));World loaded;CHECK(loaded.Load(good));
  CHECK(bytes(all)==bytes(loaded));CHECK(loaded.museumN==108);
  // Existing v8 grammar; use the same complete allowlist including both old specimens.
  std::ostringstream old;old<<"CHAOjian 8\nseed 77\nyear 1 day 1 minute 360\n";
  for(int i=0;i<all.museumN;++i)old<<"museum "<<int(all.museum[i])<<"\n";
  const auto legacy=path("complete-legacy8");write(legacy,old.str());World migrated;CHECK(migrated.Load(legacy));
  CHECK(migrated.museumN==108 && migrated.MuseumArtifactCount()==53 && migrated.MuseumMineralCount()==53);
  CHECK(migrated.CountItem(ItemId::SeedGreens)==0 && migrated.CountItem(ItemId::GoldenClockKit)==0);
  CHECK(loaded.CountItem(ItemId::SeedGreens)==all.CountItem(ItemId::SeedGreens));
}
}
int main(){record_integrity();complete_and_legacy();std::printf("MUSEUM_SAVE_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
