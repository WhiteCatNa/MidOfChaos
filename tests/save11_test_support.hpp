#pragma once
#include "World.hpp"
#include "test_paths.hpp"
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>
namespace save11_test {
using namespace tide;
inline int checks=0, failures=0;
#define CHECK(x) do {++save11_test::checks;if(!(x)){++save11_test::failures;std::printf("SAVE11_FAIL %s:%d: %s\n",__FILE__,__LINE__,#x);}}while(0)
inline std::string Read(const std::string& p){std::ifstream f(p,std::ios::binary);std::ostringstream o;o<<f.rdbuf();return o.str();}
inline void Write(const std::string& p,const std::string& s){std::ofstream f(p,std::ios::binary);f<<s;}
inline std::string Bytes(const World& w){auto p=tide_test::SavePath("s11_bytes");CHECK(w.Save(p));auto s=Read(p);std::remove(p.c_str());return s;}
inline bool LoadText(World& w,const std::string& s){auto p=tide_test::SavePath("s11_input");Write(p,s);bool ok=w.Load(p);std::remove(p.c_str());return ok;}
inline World Roundtrip(const World& w){World v;CHECK(LoadText(v,Bytes(w)));return v;}
inline void Reject(const std::string& s){World w;w.Init(987);auto before=Bytes(w);auto p=tide_test::SavePath("s11_bad");Write(p,s);CHECK(!w.Load(p));CHECK(Bytes(w)==before);CHECK(Read(p)==s);std::remove(p.c_str());}
inline std::string RecordLine(const std::string& s,const std::string& prefix){auto a=s.find("\n"+prefix);if(a!=std::string::npos)++a;else if(s.rfind(prefix,0)==0)a=0;else std::abort();auto b=s.find('\n',a);return s.substr(a,b-a+1);}
inline std::string Replace(std::string s,const std::string& prefix,const std::string& row){auto old=RecordLine(s,prefix);auto p=s.find(old);s.replace(p,old.size(),row);return s;}
inline std::string Fixture(const std::string& name){return Read((std::filesystem::path(__FILE__).parent_path()/"fixtures"/"save11"/name).string());}
inline Npc& Person(World& w,NpcId id){for(auto& n:w.npcs)if(n.id==id)return n;std::abort();}
inline void Schedule(World& w,NpcId id){Interactable it;it.kind=InteractKind::Npc;it.index=int(&Person(w,id)-w.npcs.data());w.Act(it,nullptr);}
inline void Tree(World& w,int index=0){Interactable it;it.kind=InteractKind::FruitTree;it.index=index;w.Act(it,nullptr);}
inline int Finish(const char* name){std::printf("%s checks=%d failures=%d\n",name,checks,failures);return failures?1:0;}
}
