import Foundation

struct OldReview:Codable {var stage:Int,due:Date,count:Int}
struct OldHistory:Codable {
    var reviews:[String:OldReview],practice:[String:Int],completed:Set<String>
    var deck:Int,mode:Int,scene:Int,turn:Int
}
func day(_ d:Date)->String{
    let c=Calendar.current.dateComponents([.year,.month,.day],from:d)
    return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
}
struct Step:Codable,Identifiable,Equatable {
    var id=UUID()
    var kind:String,ref:String,part:String
    init(_ kind:String,_ ref:String,_ part:String=""){self.kind=kind;self.ref=ref;self.part=part}
    var key:String {kind+"|"+ref+"|"+part}
    var word:Bool {modes.contains(kind)}
    func renewed()->Step {Step(kind,ref,part)}
    func valid(_ b:Bank)->Bool {
        switch kind {
        case "Read","Listen","Speak":return b.byID[ref] != nil
        case "Grammar":return b.rules.contains{$0.id==ref}
        case "Talk":return b.talks.contains{$0.id==ref && $0.all.contains{$0.id==part}}
        case "Passage":return b.stories.contains{$0.id==ref}
        case "Ear":return sounds.contains{$0.id==ref}
        case "Money":return figures.contains{$0.id==ref}
        default:return false
        }
    }
}
extension Talk {
    func queue(start:String?=nil)->[Step] {
        let i=turns.firstIndex{$0.id==start} ?? 0
        return turns.dropFirst(i).map{Step("Talk",id,$0.id)}
    }
}
struct Review:Codable {
    var task:Step
    var stage=0,due=Date.distantPast,count=0,misses=0,prompted=0,independent=0,delayed=0,last:Date?
    var lastGrade = -1
    var retained:Bool {stage>=3 && delayed>0 && lastGrade>=2}
    mutating func rate(_ grade:Int,_ now:Date){
        let sameDay = last.map{day($0)==day(now) && due>now} ?? false
        if grade>=2 {
            if let prior=last, now.timeIntervalSince(prior)>=86400 && due<=now {delayed+=1}
            independent+=1
        } else if grade==1 {prompted+=1} else {misses+=1}
        count+=1; last=now;lastGrade=grade
        if grade>=2 && sameDay {return}
        if grade==0 {stage=0;due=now.addingTimeInterval(60);return}
        stage=grade==1 ? max(1,stage-1) : min(intervals.count-1,stage+(grade==3 ? 2:1))
        due=Calendar.current.date(byAdding:.day,value:grade==1 ? 1 : intervals[stage],to:now) ?? now.addingTimeInterval(86400)
    }
}
struct Plan:Codable {
    var title:String,tasks:[Step],total:Int,checkpoint:String,missed=false
    init(_ name:String,_ tasks:[Step],_ checkpoint:String=""){
        self.title=name;self.tasks=tasks;self.total=tasks.count;self.checkpoint=checkpoint
    }
}
struct History:Codable {
    var version=2, practice=[String:Int](), reviews=[String:Review]()
    var shown=Set<String>(),completed=Set<String>(),passed=Set<String>()
    var fresh=[String:Int](), pending=[String:OldReview](), unplaced=Set<String>()
    var plan:Plan?, paused:Plan?, legacyPlan:Plan?, legacyTalk:Step?
    var slow=false, batch=5, limit=10, length=15, hints=true, overrideDay=""
    var lastID:UUID?
    var suspended:[Plan]?
    var current:Step? {plan?.tasks.first}
    var reviewed:Set<String>{Set(reviews.values.filter{$0.task.word}.map{$0.task.ref})}
    var learned:Set<String>{Set(reviews.values.filter{$0.task.word && $0.retained}.map{$0.task.ref})}
    func due(_ now:Date)->[Step]{
        reviews.values.filter{$0.due<=now}.sorted{($0.due,$0.task.key)<($1.due,$1.task.key)}.map{$0.task.renewed()}
    }
    func allowance(_ now:Date)->Int{overrideDay==day(now) ? Int.max:max(0,limit-(fresh[day(now)] ?? 0))}
    func dueIDs(_ now:Date)->Set<String>{Set(due(now).filter{$0.word}.map{$0.ref})}
    var tough:Set<String>{Set(reviews.values.filter{$0.task.word && ($0.lastGrade==0 || $0.misses>=2)}.map{$0.task.ref})}
    func validate(_ b:Bank)throws {
        try require(version==2 && (1...15).contains(batch) && (0...100).contains(limit) && [15,45].contains(length),"Incompatible progress or settings")
        for item in [plan,paused,legacyPlan].compactMap({$0}) + (suspended ?? []){
            try require(item.total>=item.tasks.count && item.total<=1000000 && item.tasks.allSatisfy{$0.valid(b)},"An activity in this save needs a different curriculum.")
        }
        try require(shown.isSubset(of:Set(b.byID.keys)) && (legacyTalk?.valid(b) ?? true),"Unknown study item in save")
        try require(passed.isSubset(of:Set(b.stories.map{$0.id})) && completed.isSubset(of:Set(b.talks.map{$0.id})),"Unknown completion in save")
        for (k,r) in reviews {
            try require(k==r.task.key && r.task.valid(b) && intervals.indices.contains(r.stage) && [r.count,r.misses,r.independent,r.prompted,r.delayed].allSatisfy{(0...1000000000).contains($0)},"Invalid review record. Restore a backup.")
        }
        try require(practice.values.allSatisfy{(0...1000000000).contains($0)} && fresh.values.allSatisfy{(0...1000000000).contains($0)},"Invalid daily totals")
    }
    static func migrated(_ old:OldHistory,_ b:Bank,_ now:Date)->History {
        var h=History();h.practice=old.practice
        for (key,value) in old.reviews {
            let p=key.split(separator:"-",maxSplits:1)
            guard p.count==2,let mode=Int(p[0]),modes.indices.contains(mode),let id=b.legacyID(String(p[1])),intervals.indices.contains(value.stage),value.count>=0 else {h.pending[key]=value;continue}
            if (b.forms[String(p[1])]?.count ?? 0)>1 {h.pending[key]=value}
            let item=Step(modes[mode],id)
            h.reviews[item.key]=Review(task:item,stage:value.stage,due:value.due,count:value.count)
            h.shown.insert(id)
        }
        for name in old.completed {
            if let t=b.talks.first(where:{$0.title==name}){h.completed.insert(t.id)} else {h.unplaced.insert(name)}
        }
        if b.talks.indices.contains(old.scene) {
            let t=b.talks[old.scene]
            if t.turns.indices.contains(old.turn){h.legacyTalk=Step("Talk",t.id,t.turns[old.turn].id)}
        }
        if decks.indices.contains(old.deck),modes.indices.contains(old.mode) {
            let items=b.legacyLists[old.deck].compactMap{b.legacyID($0)}.map{Step(modes[old.mode],$0)}
            let due=items.filter{(h.reviews[$0.key]?.due ?? .distantFuture)<=now}.sorted{(h.reviews[$0.key]?.due ?? now)<(h.reviews[$1.key]?.due ?? now)}
            h.legacyPlan=Plan(decks[old.deck]+" · "+modes[old.mode],Array(due.prefix(15))+Array(items.filter{h.reviews[$0.key]==nil}.prefix(5)))
        }
        return h
    }
    func remaining(_ b:Bank)->[String] {
        let known=reviewed
        return b.path.filter{!known.contains($0)}
    }
    func complete(_ lesson:Lesson)->Bool{Set(lesson.words).isSubset(of:reviewed)}
    func daily(_ b:Bank,_ now:Date,reviewOnly:Bool=false)->Plan {
        let long=length==45
        var tasks=Array(due(now).prefix(long ? 36:10))
        if reviewOnly{return Plan("Due review",tasks)}
        let intro=sounds.filter{reviews[Step("Ear",$0.id).key]==nil}
        tasks += intro.map{Step("Ear",$0.id)}
        let optional=Set(b.lessons.filter{$0.group=="B"}.flatMap{$0.words})
        let missing=remaining(b).filter{!optional.contains($0)}
        let new=Array(missing.prefix(min(batch*(long ? 2:1),allowance(now))))
        tasks += new.map{Step("Read",$0)}
        let pool=reviewed.union(new)
        if !intro.isEmpty{tasks.append(Step("Grammar","build-hello"))}
        let newDrills=b.drills(for:new)
        tasks+=newDrills
        if pool.count>=15{
            let familiesReady=pool.count<30 ? [1]:Array(1...families.count)
            let labs=b.rules.filter{$0.style>0 && familiesReady.contains($0.family)}
            let pending=labs.filter{reviews[Step("Grammar",$0.id).key]==nil}
            let next=pending.isEmpty ? labs.sorted{a,c in
                (reviews[Step("Grammar",a.id).key]?.last ?? .distantPast) < (reviews[Step("Grammar",c.id).key]?.last ?? .distantPast)
            }:pending
            if let f=next.first?.family{
                tasks+=next.filter{$0.family==f}.prefix(long ? 6:2).map{Step("Grammar",$0.id)}
            }
        }
        if pool.count>40 {
            let level=pool.count>500 ? 3 : pool.count>300 ? 2 : 1
            let support=b.rules.filter{$0.style==0 && $0.level<=level && $0.id != "if-the-client-is-free" && !$0.id.hasPrefix("unit-")}
            let more=support.filter{reviews[Step("Grammar",$0.id).key]==nil}
            tasks+=more.prefix(long ? 3:1).map{Step("Grammar",$0.id)}
        }
        let ready=b.path.filter{pool.contains($0)}
        for mode in ["Listen","Speak"] {
            let unseen=ready.filter{reviews[Step(mode,$0).key]==nil}
            tasks += unseen.prefix(long ? 6:1).map{Step(mode,$0)}
        }
        let sequence=["first-introductions","a-cup-of-tea","family-photo","what-time-is-class","a-call-home","where-are-you-from","at-university","ask-for-a-repeat","buying-fruit","a-rainy-morning","lunch-order","finding-the-station"]
        var scenes=sequence.compactMap{name in b.talks.first{$0.id==name}}
        scenes += b.talks.filter{!$0.biz && !sequence.contains($0.id)}
        let unfinished=scenes.filter{!completed.contains($0.id)}
        let eligible=unfinished.isEmpty ? scenes.sorted {a,bTalk in
            func last(_ t:Talk)->Date{
                t.turns.compactMap{reviews[Step("Talk",t.id,$0.id).key]?.last}.max() ?? .distantPast
            }
            return last(a)<last(bTalk)
        }:unfinished
        for t in eligible.prefix(long ? 2:1){tasks+=t.queue()}
        let available=b.stories.filter{$0.id != "B" && !passed.contains($0.id) && reviews[Step("Passage",$0.id).key]==nil}
        if let s=available.first(where:{Set(b.matches($0.id).map{$0.id}).isSubset(of:pool)}){tasks.append(Step("Passage",s.id))}
        else if long,let s=available.first{tasks.append(Step("Passage",s.id))}
        var seen=Set<String>()
        return Plan("\(length) minute practice",tasks.filter{seen.insert($0.key).inserted})
    }
    func checkpoint(_ s:Story,_ b:Bank)->Plan {
        let list=b.matches(s.id), strideSize=max(1,list.count/6)
        var items=[Step]()
        for i in 0..<min(6,list.count){let w=list[min(list.count-1,(i+1)*strideSize-1)];items.append(Step(modes[i%modes.count],w.id))}
        if let last=list.last,items.last?.ref != last.id{items.append(Step("Listen",last.id))}
        if s.id=="B"{items+=figures.map{Step("Money",$0.id)}}
        let checks=[
            "F100":["i-read"],"F250":["cause-and-result"],"F500":["a-state-in-a-place"],
            "F750":["contrast"],"F1000":["an-appearance"],"H1":["a-question","count-people","a-date"],
            "H2":["compare","result","experience"],"H3":["object-moved","passive","only-if"],"B":["if-the-client-is-free"]
        ]
        items+=(checks[s.id] ?? []).map{Step("Grammar",$0)}
        items.append(Step("Passage",s.id))
        return Plan(s.title,items,s.id)
    }
    mutating func start(_ p:Plan){
        if let prev=plan,!prev.tasks.isEmpty {
            if let prior=paused {suspended=(suspended ?? [])+[prior]}
            paused=prev
        }
        if legacyPlan?.tasks.first?.id==p.tasks.first?.id {legacyPlan=nil}
        if let saved=legacyTalk,p.tasks.first?.key==saved.key {legacyTalk=nil}
        plan=p
    }
    mutating func swap(){
        guard let hold=paused else{return}
        if current==nil {paused=suspended?.popLast()} else {paused=plan}
        plan=hold
    }
    mutating func branch(_ t:Talk) {
        guard let i=current,i.kind=="Talk",i.ref==t.id,!t.branch.isEmpty,let p=plan,!p.tasks.contains(where:{$0.ref==t.id && $0.part==t.branch.first?.id}) else{return}
        let items=t.branch.map{Step("Talk",t.id,$0.id)}
        let index=(p.tasks.lastIndex(where:{$0.kind=="Talk" && $0.ref==t.id}) ?? 0)+1
        plan?.tasks.insert(contentsOf:items,at:index);plan?.total+=items.count
    }
    @discardableResult mutating func rate(_ item:Step,_ grade:Int,_ now:Date,_ b:Bank)->Bool{
        guard (0...3).contains(grade),current==item,lastID != item.id else{return false}
        if item.word {
            if !reviewed.contains(item.ref){fresh[day(now),default:0]+=1}
            shown.insert(item.ref)
        }
        reviews[item.key,default:Review(task:item)].rate(grade,now)
        practice[day(now),default:0]+=1;lastID=item.id
        plan?.tasks.removeFirst()
        if grade<2 {plan?.missed=true}
        if item.kind=="Talk",let t=b.talks.first(where:{$0.id==item.ref}),t.turns.allSatisfy({(reviews[Step("Talk",t.id,$0.id).key]?.lastGrade ?? 0)>0}) {
            completed.insert(item.ref)
        }
        if let p=plan,p.tasks.isEmpty,!p.checkpoint.isEmpty,!p.missed{passed.insert(p.checkpoint)}
        return true
    }
}

