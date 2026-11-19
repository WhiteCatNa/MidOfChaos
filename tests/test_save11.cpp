#include "save11_test_support.hpp"
#include <limits>
using namespace save11_test;
int main(){
 World source;source.Init(110011);const auto valid=Bytes(source);
 CHECK(valid.rfind("CHAOjian 12\nlayout_id 2\n",0)==0);auto loaded=Roundtrip(source);CHECK(Bytes(source)==Bytes(loaded));
 // S11 itself remains supported: use a genuine Legacy instance and retain all
 // S11 content rows while removing only the newer layout/version envelope.
 World legacySource;legacySource.InitForLayout(110011,LayoutId::Legacy);
 auto legacy11=Bytes(legacySource);CHECK(legacy11.rfind("CHAOjian 12\nlayout_id 1\n",0)==0);
 legacy11=Replace(legacy11,"layout_id ","");legacy11=Replace(legacy11,"CHAOjian ","CHAOjian 11\n");
 CHECK(legacy11.rfind("CHAOjian 11\n",0)==0&&legacy11.find("\nlayout_id ")==std::string::npos);
 auto legacyPath=tide_test::SavePath("s11_explicit_legacy");Write(legacyPath,legacy11);
 LayoutLoadReport legacyReport;World legacyLoaded;CHECK(legacyLoaded.Load(legacyPath,&legacyReport));
 CHECK(legacyReport.sourceVersion==11&&legacyReport.code==LayoutLoadCode::Migrated&&legacyLoaded.layoutId==LayoutId::Coastal);
 CHECK(legacyLoaded.seed==legacySource.seed&&legacyLoaded.fruitTrees[0].sapReadyAbsDay==legacySource.fruitTrees[0].sapReadyAbsDay);
 CHECK(Bytes(Roundtrip(legacyLoaded))==Bytes(legacyLoaded));std::remove(legacyPath.c_str());
 std::vector<std::string> required={"pending_heart11 ","legacy_heart_archive11 "};
 for(int i=0;i<int(source.fruitTrees.size());++i)required.push_back("tree_sap11 "+std::to_string(i)+" ");
 for(auto id:kDedicatedHeartNpcs)required.push_back("heart_content11 "+std::to_string(int(id))+" ");
 for(const auto& key:required){Reject(Replace(valid,key,""));Reject(Replace(valid,key,RecordLine(valid,key)+RecordLine(valid,key)));Reject(Replace(valid,key,RecordLine(valid,key).substr(0,RecordLine(valid,key).size()-1)+" trailing\n"));}
 for(auto value:{"-1 0","4 0","0 -1","0 -2","0 2","0 2147483648","0 1.5","2147483648 0"})Reject(Replace(valid,"tree_sap11 0 ",std::string("tree_sap11 ")+value+"\n"));
 for(auto value:{"-1 1 0","256 1 0","28 1 0","0 1 0","6 0 0","6 2 0","6 1 -1","6 1 64","6 1 999999999999999"})Reject(Replace(valid,"heart_content11 6 ",std::string("heart_content11 ")+value+"\n"));
 for(auto value:{"3 0 0","-1 0 0","0 2 0","0 0 1","1 0 0","2 2 1","0 2147483648 0"})Reject(Replace(valid,"pending_heart11 ",std::string("pending_heart11 ")+value+"\n"));
 for(auto value:{"2 28 \"\"","-1 28 \"\"","0 6 \"\"","0 28 \"text\"","1 29 \"text\"","1 28 \"\"","1 6 \"text\"","1 28 unquoted"})Reject(Replace(valid,"legacy_heart_archive11 ",std::string("legacy_heart_archive11 ")+value+"\n"));
 Reject(Replace(valid,"tree9 0 ","tree9 0 20 20 3 2 0 0 1\n"));
 Reject(Replace(valid,"tree9 0 ","tree9 0 20 20 3 1 -1 0 1\n"));
 Reject(Replace(valid,"tree9 0 ","tree9 0 20 20 3 1 0 2 1\n"));
 Reject(Replace(valid,"CHAOjian ","CHAOjian 13\n"));Reject(valid+"future11 1\n");Reject(Replace(valid,"end9",""));
 Reject(Replace(valid,"end9","unknown11 1\nend9\n"));
 auto next=Replace(valid,"tree_sap11 0 ","tree_sap11 0 1\n");CHECK(LoadText(loaded,next));
 source.fruitTrees[0].tapped=false;source.fruitTrees[0].sapReadyAbsDay=-1;CHECK(LoadText(loaded,Bytes(source)));
 Reject(Replace(Bytes(source),"tree_sap11 0 ","tree_sap11 0 0\n"));
 source.fruitTrees.clear();CHECK(Roundtrip(source).fruitTrees.empty());
 for(int i=0;i<4;++i){auto text=Fixture("pending-pair-"+std::to_string(i)+".txt");CHECK(!text.empty());CHECK(LoadText(loaded,text));CHECK((loaded.dedicatedHeartDelivered==std::array<uint8_t,3>{}));
  if(i==0){CHECK(loaded.pendingHeart.empty());CHECK(!loaded.hasLegacyHeartArchive);}
  if(i==1){CHECK(loaded.pendingHeartKind==HeartPendingKind::Legacy);CHECK(loaded.pendingHeartNpc==NpcId::Zhou);CHECK(!loaded.hasLegacyHeartArchive);}
  if(i==2){CHECK(loaded.pendingHeart.empty());CHECK(loaded.hasLegacyHeartArchive);CHECK(loaded.legacyHeartArchiveNpc==NpcId::COUNT);CHECK(!loaded.legacyHeartArchiveText.empty());}
  if(i==3){CHECK(loaded.pendingHeart.empty());CHECK(loaded.hasLegacyHeartArchive);CHECK(loaded.legacyHeartArchiveNpc==NpcId::Zhou);CHECK(loaded.legacyHeartArchiveText.empty());}
  auto again=Roundtrip(loaded);CHECK(Bytes(again)==Bytes(loaded));
 }
 for(int version=1;version<=10;++version){auto old=Fixture("legacy-v"+std::to_string(version)+".txt");CHECK(!old.empty());CHECK(LoadText(loaded,old));CHECK(loaded.seed==110011);CHECK(loaded.CountItem(ItemId::Bait)>=6);CHECK((loaded.dedicatedHeartDelivered==std::array<uint8_t,3>{}));CHECK(loaded.fruitTrees[0].sapReadyAbsDay==loaded.AbsDay());auto modern=Roundtrip(loaded);CHECK(Bytes(modern)==Bytes(loaded));}
 for(int version=1;version<=10;++version){auto text=Fixture("legacy-v"+std::to_string(version)+".txt");auto at=text.find('\n')+1;text.insert(at,"future_unrecognized 123\n");if(version<=8)CHECK(LoadText(loaded,text));else Reject(text);}
 for(int version=1;version<=8;++version){auto text=Fixture("legacy-v"+std::to_string(version)+".txt");text+="tree_sap11 0 999999999999999999\nheart_content11 6 1 63\npending_heart11 2 12 1\nlegacy_heart_archive11 1 28 \"ignored\"\n";CHECK(LoadText(loaded,text));CHECK(loaded.fruitTrees[0].sapReadyAbsDay==loaded.AbsDay());CHECK(loaded.dedicatedHeartDelivered[0]==0&&!loaded.hasLegacyHeartArchive);}
 World archive;archive.Init(9);archive.hasLegacyHeartArchive=true;archive.legacyHeartArchiveText="旧记录 \"信\" \\ 海\n第二行";
 CHECK(Roundtrip(archive).legacyHeartArchiveText==archive.legacyHeartArchiveText);
 World pending;pending.Init(9);pending.pendingHeart="exact unread";pending.pendingHeartNpc=NpcId::Zhou;pending.pendingHeartKind=HeartPendingKind::Dedicated;pending.pendingHeartThreshold=12;pending.pendingHeartRevision=1;
 CHECK(Roundtrip(pending).pendingHeart==pending.pendingHeart);
 auto pendingText=Bytes(pending);Reject(Replace(pendingText,"heart_content11 6 ","heart_content11 6 1 32\n"));
 auto protectedPath=tide_test::SavePath("s11_invalid_writer");CHECK(pending.Save(protectedPath));auto protectedBytes=Read(protectedPath);pending.dedicatedHeartDelivered[0]=32;CHECK(!pending.Save(protectedPath));CHECK(Read(protectedPath)==protectedBytes);std::remove(protectedPath.c_str());
 // Consume the previously independent tree9 syntax boundary on real old9/10 records.
 for(int ver:{9,10})for(int field:{5,6,7,4})for(int value:{-1,0,1,2,3,4}){
  auto text=Fixture("legacy-v"+std::to_string(ver)+".txt");auto row=RecordLine(text,"tree9 0 ");std::istringstream in(row);std::vector<std::string> fields;for(std::string v;in>>v;)fields.push_back(v);CHECK(fields.size()==9);fields[field]=std::to_string(value);std::string edited;for(const auto& v:fields)edited+=v+" ";edited+='\n';text=Replace(text,"tree9 0 ",edited);
  const bool legal=field==4?(value>=0&&value<=3):(value>=0&&value<=1);
  if(legal){CHECK(LoadText(loaded,text));CHECK(LoadText(loaded,Bytes(loaded)));}else Reject(text);
 }
 // Required records cannot precede their dependency records or masquerade as fractional numbers.
 auto sap=RecordLine(valid,"tree_sap11 0 ");auto moved=Replace(valid,"tree_sap11 0 ","");moved.insert(moved.find('\n')+1,sap);Reject(moved);
 auto pendingRow=RecordLine(valid,"pending_heart11 ");moved=Replace(valid,"pending_heart11 ","");moved.insert(moved.find('\n')+1,pendingRow);Reject(moved);
 for(auto value:{"2 1 1","2 3 1","2 14 1","2 2 0","2 2 2","2 2 -1"}){World candidate;candidate.Init(9);candidate.pendingHeart="unread";candidate.pendingHeartNpc=NpcId::Zhou;candidate.pendingHeartKind=HeartPendingKind::Dedicated;candidate.pendingHeartThreshold=2;candidate.pendingHeartRevision=1;Reject(Replace(Bytes(candidate),"pending_heart11 ",std::string("pending_heart11 ")+value+"\n"));}
 World edge;edge.Init(12);const int maxDay=(std::numeric_limits<int>::max()-2*kMinutesPerDay)/kMinutesPerDay;edge.clock={maxDay/kDaysPerYear+1,maxDay%kDaysPerYear+1,360};for(auto& t:edge.fruitTrees)t.sapReadyAbsDay=maxDay+1;CHECK(Roundtrip(edge).fruitTrees[0].sapReadyAbsDay==maxDay+1);Reject(Replace(Bytes(edge),"tree_sap11 0 ","tree_sap11 0 "+std::to_string(maxDay+2)+"\n"));
 return Finish("save11_schema");
}
