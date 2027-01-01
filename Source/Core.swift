import Foundation
import CryptoKit

typealias Line = [String] // Chinese, pronunciation, translation. Validated at load time.
struct Word: Codable, Identifiable {
    let id,h,py,numeric,en,pos:String
    let rank,row,level:Int
    let legacy,biz,old:Bool
    let ex:Line
    let cl,note:String
    var tags:String {
        [row>0 ? "HSK \(level) · row \(row)" : "",rank>0 ? "SUBTLEX #\(rank)" : "",biz ? "Business" : "",legacy ? "Legacy HSK 1" : ""].filter{!$0.isEmpty}.joined(separator:"    ")
    }
    var band:Int {rank==0 ? 0 : (rank-1)/100+1}
    var lookup:String { [h,py,numeric,numeric.replacingOccurrences(of:"5",with:""),en,numeric.filter{!$0.isNumber},h=="谁" ? "shui2":""].map(fold).joined(separator:"|") }
}
func fold(_ s:String)->String {
    var text=s.lowercased().precomposedStringWithCanonicalMapping.replacingOccurrences(of:"u:",with:"v")
    for ch in "üǖǘǚǜ" {text=text.replacingOccurrences(of:String(ch),with:"v")}
    return text.folding(options:.diacriticInsensitive,locale:Locale(identifier:"en")).filter{$0.isLetter || $0.isNumber}
}
struct Rule:Codable,Identifiable {
    let id,title,why,gloss,task:String
    let family,level,style:Int
    let chunks,accept:[String]
    let model,extra:Line
    var syllableCounts:[Int] { chunks.map{$0.count-($0.hasSuffix("儿") ? 1:0)} }
    func accepts(_ input:String)->Bool {accept.contains{fold($0)==fold(input)}}
}
struct Turn:Codable,Identifiable {let id,cue:String,q,a:Line}
struct Talk:Codable,Identifiable {
    let id,title,choice:String,biz:Bool,turns,branch:[Turn]
    var all:[Turn]{turns+branch}
}
struct Story:Codable,Identifiable {let id,title,q:String,model:Line,opts:[String]}
struct Lesson:Codable,Identifiable {let id,title,group,drill:String,words:[String]}
struct Fault:LocalizedError {let errorDescription:String?;init(_ s:String){errorDescription=s}}
func require(_ ok:Bool,_ reason:String)throws {if !ok {throw Fault(reason)}}
let families=["The sentence frame","Action chains","Logic bridges","Time & aspect"]
let modes=["Read","Listen","Speak"]
let decks=["Legacy HSK 1","Frequent 100","Business"]
let intervals=[0,1,3,7,14,30,60,120,240]
struct Sound:Identifiable {
    let id,title,guide:String
    let sample,contrast,transfer:Line
    init(_ id:String,_ title:String,_ guide:String,_ sample:Line,_ contrast:Line,_ transfer:Line){
        self.id=id;self.title=title;self.guide=guide;self.sample=sample;self.contrast=contrast;self.transfer=transfer
    }
}
let sounds=[
 Sound("hello","Listen first","Listen for two beats. Say them together to greet someone. The marks show each syllable’s tone.",["你好","nǐ hǎo","Hello"],["再见","zàijiàn","Goodbye"],["您好","nín hǎo","Hello, politely"]),
 Sound("onset","Initials and finals","Split mā into an initial m and a final a. Keep the vowel open. Change m to b with the same high tone.",["妈","mā","Mom"],["八","bā","Eight"],["妈妈","māma","Mom"]),
 Sound("rise","High or rising?","Tone 1 stays high and level. Tone 2 climbs from the middle. Keep the vowel steady.",["麻","má","Hemp"],["妈","mā","Mom"],["麻烦","máfan","Trouble"]),
 Sound("low","Low or falling?","Tone 3 dips low and can rise in isolation. Tone 4 drops sharply from high to low.",["马","mǎ","Horse"],["骂","mà","Scold"],["骑马","qí mǎ","Ride a horse"]),
 Sound("light","The light syllable","A neutral tone is short. Leave the second syllable light in māma. Final ma turns a statement into a question.",["你好吗","nǐ hǎo ma","How are you?"],["你好","nǐ hǎo","Hello"],["他好吗","tā hǎo ma","Is he well?"]),
 Sound("third","Two low tones","Before another third tone, the first third tone rises like tone 2. We write nǐ hǎo, but you hear something like ní hǎo.",["你好","nǐ hǎo","Hello"],["很好","hěn hǎo","Very good"],["你很忙","nǐ hěn máng","You’re busy"]),
 Sound("bu","A changing tone","不 bù becomes bú before tone 4. Listen for a rise in bú shì. Keep it falling in bù hǎo.",["不是","bú shì","Is not"],["不好","bù hǎo","Not good"],["不去","bú qù","Won’t go"]),
 Sound("yi","One to three","Count yī, èr, sān. In a quantity 一 usually rises before a fourth tone and falls before tones 1–3.",["一二三","yī, èr, sān","One, two, three"],["一杯茶","yì bēi chá","One cup of tea"],["一份","yí fèn","One portion"]),
 Sound("number","Ask a number","Put 几 jǐ where you expect the number. 点 diǎn means o’clock. Answer 三点 sān diǎn for three.",["几点","jǐ diǎn","What time?"],["三点","sān diǎn","Three o’clock"],["现在几点","xiànzài jǐ diǎn","What time is it now?"])
]
struct Figure:Identifiable {
    let id:String,units:Int64,multiplier:Int64,spoken:Line
    var amount:Int64 { units * multiplier }
}
let figures=[
 Figure(id:"2,500万",units:2500,multiplier:10000,spoken:["两千五百万","liǎng qiān wǔ bǎi wàn","2,500 × 10,000"]),
 Figure(id:"2.5亿",units:25,multiplier:10000000,spoken:["两亿五千万","liǎng yì wǔ qiān wàn","25 × (100,000,000 ÷ 10)"]),
 Figure(id:"2,000万",units:2000,multiplier:10000,spoken:["两千万","liǎng qiān wàn","2,000 × 10,000"]),
 Figure(id:"200万",units:200,multiplier:10000,spoken:["两百万","liǎng bǎi wàn","200 × 10,000"])
]
func digest(_ data:Data)->String {SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()}
func verifySources(_ rank:[String],_ hsk:[String])throws{
    for (a,b) in [(rank,"7f7bf768aa269405b31cd4a5a72a93210027f849973e1ae2176a8315aeb83446"),(hsk,"05f24309ecf036681f68d8ea9fd5bfe337cfdcd181419973a87f4d14883909ae")] {
        try require(digest(Data((a.joined(separator:"\n")+"\n").utf8))==b,"Source fingerprint mismatch")
    }
}
struct SyllabusGroup:Identifiable {
    let page:Int,level:Int,title:String,ids:[String]
    var id:String{"\(page)-"+title}
}
struct Bank {
    let syllabus:[SyllabusGroup]
    let words:[Word],rules:[Rule],talks:[Talk],stories:[Story],lessons:[Lesson]
    let byID:[String:Word],forms:[String:[Word]],lookup:[String:String],whereTaught:[String:String]
    let legacyLists:[[String]],usage:[String:Line]
    let ranks:[String],rows:[String]
    func contextual(_ w:Word)->Bool {
        (forms[w.h]?.count ?? 0)>1 || ["particle","suffix","prefix","classifier","interjection"].contains(w.pos) ||
        ["行","为","教","假","干","干吗","种","长","会","子","着","了","处","重","尽","血","还","得","场","待","当","么","觉","曾","转","将","少","数","发","差","倒","只","把","谁","打","地","说","车","都","过","传","没","系","量"].contains(w.h)
    }
    func audio(_ w:Word)->String {contextual(w) ? w.ex[0]:w.h}
    func links(_ s:Story)->[Word] {
        var result=[Word](), rest=s.model[0][...]
        while !rest.isEmpty {
            var found=false
            for n in stride(from:min(5,rest.count),through:1,by:-1){
                if let forms=forms[String(rest.prefix(n))]{
                    for w in forms where !result.contains(where:{$0.id==w.id}){result.append(w)}
                    rest=rest.dropFirst(n);found=true;break
                }
            }
            if !found{rest=rest.dropFirst()}
        }
        return result
    }
    func drills(for ids:[String])->[Step] {
        let batch=Set(ids)
        var applied=Set<String>()
        return lessons.filter{!Set($0.words).isDisjoint(with:batch) && applied.insert($0.drill).inserted}.map{Step("Grammar",$0.drill)}
    }
    init(_ dir:URL)throws {
        func read(_ n:String)throws->Data {try Data(contentsOf:dir.appendingPathComponent(n))}
        func lines(_ n:String)throws->[String]{String(decoding:try read(n),as:UTF8.self).split(separator:"\n").map(String.init)}
        func decode<T:Decodable>(_ n:String)throws->[T] {
            do{return try JSONDecoder().decode([T].self,from:read(n+".json"))}
            catch{throw Fault("Cannot read \(n).json. \(error)")}
        }
        syllabus=try lines("syllabus.tsv").map{line in
            let f=line.components(separatedBy:"|")
            guard f.count==4,let page=Int(f[0]),let level=Int(f[1]),(1...3).contains(level),!f[2].isEmpty else{throw Fault("Invalid syllabus link")}
            return SyllabusGroup(page:page,level:level,title:f[2],ids:f[3].split(separator:" ").map(String.init))
        }
        let ws:[Word]=try decode("words")
        words=ws;rules=try decode("rules");talks=try decode("talks");stories=try decode("stories");lessons=try decode("lessons")
        var map=[String:Word](),whereMap=[String:String]()
        for w in ws {try require(map.updateValue(w,forKey:w.id)==nil,"Duplicate word ID")}
        byID=map;forms=Dictionary(grouping:ws,by:{$0.h})
        lookup=map.mapValues{$0.lookup}
        for l in lessons {for id in l.words {whereMap[id]=l.id}}
        whereTaught=whereMap
        func source(_ n:String)throws->[String]{
            try lines(n+".tsv").enumerated().map {i,line in
                let p=line.components(separatedBy:"\t")
                try require(p.count>=2 && Int(p[1])==i+1,"Invalid \(n) sequence")
                return p[0]
            }
        }
        ranks=try source("rank");rows=try source("hsk")
        try verifySources(ranks,rows)
        let old=try lines("vocab.txt").compactMap{$0.split(separator:" ").first.map(String.init)}.filter{$0 != "+"}
        let legacy=Set(try lines("hsk.txt").flatMap{$0.components(separatedBy:" ")})
        let business=Set(ws.filter{$0.biz}.map{$0.h})
        legacyLists=[old.filter{legacy.contains($0)},try lines("freq.txt").flatMap{$0.components(separatedBy:" ")},old.filter{business.contains($0)}]
        var u=[String:Line]()
        for l in try lines("usage.txt"){let p=l.components(separatedBy:"|");try require(p.count==4,"Invalid phrase");u[p[0]]=Array(p.dropFirst())}
        usage=u
        try validate()
    }
    var path:[String]{lessons.flatMap{$0.words}}
    func validate()throws{
        func valid(_ l:Line)->Bool{l.count==3 && l.allSatisfy{!$0.isEmpty}}
        func unique(_ ids:[String])->Bool{!ids.isEmpty && Set(ids).count==ids.count && !ids.contains("")}
        try require(unique(path) && Set(path)==Set(byID.keys) && lessons.allSatisfy{!$0.words.isEmpty},"Incomplete lesson traversal")
        try require(unique(lessons.map{$0.id}) && unique(rules.map{$0.id}) && unique(talks.map{$0.id}) && unique(stories.map{$0.id}),"Non-unique activity ID")
        try require(Set(words.map{$0.h})==Set(rows+ranks+legacyLists.flatMap{$0}),"Missing spelling")
        let tags=words.filter{$0.row>0}.sorted{$0.row<$1.row}
        try require(tags.map{$0.row}==Array(1...rows.count) && tags.map{$0.h}==rows,"Invalid HSK crosswalk")
        let reference=Dictionary(uniqueKeysWithValues:ranks.enumerated().map{($1,$0+1)})
        for w in words {
            try require((reference[w.h] ?? 0)==w.rank && w.level==(w.row==0 ? 0:w.row<=300 ? 1:w.row<=500 ? 2:3),"Source mismatch \(w.id)")
            try require(valid(w.ex) && w.ex[0].contains(w.h) && ![w.py,w.numeric,w.en,w.pos,w.h].contains("") && w.h.allSatisfy{$0.isLetter && !$0.isASCII},"Missing context for \(w.id)")
        }
        let drills=Set(rules.map{$0.id})
        try require(unique(syllabus.map{$0.id}) && syllabus.allSatisfy{unique($0.ids) && Set($0.ids).isSubset(of:drills)},"Missing syllabus exercise")
        try require(unique(words.map{$0.id}+Array(drills)+talks.map{$0.id}+stories.map{$0.id}+sounds.map{$0.id}+figures.map{$0.id}),"Conflicting activity identifiers")
        try require(lessons.allSatisfy{drills.contains($0.drill)} && forms.values.allSatisfy{!$0.isEmpty},"Missing lesson exercise")
        try require(legacyLists.allSatisfy{!$0.isEmpty && $0.allSatisfy{legacyID($0) != nil}},"Invalid legacy mapping")
        try require(unique(words.map{$0.ex[0]}),"Repeated example")
        for r in rules {
            try require(valid(r.model) && (1...families.count).contains(r.family) && (2...9).contains(r.chunks.count) && r.syllableCounts.reduce(0,+)==r.model[1].split(separator:" ").count && r.accepts(r.chunks.joined()) && r.accepts(r.model[0]) && !r.why.isEmpty && (r.style != 5 || valid(r.extra)) && (r.style != 3 || r.extra.count==1),"Invalid drill \(r.id)")
        }
        for t in talks {try require(t.turns.count>=3 && t.choice.isEmpty==t.branch.isEmpty && unique(t.all.map{$0.id}) && t.all.allSatisfy{valid($0.q) && valid($0.a) && !$0.cue.isEmpty},"Invalid scene \(t.id)")}
        for s in stories {try require(valid(s.model) && (2...9).contains(s.opts.count) && unique(s.opts) && !s.q.isEmpty,"Invalid story")}
    }
    func matches(_ key:String)->[Word]{
        let high=Int(key.dropFirst()) ?? 0
        if key=="B"{return words.filter{$0.biz}}
        if key.first=="H"{return words.filter{$0.level==high}}
        let low=[100:0,250:100,500:250,750:500,1000:750][high] ?? 0
        var seen=Set<Int>()
        return words.filter{$0.rank>low && $0.rank<=high && seen.insert($0.rank).inserted}.map{w in
            if let key=legacyID(w.h),let primary=byID[key]{return primary}
            return w
        }.sorted{$0.rank<$1.rank}
    }
    func legacyID(_ h:String)->String?{
        let preferred=["只":"zhǐ","得":"de","还":"hái","过":"guo","会":"huì","点":"diǎn"]
        return forms[h]?.first(where:{preferred[h]==nil || preferred[h]==$0.py})?.id
    }
}
