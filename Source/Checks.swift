import Foundation

enum Checks {
    static func run(_ b:Bank)throws {
        let fm=FileManager.default
        let root=fm.temporaryDirectory.appendingPathComponent("LinguaQA-"+UUID().uuidString)
        defer{try? fm.removeItem(at:root)}
        let store=Store(root:root)
        var checks=0
        func test(_ ok:Bool,_ what:String)throws{
            try require(ok,"Failed: "+what); checks+=1
        }
        func rejects(_ name:String,_ body:() throws ->Void)throws{
            var rejected=false
            do{try body()}catch{rejected=true}
            try test(rejected,name)
        }
        var state=try store.load(b)
        try test(state.reviews.isEmpty && state.plan==nil,"fresh")
        try test(b.legacyLists.map{$0.count}==[153,100,50],"legacy decks")
        try test(b.words.filter{$0.old}.count>=257 && Set(b.words.filter{$0.old}.map{$0.h}).count==257,"old words")
        try test(b.ranks.count==1000 && Set(b.ranks).count==1000 && Set(b.rows).count==988 && Set(b.rows).intersection(b.ranks).count==525 && b.forms.count==1502,"source snapshots")
        try test(b.rows.first=="爱" && b.rows.last=="做客" && b.ranks.last=="酒吧","boundaries")
        try rejects("rank gap"){try verifySources(Array(b.ranks.dropLast()),b.rows)}
        try rejects("rank repeat"){try verifySources([b.ranks[1]]+b.ranks.dropFirst(),b.rows)}
        try rejects("HSK swapped"){try verifySources(b.ranks,Array(b.rows.reversed()))}
        for (i,n) in [300,200,500].enumerated(){try test(b.matches("H\(i+1)").count==n,"HSK level")}
        try test(["F100","F250","F500","F750","F1000"].flatMap{b.matches($0).map{$0.h}}==b.ranks,"all intervals")
        for (h,ys) in ["得":["de","dé","děi"],"还":["hái","huán"],"长":["cháng","zhǎng"],"只":["zhī","zhǐ"],"过去":["guòqù","guòqù"],"花":["huā","huā"]]{
            try test(b.forms[h]?.map{$0.py}==ys,"polyphones "+h)
        }
        for (s,h) in [("nv3er2","女儿"),("nüer","女儿"),("nǚ’ér","女儿"),("银行","银行"),("yin2hang2","银行"),("yinhang","银行"),("growth","增长"),("daughter","女儿")]{
            try test(b.forms[h]?.contains(where:{$0.lookup.contains(fold(s))})==true,"lookup "+s)
        }
        for w in b.words {
            try test(w.ex[1].unicodeScalars.allSatisfy{$0.value<0x4e00} && !w.py.contains("�") && w.ex[1].count>=w.h.count && b.whereTaught[w.id] != nil,"reading "+w.id)
            for m in modes {try test(Step(m,w.id).valid(b),"link")}
        }
        for f in 1...4 {
            let lab=b.rules.filter{$0.style>0 && $0.family==f}
            try test(lab.map{$0.style}==Array(1...6),"workshop progression")
            try test(lab[2].accepts(lab[2].chunks.joined()) && !lab[2].accepts(lab[2].extra[0]),"repair fixture \(f)")
        }
        for r in b.rules {for a in r.accept {try test(r.accepts(a+"。"),"alternate")}}
        try test(b.rules.contains{$0.accepts("晚上我在家看书")},"time first")
        try test(b.talks.count>=30 && b.talks.filter{$0.biz}.count>=6,"conversation coverage")
        let cal=Calendar.current
        let today=cal.startOfDay(for:Date()),now=today.addingTimeInterval(300)
        for t in b.talks {
            state.start(Plan(t.title,t.queue()));state.branch(t);state.branch(t)
            try test(state.plan?.tasks.count==t.all.count,"branch once")
            for turn in t.all{
                guard let item=state.current else{throw Fault("Missing turn")}
                try test(item.part==turn.id && state.rate(item,2,now,b),"turn path")
            }
            try test(state.current==nil && state.completed.contains(t.id),"completion")
        }
        for s in b.stories {
            let p=state.checkpoint(s,b)
            try test(p.tasks.allSatisfy{$0.valid(b)},"checkpoint links")
            state.start(p)
            for x in p.tasks {try test(state.rate(x,2,now,b),"checkpoint advance")}
            try test(state.passed.contains(s.id),"checkpoint completion")
        }
        try test(figures.map{$0.amount}==[25000000,250000000,20000000,2000000],"integer finance")
        state=History()
        let planned=state.daily(b,now)
        try test(planned.tasks.first?.kind=="Ear" && planned.tasks.filter{$0.kind=="Read"}.count==5,"beginner plan")
        state.start(planned)
        let before=state
        guard let q=state.current else{throw Fault("Empty plan")}
        try test(state.rate(q,0,now,b) && !state.rate(q,2,now,b),"double grade")
        try test(state.due(now).isEmpty && state.due(now.addingTimeInterval(61)).first?.key==q.key,"minute")
        try store.save(state)
        let back=try store.load(b)
        try test(back.current==state.current && back.reviews[q.key]?.count==1,"restart")
        try store.save(before)
        try test(try store.load(b).reviews.isEmpty,"undo reload")
        state=History();state.limit=1
        let read=Step("Read","h146"),listen=Step("Listen","h146")
        state.start(Plan("Day",[read,listen]))
        state.rate(read,2,now,b);state.rate(listen,0,now,b)
        try test(state.allowance(now)==0 && state.allowance(today.addingTimeInterval(-1))==1,"midnight")
        try test(state.due(now.addingTimeInterval(62)).map{$0.kind}==["Listen"],"modes")
        try test(state.due(now.addingTimeInterval(7*86400)).count==2,"absence")
        state.start(Plan("Nested",[Step("Speak","h1")]))
        state.start(Plan("Inspect",[Step("Listen","h3")]))
        state.swap();try test(state.current?.ref=="h1","pause and resume")
        try test(state.daily(b,now,reviewOnly:true).tasks.isEmpty,"no new in review")
        var traversal=History()
        for l in b.lessons {
            let p=Plan(l.title,l.words.map{Step("Read",$0)})
            traversal.start(p)
            for x in p.tasks {try test(traversal.rate(x,2,now,b),"lesson link")}
            try test(traversal.complete(l),"lesson completion")
        }
        try test(traversal.remaining(b).isEmpty && traversal.due(now.addingTimeInterval(172800)).count==b.words.count,"end and continued review")
        let legacy=Store(root:root.appendingPathComponent("old"))
        try fm.createDirectory(at:legacy.root,withIntermediateDirectories:true)
        let fixture=OldHistory(reviews:["0-你":OldReview(stage:6,due:now,count:24),"2-得":OldReview(stage:2,due:today,count:2),"1-未知":OldReview(stage:1,due:now,count:3)],practice:["2025-3-1":12],completed:["Discuss a company","Unknown title"],deck:1,mode:1,scene:7,turn:1)
        let data=try JSONEncoder().encode(fixture)
        try data.write(to:legacy.old)
        try rejects("interrupted migration"){_ = try legacy.load(b,interrupt:true)}
        let x=try legacy.load(b),y=try legacy.load(b)
        try test((try Data(contentsOf:legacy.old))==data && x.reviews.count==2 && y.reviews.count==2 && x.pending.count==2,"recoverable migration")
        try test(try fm.contentsOfDirectory(atPath:legacy.backups.path).count==1,"single backup")
        let r=x.reviews[read.key]
        try test(r?.due==now && r?.stage==6 && r?.count==24 && x.practice==fixture.practice,"legacy dates and counts")
        try test(x.legacyPlan?.tasks.first?.kind=="Listen" && x.legacyTalk?.part==b.talks[7].turns[1].id && x.completed.contains(b.talks[8].id) && x.unplaced.contains("Unknown title"),"legacy resume")
        let backup=try legacy.backup()
        try Data("{".utf8).write(to:legacy.file)
        try rejects("corrupt blocked"){_ = try legacy.load(b)}
        try rejects("bad import"){_ = try legacy.restore(legacy.file,b)}
        try test(try legacy.restore(backup,b).reviews.count==2,"verified restore")
        try test(try Data(contentsOf:legacy.old)==data,"source intact")
        try test(!voiceAvailable("LinguaMissingVoice"),"nonexistent voice detection")
        try test(b.syllabus.count==73 && Set(b.syllabus.map{$0.page})==Set(383...391),"syllabus sections")
        for group in b.syllabus {
            try test(group.ids.allSatisfy{Step("Grammar",$0).valid(b)},"syllabus practice")
        }
        for (row,level) in [(1,1),(300,1),(301,2),(500,2),(501,3),(1000,3)] {
            try test(b.byID["h"+String(row)]?.level==level,"numbered row boundary")
        }
        for w in b.words where (b.forms[w.h]?.count ?? 0)>1 {
            try test(b.audio(w)==w.ex[0],"polyphonic audio uses the sentence")
        }
        for t in b.talks{
            var conversation=History()
            conversation.start(Plan(t.title,t.queue()))
            for step in t.queue(){
                guard let actual=conversation.current else{throw Fault("Missing main turn")}
                try test(actual.key==step.key && conversation.rate(actual,2,now,b),"main turn without optional path")
            }
            try test(conversation.completed.contains(t.id) && conversation.current==nil,"unbranched completion")
        }
        var limited=History()
        limited.limit=3;limited.batch=8;limited.length=45
        try test(limited.daily(b,now).tasks.filter{$0.kind=="Read"}.count==3,"daily allowance")
        limited.overrideDay=day(now)
        try test(limited.daily(b,now).tasks.filter{$0.kind=="Read"}.count==16 && limited.allowance(now.addingTimeInterval(172800))==3,"override expires")
        limited.shown.insert(read.ref)
        try test(limited.learned.isEmpty && limited.reviewed.isEmpty && limited.due(now).isEmpty,"exposure alone")
        var review=Review(task:read)
        review.rate(1,now)
        try test(review.prompted==1 && review.stage==1 && !review.retained,"prompted")
        let deadline=review.due
        review.rate(3,now.addingTimeInterval(2))
        try test(review.due==deadline && review.stage==1 && !review.retained,"same day repetition")
        review.rate(3,now.addingTimeInterval(172800))
        try test(review.delayed==1 && review.retained && review.stage==3,"delayed success")
        review.rate(0,now.addingTimeInterval(172805))
        try test(!review.retained && review.stage==0 && review.misses==1,"lapse")
        var missed=History()
        for s in b.stories {
            let p=missed.checkpoint(s,b)
            missed.start(p)
            for (i,item) in p.tasks.enumerated(){missed.rate(item,i==0 ? 1:2,now,b)}
            try test(!missed.passed.contains(s.id),"help blocks checkpoint")
        }
        let restored=try legacy.load(b)
        try test(restored.pending["2-得"]?.count==2 && b.forms["得"]?.filter{restored.reviewed.contains($0.id)}.count==1,"one sense migrated")
        var invalid=History();invalid.plan=Plan("Unlinked",[Step("Read","missing")])
        try rejects("unknown task"){try invalid.validate(b)}
        invalid=History();invalid.limit = -1
        try rejects("invalid cap"){try invalid.validate(b)}
        let unreadable=Store(root:root.appendingPathComponent("broken"))
        try fm.createDirectory(at:unreadable.root,withIntermediateDirectories:true)
        let broken=Data("{".utf8)
        try broken.write(to:unreadable.old)
        try rejects("damaged legacy data"){_=try unreadable.load(b)}
        try test(try Data(contentsOf:unreadable.old)==broken && !fm.fileExists(atPath:unreadable.file.path),"preserve damaged file")
        try rejects("missing course"){_=try Bank(unreadable.root)}
        print("PASS \(checks) assertions · \(b.words.count) senses · \(b.lessons.count) lessons · \(b.talks.count) dialogues · \(b.rules.count) drills · \(b.stories.count) readings")
    }
}
