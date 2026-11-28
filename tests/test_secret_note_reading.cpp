#include "Content.hpp"
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <limits>
#include <string>
#include <vector>
using namespace tide;
namespace {
int checks=0,failures=0;
#define CHECK(c) do { ++checks; if (!(c)) { ++failures; std::printf("SECRET_NOTE_READING_FAIL line=%d %s\n",__LINE__,#c); } } while(false)
using Getter=const char* (*)(int);
const Getter getters[]={SecretNoteReadingTitle,SecretNoteReadingText,SecretNoteReadingObservation};
struct Expected { const char* title; size_t bytes[3]; uint64_t hash[3]; };
// Golden UTF-8 values independently bound to approved content SHA256 03593021...c376174.
const Expected expected[]={
    {"堤上的位置", {15, 96, 69}, {0x68f2e604a8aea06dull, 0x146b7a0a1cb9cbf6ull, 0x55202b3258ebd821ull}},
    {"石头的另一面", {18, 93, 60}, {0x623cbaa4a39d1898ull, 0xc4e1cafeb18f3299ull, 0xfa7a238f12807a71ull}},
    {"贝壳床的沙", {15, 117, 81}, {0xe336b6c436f0897aull, 0xb1920d840d3ddff5ull, 0x560187dae585af77ull}},
    {"一口气", {9, 170, 102}, {0x7121839136e96e3aull, 0xc3afd18577c9f447ull, 0x164f22aa7b4b25c3ull}},
    {"退潮留下的路", {18, 164, 105}, {0xc3252abaeb8a927eull, 0x7340362f90302557ull, 0xd4f9cb002fbcf900ull}},
    {"水带来的木头", {18, 176, 63}, {0x78a0464bb7b45bbcull, 0xde5b3dc41bf4c041ull, 0x589762d4203b8013ull}},
    {"瓶子在岸上", {15, 161, 57}, {0x4b60e539ae49a7d3ull, 0xf2e8d6b89a75a869ull, 0x507509005be18199ull}},
    {"重读航海残页", {18, 227, 102}, {0x45999967c2c25434ull, 0x96c4fb0a901a8ea9ull, 0xd93185d4b0f4f3adull}},
    {"堤边看天气", {15, 200, 87}, {0xb1ac77b1af7e7d15ull, 0x35c901d3d8845b83ull, 0xe6a2ccf325e9437cull}},
    {"退潮时的小林", {18, 188, 87}, {0x0d4fb9e54573b5c8ull, 0x0babf345feb59015ull, 0xd718908c528e6929ull}},
    {"船坞旁的阿强", {18, 188, 99}, {0x7ed04653bf839b36ull, 0x639c9366b0b205b4ull, 0xbaa0c7a0a02b399eull}},
    {"餐厅前的阿珍", {18, 194, 84}, {0x60de8f2fa23bb64dull, 0x95e74a42d8b58163ull, 0x80c36549d0f81433ull}},
    {"电视里的明天", {18, 182, 105}, {0x24afcac8c2d864fdull, 0x7c9db52add08b156ull, 0x6bea181ea003a4adull}},
    {"灶台边的一顿", {18, 200, 87}, {0xce0fb77721c3ec2cull, 0x395fa316ad2a5da0ull, 0xfee91a1d5c86e183ull}},
    {"工作台上的工序", {21, 227, 90}, {0x5f06c7191c6eb1afull, 0xa14878d274543257ull, 0x7348ac0234b47a00ull}},
    {"空畦里的种子", {18, 215, 96}, {0xd9e4dbe25cb248efull, 0x62010c4224b7509full, 0x9f6ad8d9f9e15353ull}},
    {"这一格的水", {15, 197, 105}, {0xeef158d57578cc16ull, 0xb925fb83b3746063ull, 0x776d35c204a73389ull}},
    {"收起一日的成果", {21, 167, 105}, {0x15727c0f41fb7f3cull, 0x2d23c4323146a688ull, 0x57256500c7786882ull}},
    {"猫愿意靠近时", {18, 170, 66}, {0x44efca647843ceb2ull, 0xbc19aa2d89ca1ebfull, 0xdfd0b3694e8a3e07ull}},
    {"潮窟里的回音", {18, 176, 96}, {0x4de7dcbcc4387e10ull, 0x071002d7a524e2a6ull, 0xe16da807f4a35bfbull}},
    {"向下一层", {12, 188, 102}, {0x99ff96edfdf38730ull, 0x243993ec0abb8bdeull, 0xf029d80e3024a0a9ull}},
    {"回到地面的电梯", {21, 179, 81}, {0xd5c4587e6cc7d803ull, 0x33a0be4a5d6a9464ull, 0xd287ba689795ac24ull}},
    {"柜子里留下的位置", {24, 212, 90}, {0xa3d1d4fd3ac4dfe7ull, 0xfc54037bddd6c727ull, 0x5af85e600edf77d1ull}},
    {"潮石敲开的声音", {21, 221, 99}, {0x710698f833df967dull, 0x5df285c20facd113ull, 0x7b36f0f41fd1ea6cull}},
    {"潮窟水面的鱼影", {21, 215, 117}, {0x26e0497b668eec1aull, 0x7f5430099ecd4fdeull, 0x1255327083ded4a4ull}},
};
uint64_t hash(const char* s) {
  uint64_t h=14695981039346656037ull;
  for(const unsigned char* p=reinterpret_cast<const unsigned char*>(s);*p;++p)h=(h^*p)*1099511628211ull;
  return h;
}
bool contains(const std::vector<const char*>& v,const char* wanted) {
  return std::any_of(v.begin(),v.end(),[&](const char* s){return s && std::strcmp(s,wanted)==0;});
}
void content() {
  CHECK(kSecretNoteN==25);CHECK(sizeof(expected)/sizeof(expected[0])==kSecretNoteN);
  for(int i=0;i<kSecretNoteN;++i) {
    CHECK(std::strcmp(SecretNoteReadingTitle(i),expected[i].title)==0);
    for(int f=0;f<3;++f) {
      const char* s=getters[f](i);
      CHECK(s && std::strlen(s)==expected[i].bytes[f] && hash(s)==expected[i].hash[f]);
      CHECK(!std::strstr(s,"**") && !std::strstr(s,"note_id") && !std::strstr(s,"sha256"));
      for(int repeat=0;repeat<3;++repeat) {
        getters[(f+repeat)%3]((i+repeat+1)%kSecretNoteN);
        CHECK(hash(s)==expected[i].hash[f]);
      }
    }
  }
  for(int i:{std::numeric_limits<int>::min(),-26,-1,25,26,std::numeric_limits<int>::max()})
    for(auto get:getters)CHECK(get(i) && !*get(i));
}
void collect() {
  std::vector<const char*> strings{"collection-sentinel"};AllContentStrings(strings);
  CHECK(std::string(strings.front())=="collection-sentinel");
  for(int i=0;i<kSecretNoteN;++i)for(auto get:getters)CHECK(contains(strings,get(i)));
  for(int i=0;i<kLostBookN;++i)CHECK(contains(strings,LostBookReadingTitle(i)) && contains(strings,LostBookReadingText(i)));
  if(const char* dir=std::getenv("MOC_SECRET_NOTES_EVIDENCE_DIR")) {
    std::filesystem::create_directories(dir);
    std::ofstream notes(std::filesystem::path(dir)/"notes.bin",std::ios::binary);
    for(int i=0;i<kSecretNoteN;++i)for(auto get:getters){const char* s=get(i);notes.write(s,std::strlen(s)+1);}
    CHECK(notes.good());notes.close();
    std::ofstream font(std::filesystem::path(dir)/"font-strings.bin",std::ios::binary);
    for(const char* s:strings)font.write(s,std::strlen(s)+1);
    CHECK(font.good());
  }
}
}
int main(){content();collect();std::printf("SECRET_NOTE_READING_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
