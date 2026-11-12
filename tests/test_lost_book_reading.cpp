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
#define CHECK(c) do { ++checks; if (!(c)) { ++failures; std::printf("LOST_BOOK_READING_FAIL line=%d %s\n",__LINE__,#c); } } while(false)
// UTF-8 golden values from product-approved source SHA256 0c03eb8b...15f2fc65.
struct Expected { const char* title; size_t bytes; uint64_t textHash; };
const Expected expected[]={
    {"等潮的时候", 466, 0xc1200114bf250de4ull},
    {"石头底下的客人", 329, 0xa76f420f9c10cd24ull},
    {"两行记号", 499, 0xe9e85fd76780f041ull},
    {"留着那截弯木", 341, 0xbc5fa83f696a18dbull},
    {"一筐新鲜", 338, 0xb2381f6b65b4ad01ull},
    {"堤上的两行脚印", 287, 0xbd8e2e63bc15e739ull},
    {"雨后的沙", 275, 0x77b791c2268b6bccull},
    {"风里写字", 266, 0xacdf1a6a362934fcull},
    {"桌上的热汤", 278, 0x8a8aa3f2f8ecdd4full},
    {"最后一壶水", 290, 0x24c30691f25475acull},
    {"岔路口的记号", 323, 0x4e07048c9995e4a3ull},
    {"灯罩上的盐", 472, 0x6d8cd78cd4530f66ull},
    {"两件之间", 323, 0x004337319f463a26ull},
    {"漏光的网眼", 296, 0xd921a58f9a4d976eull},
    {"风过门前", 323, 0x3d8964d10b48f762ull},
    {"没写完的账", 326, 0xedc3fd87f0ba879dull},
    {"空着的座位", 305, 0xd5fe6573d8418940ull},
    {"筐里的气味", 314, 0xe38acd0772788e9full},
    {"潮窟里的回声", 293, 0xb1290222c6628416ull},
    {"借来的船", 317, 0x6af8e4852961ca97ull},
    {"写给下一位", 335, 0x233c9f8617732a6cull},
};
uint64_t hash(const char* s) {
  uint64_t n=14695981039346656037ull;
  for(const unsigned char* p=reinterpret_cast<const unsigned char*>(s);*p;++p)n=(n^*p)*1099511628211ull;
  return n;
}
bool contains(const std::vector<const char*>& strings,const char* wanted) {
  return std::any_of(strings.begin(),strings.end(),[&](const char* s){return s && std::strcmp(s,wanted)==0;});
}
void content() {
  CHECK(kLostBookN==21);CHECK(sizeof(expected)/sizeof(expected[0])==kLostBookN);
  for(int i=0;i<kLostBookN;++i) {
    const char* title=LostBookReadingTitle(i);const char* text=LostBookReadingText(i);
    CHECK(title && std::strcmp(title,expected[i].title)==0);
    CHECK(text && std::strlen(text)==expected[i].bytes && hash(text)==expected[i].textHash);
    CHECK(std::strstr(text,"\n\n") && !std::strstr(text,"**") && !std::strstr(text,"现有依据") && !std::strstr(text,"关联与依据") && !std::strstr(text,"新增拟定"));
    const std::string label="失落书页·"+std::to_string(i+1);CHECK(label==LostBookTitle(i));
    for(int repeat=0;repeat<3;++repeat) {
      CHECK(std::strcmp(LostBookReadingTitle((i+repeat)%kLostBookN),expected[(i+repeat)%kLostBookN].title)==0);
      CHECK(std::strcmp(title,expected[i].title)==0 && hash(text)==expected[i].textHash);
    }
  }
  for(int i:{std::numeric_limits<int>::min(),-22,-1,21,22,std::numeric_limits<int>::max()}) {
    CHECK(LostBookReadingTitle(i) && !*LostBookReadingTitle(i));
    CHECK(LostBookReadingText(i) && !*LostBookReadingText(i));
  }
  CHECK(std::string(LostBookTitle(-1))=="失落书页·1");
  CHECK(std::string(LostBookTitle(21))=="失落书页·21");
}
void collect() {
  std::vector<const char*> strings{"collection-sentinel"};AllContentStrings(strings);
  CHECK(std::string(strings.front())=="collection-sentinel");
  for(int i=0;i<kLostBookN;++i) {
    CHECK(contains(strings,LostBookReadingTitle(i)));CHECK(contains(strings,LostBookReadingText(i)));
  }
  int count=0;const auto* old=JournalPages(&count);CHECK(count>0);
  // The original static plot pages remain in the central collection.
  for(int i=0;i<count;++i)if(old[i].startUnlocked)CHECK(contains(strings,old[i].title) && contains(strings,old[i].body));
  for(int i=0;i<kMineStoryCount;++i)CHECK(contains(strings,MineStoryTitle(i)) && contains(strings,MineStoryText(i)));
  if(const char* dir=std::getenv("MOC_LOST_BOOKS_EVIDENCE_DIR")) {
    std::filesystem::create_directories(dir);
    std::ofstream pages(std::filesystem::path(dir)/"pages.bin",std::ios::binary);
    for(int i=0;i<kLostBookN;++i)for(const char* s:{LostBookReadingTitle(i),LostBookReadingText(i)})pages.write(s,std::strlen(s)+1);
    CHECK(pages.good());pages.close();
    std::ofstream font(std::filesystem::path(dir)/"font-strings.bin",std::ios::binary);
    for(const char* s:strings)font.write(s,std::strlen(s)+1);
    CHECK(font.good());
  }
}
}
int main(){content();collect();std::printf("LOST_BOOK_READING_RESULT checks=%d failures=%d\n",checks,failures);return failures?1:0;}
