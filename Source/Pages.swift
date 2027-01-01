import SwiftUI

struct Today:View {
    @EnvironmentObject var s:Study
    var body:some View{
        let h=s.h, due=h.due(s.clock), fresh=h.remaining(s.b), intro=h.reviews[Step("Ear","hello").key]==nil
        let resume=h.current != nil
        label(s.clock.formatted(date:.complete,time:.omitted))
        VStack(alignment:.leading,spacing:18){
            HStack{
                VStack(alignment:.leading,spacing:8){
                    Text(resume ? h.plan?.title ?? "Continue" : intro ? "Your first greeting" : fresh.isEmpty ? "Keep it in rotation" : "Your next practice").font(.system(size:26,weight:.medium,design:.serif)).foregroundStyle(jade)
                    if resume,let p=h.plan {note("\(p.total-p.tasks.count) of \(p.total) steps done. Pick up exactly here.")}
                    else if intro{note("Start by ear. Listen for two syllables, try a few tones, then greet someone. No typing needed.")}
                    else {note("Review, learn, change a sentence and try a conversation. Pause whenever you like.")}
                }
                Spacer()
                if intro{Text("你好").font(.system(size:48,weight:.medium)).foregroundStyle(jade).padding(8)}
            }
            if !resume {
                Picker("Plan",selection:s.bind(\.length)){Text("15 min").tag(15);Text("45 min").tag(45)}.pickerStyle(.segmented).frame(width:200)
            }
            HStack(spacing:16){
                Button(resume ? "Resume practice" : intro ? "Start listening" : "Begin practice"){
                    if resume{s.resume()}else{s.start(h.daily(s.b,Date()))}
                }.buttonStyle(Primary()).keyboardShortcut(.defaultAction)
                if !due.isEmpty {Button("Review only (\(due.count))"){s.start(h.daily(s.b,Date(),reviewOnly:true))}}
            }
        }.panel(26)
        if h.allowance(s.clock)==0{Button("Allow extra words today"){s.update{$0.overrideDay=day(Date())}}}
        if let plan=h.paused{Button("Return to \(plan.title) · \(plan.tasks.count) left"){s.swap()}}
        HStack(spacing:12){
            Stat(name:"Due across modes",value:String(due.count))
            Stat(name:"New today",value:"\(h.fresh[day(s.clock)] ?? 0) / \(h.overrideDay==day(s.clock) ? "open":String(h.limit))")
            Stat(name:"Retained senses",value:String(h.learned.count))
        }
        if let next=fresh.first,let l=s.b.lessons.first(where:{$0.words.contains(next)}) {
            VStack(alignment:.leading,spacing:10){
                label((l.group=="B" ? "Optional · ":"Learn next · ")+groupName(l.group))
                Text(l.title).font(.title2)
                ProgressView(value:Double(h.reviewed.count),total:Double(s.b.words.count))
                note("\(h.reviewed.count) of \(s.b.words.count) senses attempted. Checkpoints and conversations have their own records.")
                Button("View course"){s.go(1)}
            }.panel()
        }
        if let story=s.b.stories.first(where:{story in
            !h.passed.contains(story.id) && Set(s.b.matches(story.id).map{$0.id}).isSubset(of:h.reviewed)
        }) {
            Button("Ready for a check · "+groupName(story.id)+" · "+story.title){s.start(h.checkpoint(story,s.b))}
        }
        if h.legacyPlan != nil || h.legacyTalk != nil {
            label("From your original course")
            if let p=h.legacyPlan,!p.tasks.isEmpty {Button("Resume "+p.title){s.start(p)}}
            if let step=h.legacyTalk,let t=s.b.talks.first(where:{$0.id==step.ref}){Button("Continue "+t.title){s.study(t.title,t.queue(start:step.part))}}
        }
    }
}
struct Stat:View{
    var name:String,value:String
    var body:some View{
        VStack(alignment:.leading,spacing:5){Text(value).font(.system(size:24,weight:.medium,design:.serif)).foregroundStyle(jade);note(name)}.panel(16)
    }
}
func groupName(_ g:String)->String{
    ["F100":"Ranks 1–100","F250":"Ranks 101–250","F500":"Ranks 251–500","F750":"Ranks 501–750","F1000":"Ranks 751–1000","H1":"HSK 1","H2":"HSK 2","H3":"HSK 3 bridge","F":"Subtitle vocabulary","B":"Business"][g] ?? "Frequency · "+String(g.dropFirst())
}
struct Course:View {
    @EnvironmentObject var s:Study
    @State var section="Learn"
    @State var group=""
    @State var mode="Read"
    var body:some View{
        Picker("",selection:$section){ForEach(["Learn","Sounds","Checkpoints","Business"],id:\.self){Text($0)}}.labelsHidden().pickerStyle(.segmented)
        switch section{
        case "Sounds":
            note("Hear each contrast, repeat it and check your ear. Put the greeting together in the final exercise.")
            Button("Start sound lesson"){s.study("Sound foundations",sounds.map{Step("Ear",$0.id)}+[Step("Grammar","build-hello")])}.buttonStyle(Primary())
            ForEach(sounds){a in HStack{Play(a.sample[0]);Text(a.title).font(.headline);Spacer();Button("Practice"){s.study(a.title,[Step("Ear",a.id)])}}.panel(12)}
        case "Checkpoints":
            note("Each check samples a band, then adds a grammar task and a new passage. Try the full interval in Word Bank. A clean run earns the check.")
            ForEach(s.b.stories){story in
                VStack(alignment:.leading,spacing:10){
                    label(groupName(story.id)+(s.h.passed.contains(story.id) ? "   ✓ Passed":""))
                    Text(story.title).font(.title2)
                    let ids=Set(s.b.matches(story.id).map{$0.id})
                    let tried=story.id.hasPrefix("F") ? Set(s.b.matches(story.id).map{$0.h}).intersection(Set(s.h.reviewed.compactMap{s.b.byID[$0]?.h})).count : ids.intersection(s.h.reviewed).count
                    note("\(tried) of \(ids.count) reference entries attempted")
                    HStack{Button("Take check"){s.start(s.h.checkpoint(story,s.b))}.buttonStyle(Primary());Button("Just the passage"){s.study(story.title,[Step("Passage",story.id)])};Button("Word list"){s.bankFilter=story.id;s.query="";s.go(4)}}
                }.panel()
            }
        case "Business":
            VStack(alignment:.leading,spacing:12){
                label("Finance · optional")
                Text("万 and 亿").font(.title)
                note("万 groups ten thousand. 亿 groups a hundred million. Multiply by the unit, then check the currency. All company figures are fictional.")
                Button("Practice amounts"){s.study("Amounts in yuan",figures.map{Step("Money",$0.id)})}.buttonStyle(Primary())
                HStack{Button("Business words"){s.query="";s.bankFilter="B";s.go(4)};Button("Client conversations"){s.go(3)}}
            }.panel()
            ForEach(figures){f in HStack{Text(f.id).font(.title2);Spacer();Text(f.amount.formatted()).monospacedDigit();Play(f.spoken[0])}.panel(14)}
        default:
            let next=s.h.remaining(s.b).first
            let selected=group.isEmpty ? (s.b.lessons.first{$0.words.contains(next ?? "")}?.group ?? "H1"):group
            let known=s.h.reviewed
            let list=s.b.lessons.filter{$0.group==selected}
            HStack{
                Picker("Path",selection:Binding(get:{selected},set:{group=$0})){
                    ForEach(["H1","H2","H3","F","B"],id:\.self){Text(groupName($0)).tag($0)}
                }.frame(maxWidth:285)
                Spacer()
                Picker("Practice",selection:$mode){ForEach(modes,id:\.self){Text($0)}}.labelsHidden().pickerStyle(.segmented).frame(width:205)
            }
            note("Learn in order or revisit any set. Start in Read, then try listening and speaking without the text. The optional business strand and subtitle extension are enrichment. Some film language is mature.")
            Button("Next \(s.h.batch) words"){let more=Array(s.h.remaining(s.b).prefix(s.h.batch));s.study("Learn · "+mode,more.map{Step(mode,$0)}+s.b.drills(for:more))}.disabled(next==nil)
            LazyVStack(spacing:9){
                ForEach(Array(list.enumerated()),id:\.element.id){n,l in
                    let done=Set(l.words).intersection(known).count
                    HStack(spacing:14){
                        Text(String(format:"%02d",n+1)).font(.title3.monospacedDigit()).foregroundStyle(clay)
                        VStack(alignment:.leading,spacing:6){
                            Text(l.title).font(.headline)
                            Text(l.words.compactMap{s.b.byID[$0]?.h}.joined(separator:"   ")).font(.system(size:17)).foregroundStyle(jade)
                        }
                        Spacer()
                        Text("\(done)/\(l.words.count)").foregroundStyle(muted)
                        Button(done==l.words.count ? "Practice":"Start"){s.study(l.title,l.words.map{Step(mode,$0)}+[Step("Grammar",l.drill)])}
                    }.panel(15)
                }
            }.id(selected)
        }
    }
}
struct Builder:View{
    @EnvironmentObject var s:Study
    @State var f=1
    @State var level=0
    @State var byTopic=false
    var body:some View{
        Picker("Family",selection:$f){ForEach(1...4,id:\.self){i in Text(["Frame","Actions","Logic","Aspect"][i-1]).tag(i)}}.labelsHidden().pickerStyle(.segmented)
        let rules=s.b.rules.filter{$0.family==f}
        let lab=rules.filter{$0.style>0}
        VStack(alignment:.leading,spacing:12){
            label("Workshop   /   \(f) of \(families.count)")
            Text(families[f-1]).font(.system(size:25,design:.serif)).foregroundStyle(jade)
            if let r=rules.first{Sample(r.model);note(r.why)}
            note(["Subject 主语  →  Time 时间  →  Place 地点  →  Verb 动词  →  Object 宾语","Means 方式  →  Movement 移动  →  Purpose 目的","Cause 原因  →  Result 结果    •    Condition 条件  →  Consequence 结果","Time 时间  →  Action 动作  →  Result 结果  •  Aspect 体"][f-1])
            Button("Begin workshop"){s.study(families[f-1],lab.map{Step("Grammar",$0.id)})}.buttonStyle(Primary())
            note("Arrange, swap, repair, change the time or polarity, answer aloud, then make your own.")
        }.panel()
        HStack{
            Picker("Browse",selection:$byTopic){
                Text("This family").tag(false)
                Text("Syllabus").tag(true)
            }.labelsHidden().pickerStyle(.segmented).frame(width:230).onChange(of:byTopic){_,isTopic in if isTopic && level==4{level=0}}
            Spacer()
            Picker("Level",selection:$level){
                Text("All").tag(0)
                ForEach(1...3,id:\.self){i in Text("HSK "+String(i)).tag(i)}
                if !byTopic {Text("Enrichment").tag(4)}
            }.frame(width:173)
        }
        if byTopic{
            note("Practice by syllabus topic across all four families. Page numbers refer to the printed 2025 syllabus. Some topics build on earlier levels.")
            LazyVStack(spacing:9){
                ForEach(s.b.syllabus.filter{level==0 || $0.level==level}){g in
                    VStack(alignment:.leading,spacing:9){
                        label("HSK \(g.level)    /    p. \(g.page)")
                        Text(g.title).font(.headline)
                        HStack{
                            let done=g.ids.filter{s.h.reviews[Step("Grammar",$0).key] != nil}.count
                            note("\(done) of \(g.ids.count) tried")
                            Spacer()
                            Button("Practice topic"){s.study(g.title,g.ids.map{Step("Grammar",$0)})}
                        }
                    }.panel(16)
                }
            }.id(level)
        }else{
        if !rules.contains(where:{$0.style==0 && (level==0 || $0.level==level)}){note("Select All or a different level to see examples for this family.")}
        LazyVStack(spacing:8){
            ForEach(rules.filter{$0.style==0 && (level==0 || $0.level==level)}){r in
                HStack{
                    Play(r.model[0])
                    VStack(alignment:.leading,spacing:4){Text(r.title).font(.headline);Text(r.model[0]).foregroundStyle(jade).font(.system(size:17))}
                    Spacer()
                    if s.h.reviews[Step("Grammar",r.id).key] != nil{Image(systemName:"checkmark.circle").foregroundStyle(jade)}
                    Button("Build"){s.study(r.title,[Step("Grammar",r.id)])}
                }.panel(13)
            }
        }.id("\(f)-\(level)")
        }
    }
}
struct Conversations:View{
    @EnvironmentObject var s:Study
    @State var selection="All"
    var body:some View{
        note("Listen, ask for a repeat, then answer aloud. Compare a model and rate your own reply. No microphone or speech recognition.")
        Picker("",selection:$selection){ForEach(["All","Everyday","Business"],id:\.self){Text($0)}}.labelsHidden().pickerStyle(.segmented)
        LazyVStack(spacing:10){
            ForEach(s.b.talks.filter{selection=="All" || $0.biz==(selection=="Business")}){t in
                HStack{
                    VStack(alignment:.leading,spacing:6){
                        Text(t.title).font(.system(size:17,weight:.medium)).foregroundStyle(jade)
                        note((t.biz ? "Business":"Everyday")+"   ·   \(t.turns.count) turns"+(t.choice.isEmpty ? "":"   +   choice"))
                    }
                    Spacer()
                    if s.h.completed.contains(t.id){Image(systemName:"checkmark.circle.fill").foregroundStyle(jade)}
                    Button("Start"){s.study(t.title,t.queue())}
                }.panel(16)
            }
        }
    }
}
struct DictionaryPage:View{
    @EnvironmentObject var s:Study
    @State var sort="Lesson"
    @State var band=0
    @State var pattern=0
    var body:some View{
        let due=s.h.dueIDs(s.clock),hard=s.h.tough,q=fold(s.query),f=s.bankFilter
        let targets=Set(s.b.rules.filter{$0.family==pattern}.map{$0.model[0]})
        let check=Set(s.b.matches(f).map{$0.h})
        let found=s.b.path.compactMap{s.b.byID[$0]}.filter{w in
            if !q.isEmpty && !(s.b.lookup[w.id]?.contains(q) ?? false){return false}
            if band>0 && w.band != band{return false}
            if pattern>0 && !targets.contains(where:{$0.contains(w.h)}){return false}
            switch f{
            case "All":return true
            case "Due":return due.contains(w.id)
            case "Difficult":return hard.contains(w.id)
            case "Legacy HSK 1":return w.legacy
            case "Ranked":return w.rank>0
            default:return check.contains(w.h) && (f.first != "H" || String(w.level)==String(f.dropFirst()))
            }
        }
        let list=sort=="Lesson" ? found:found.sorted{a,b in
            func key(_ w:Word)->Int{let i=sort=="HSK" ? w.row:w.rank;return i==0 ? Int.max:i}
            return (key(a),a.id)<(key(b),b.id)
        }
        TextField("Search 汉字, English, nǚ, nv3 or tone numbers",text:$s.query).textFieldStyle(.roundedBorder).controlSize(.large)
        HStack{
            Picker("Source",selection:$s.bankFilter){
                ForEach(["All","Due","Difficult","Legacy HSK 1","Ranked"]+s.b.stories.map{$0.id},id:\.self){g in
                    Text(["All","Due","Difficult","Legacy HSK 1","Ranked"].contains(g) ? g:groupName(g)).tag(g)
                }
            }.labelsHidden()
            Picker("Band",selection:$band){Text("Any rank").tag(0);ForEach(1...10,id:\.self){i in Text("\(100*i-99)–\(100*i)").tag(i)}}.labelsHidden().frame(width:111)
            Picker("Pattern",selection:$pattern){Text("Any pattern").tag(0);ForEach(1...4,id:\.self){i in Text(families[i-1]).tag(i)}}.labelsHidden()
            Picker("Sort",selection:$sort){ForEach(["Lesson","Rank","HSK"],id:\.self){Text($0)}}.frame(width:135)
        }
        HStack{note("\(list.count) · Senses     \(Set(list.compactMap{$0.rank>0 ? $0.rank:nil}).count) · Ranks");Spacer()
            Button("Clear"){s.query="";s.bankFilter="All";band=0;pattern=0}
            if !list.isEmpty{Button("Practice list"){s.study("Word Bank",list.map{Step("Read",$0.id)})}}
        }
        ScrollView{
            LazyVStack(spacing:6){
                if list.isEmpty{note("No matches. Clear a filter or try another spelling.")}
                ForEach(list){w in
                    HStack(spacing:12){
                        VStack(alignment:.leading,spacing:4){Text(w.h).font(.system(size:21,weight:.medium)).foregroundStyle(jade);Text(w.py).foregroundStyle(clay)}.frame(width:116,alignment:.leading)
                        VStack(alignment:.leading,spacing:5){Text(w.en).font(.system(size:15,weight:.medium));Text(w.tags).font(.caption).foregroundStyle(muted)}
                        Spacer()
                        Play(s.b.audio(w))
                        Button("Open"){s.showDetail=w}
                    }.panel(12)
                }
            }.padding(1)
        }.id("\(f)\(q)\(sort)\(band)\(pattern)")
    }
}
struct WordContent:View{
    @EnvironmentObject var s:Study
    var w:Word
    var body:some View{
        VStack(alignment:.leading,spacing:13){
            Sample([w.h,w.py,w.en],true,40,s.b.audio(w))
            if s.b.contextual(w){note("Audio uses this reading in a full sentence.")}
            note(w.pos+(w.cl.isEmpty ? "":"   ·   Counter "+w.cl)+"   ·   "+w.tags)
            Divider()
            Sample(w.ex)
            if !w.note.isEmpty {note(w.note)}
            if let u=s.b.usage[w.h],u[0] != w.ex[0],s.b.legacyID(w.h)==w.id {Sample(u,true,19)}
        }
    }
}
struct WordSheet:View {
    @EnvironmentObject var s:Study
    var w:Word
    var body:some View{
        VStack(alignment:.leading,spacing:16){
            HStack{label("Word Bank");Spacer();Button("Done"){s.stop();s.showDetail=nil}.keyboardShortcut(.cancelAction)}
            ScrollView{
                VStack(alignment:.leading,spacing:15){
                    WordContent(w:w)
                    if let lesson=s.b.lessons.first(where:{$0.words.contains(w.id)}){Button("Lesson · "+lesson.title){s.study(lesson.title,lesson.words.map{Step("Read",$0)}+[Step("Grammar",lesson.drill)])}}
                    ForEach(s.b.stories.filter{s.b.links($0).contains(where:{$0.id==w.id})}){a in Button("Read · "+a.title){s.study(a.title,[Step("Passage",a.id)])}}
                    ForEach((s.b.forms[w.h] ?? []).filter{$0.id != w.id}){alt in Text("Also  \(alt.py) · \(alt.en)");Sample(alt.ex,true,20)}
                }.frame(maxWidth:.infinity,alignment:.leading)
            }
            HStack{ForEach(modes,id:\.self){mode in Button(mode){s.study(w.h,[Step(mode,w.id)])}.buttonStyle(Primary())}}
        }.padding(24).frame(width:535,height:530).background(paper)
    }
}
struct ProgressScreen:View{
    @EnvironmentObject var s:Study
    var body:some View{
        let h=s.h
        HStack{Stat(name:"Introduced",value:String(h.shown.count));Stat(name:"Due attempts",value:String(h.due(s.clock).count));Stat(name:"Retained senses",value:String(h.learned.count))}
        VStack(alignment:.leading,spacing:12){
            label("Recall by activity")
            Grid(alignment:.leading,horizontalSpacing:16,verticalSpacing:10){
                GridRow{Text("Mode");Text("Tried");Text("Prompted");Text("Unaided");Text("Delayed");Text("Due")}.font(.headline)
                ForEach(modes+["Ear","Grammar","Talk","Passage","Money"],id:\.self){m in
                    let a=h.reviews.values.filter{$0.task.kind==m}
                    GridRow{
                        Text(m);Text("\(a.count)");Text("\(a.reduce(0){$0+$1.prompted})");Text("\(a.reduce(0){$0+$1.independent})");Text("\(a.reduce(0){$0+$1.delayed})");Text("\(a.filter{$0.due<=s.clock}.count)")
                    }
                }
            }.monospacedDigit()
            note("Tried counts distinct prompts. Prompted and unaided count attempts. Delayed is an unaided success on a due item at least 24 hours after its previous attempt.")
        }.panel()
        VStack(alignment:.leading,spacing:10){
            label("Coverage")
            ForEach(s.b.stories){story in
                let group=s.b.matches(story.id)
                let set=Set(s.h.reviewed.compactMap{s.b.byID[$0]?.h})
                let seen=h.reviewed
                let count=group.filter{story.id.first=="F" ? set.contains($0.h):seen.contains($0.id)}.count
                HStack{Text(groupName(story.id));Spacer();Text("\(count) / \(group.count)");if h.passed.contains(story.id){Image(systemName:"checkmark.circle")}}
                ProgressView(value:Double(count),total:Double(max(1,group.count)))
            }
            note("\(h.completed.count) of \(s.b.talks.count) conversations completed · \(h.practice.count) practice days")
        }.panel()
        note("Introduced means you revealed a word or attempted it. Due means its scheduled time has arrived. Retained means stage three or higher with a delayed success and a latest unaided rating in at least one mode. A completed conversation has a successful reply for each main turn. A completed set means all its senses have been attempted. These measures do not certify fluency.")
    }
}
struct SettingsScreen:View{
    @EnvironmentObject var s:Study
    var body:some View{
        VStack(alignment:.leading,spacing:15){
            label("Daily practice")
            Stepper("New words per group    \(s.h.batch)",value:s.bind(\.batch),in:1...15)
            Stepper("New words per day    \(s.h.limit)",value:s.bind(\.limit),in:0...100)
            Toggle("Include pronunciation on chunk buttons",isOn:s.bind(\.hints))
            if s.h.overrideDay==day(s.clock){Button("Reinstate limit"){s.update{$0.overrideDay=""}}}
            HStack{Play("你好，我叫小林。");Text("Tingting  ·  nǐ hǎo, wǒ jiào Xiǎolín");Button("Stop audio"){s.stop()}.disabled(s.voice==nil)}
            note("Speech is local. For words with several readings, play the full sentence and follow its tone marks. No sound? Check the Mandarin voice in Accessibility or reveal the text.")
        }.panel().disabled(s.locked)
        VStack(alignment:.leading,spacing:14){
            label("Your data")
            HStack{Button("Back up now"){s.backup()}.disabled(s.locked);Button("Restore…"){s.restore()};Button("Show data folder"){NSWorkspace.shared.open(s.store.root)}}
            HStack{Button("Export progress…"){do{let d=try JSONEncoder().encode(s.h);s.export(d,"Lingua-progress.json")}catch{s.issue=error.localizedDescription}}.disabled(s.locked);Button("Export vocabulary…"){s.export(s.wordsCSV(),"Lingua-words.csv")}}
            note("Restoring replaces the active profile after validation and saves a copy of the previous file. Study.json stays untouched.")
            if !s.h.pending.isEmpty || !s.h.unplaced.isEmpty{
                label("Original records kept for review")
                ForEach(s.h.pending.keys.sorted(),id:\.self){k in Text(k+" · "+String(s.h.pending[k]?.count ?? 0)+" attempts")}
                ForEach(s.h.unplaced.sorted(),id:\.self){Text($0)}
                note("Ambiguous items transfer only to the matching original reading. Unmatched records stay in the portable save.")
            }
        }.panel()
        note("HSK follows the November 2025 syllabus marked July 2026. Legacy HSK 1 keeps the older spellings. Frequency follows Dengdeng’s SUBTLEX-CH dictionary entries from film and TV subtitles. See the enclosed guide for methods, limitations and credits.")
    }
}