struct Store {
    let root:URL
    var file:URL{root.appendingPathComponent("Study-v2.json")}
    var old:URL{root.appendingPathComponent("Study.json")}
    var backups:URL{root.appendingPathComponent("Backups")}
    func read(_ data:Data,_ bank:Bank)throws->History{
        let state=try JSONDecoder().decode(History.self,from:data)
        try state.validate(bank);return state
    }
    func load(_ bank:Bank,interrupt:Bool=false)throws->History {
        let fm=FileManager.default
        try fm.createDirectory(at:root,withIntermediateDirectories:true)
        if fm.fileExists(atPath:file.path){return try read(Data(contentsOf:file),bank)}
        guard fm.fileExists(atPath:old.path) else{return History()}
        let data=try Data(contentsOf:old)
        try fm.createDirectory(at:backups,withIntermediateDirectories:true)
        let backup=backups.appendingPathComponent("Legacy-"+digest(data)+".json")
        if !fm.fileExists(atPath:backup.path){try data.write(to:backup,options:.atomic)}
        let copy=try Data(contentsOf:backup)
        try require(copy==data,"Could not verify the legacy backup.")
        let state=History.migrated(try JSONDecoder().decode(OldHistory.self,from:data),bank,Date())
        if interrupt{throw Fault("Interrupted before atomic write")}
        try state.validate(bank);try save(state);return state
    }
    func save(_ state:History)throws{
        try JSONEncoder().encode(state).write(to:file,options:.atomic)
    }
    @discardableResult func backup()throws->URL{
        try FileManager.default.createDirectory(at:backups,withIntermediateDirectories:true)
        let out=backups.appendingPathComponent("Study-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString.prefix(6)).json")
        try FileManager.default.copyItem(at:file,to:out)
        return out
    }
    func restore(_ url:URL,_ bank:Bank)throws->History{
        let data=try Data(contentsOf:url)
        let h:History
        if let legacy=try? JSONDecoder().decode(OldHistory.self,from:data){h=History.migrated(legacy,bank,Date());try h.validate(bank)}
        else {h=try read(data,bank)}
        if FileManager.default.fileExists(atPath:file.path){try backup()}
        try save(h);return h
    }
}
