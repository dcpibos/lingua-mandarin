import SwiftUI

struct Session:View{
    @EnvironmentObject var s:Study
    var body:some View{
        let h=s.h
        if let p=h.plan,let step=p.tasks.first{
            HStack{
                label(p.title)
                Spacer()
                Text("\(p.total-p.tasks.count+1) / \(p.total)").monospacedDigit()
                Button("Undo"){s.undo()}.disabled(s.last==nil).keyboardShortcut("z")
            }
            ProgressView(value:Double(p.total-p.tasks.count),total:Double(max(1,p.total)))
            if step.word && !h.reviewed.contains(step.ref) && h.allowance(s.clock)==0 {
                VStack(alignment:.leading,spacing:15){
                    title("Today’s limit reached")
                    note("Your session is saved here. Return tomorrow or explicitly allow more new items today.")
                    Button("Allow more today"){s.update{$0.overrideDay=day(Date())}}
                    Button("Back to Today"){s.go(0)}
                }.panel()
                Spacer()
            }else{
                Attempt(step:step).id(step.id)
            }
        } else {
            VStack(alignment:.leading,spacing:18){
                let check=h.plan?.checkpoint ?? ""
                let missed=h.plan?.missed==true
                label(check.isEmpty ? "Practice complete":missed ? "Checkpoint · keep practicing":"Passed · "+groupName(check))
                title(h.plan?.title ?? "All caught up")
                note(missed ? "Items that needed help are on your review schedule. A miss returns after a minute.":"Your attempts are saved on this Mac.")
                if let p=h.paused{Button("Resume "+p.title){s.swap()}.buttonStyle(Primary())}
                HStack{
                    Button("Today"){s.go(0)}.buttonStyle(Primary())
                    Button("Course"){s.go(1)}
                    Button("Undo last rating"){s.undo()}.disabled(s.last==nil)
                    if let c=s.b.stories.first(where:{$0.id==check}){Button("Try again"){s.start(h.checkpoint(c,s.b))}}
                }
            }.panel()
            Spacer()
        }
    }
}

let swaps=[1:["我晚上在家看书","在家 (at home)","在学校 (at school)"],2:["我坐飞机去上海","上海 (Shanghai)","北京 (Beijing)"],3:["因为下雨所以我没去","下雨 (rain)","我很忙 (I’m busy)"],4:["他正在写报告","报告 (report)","邮件 (email)"]]
let changes=[1:"我晚上在家看书",2:"我去银行见客户",3:"如果下雨我就去",4:"他正在写报告"]
struct Attempt:View{
    @EnvironmentObject var s:Study
    let step:Step
    @State var reveal=false
    @State var quiz=false
    @State var earFlip=false
    @State var quizGloss=false
    @State var help=false
    @State var model=false
    @State var primed=false
    @State var lesson=false
    @State var answer:String?
    @State var order=[Int]()
    @State var tiles=[Int]()
    @State var options=[String]()
    @State var correct:Bool?
    @State var showWords=false
    var old:Review?{s.h.reviews[step.key]}
    var retry:Bool{old?.lastGrade==0}
    var word:Word?{s.b.byID[step.ref]}
    var scene:Talk?{s.b.talks.first{$0.id==step.ref}}
    var turn:Turn?{scene?.all.first{$0.id==step.part}}
    var sound:Sound?{sounds.first{$0.id==step.ref}}
    var rule:Rule?{s.b.rules.first{$0.id==step.ref}}
    var story:Story?{s.b.stories.first{$0.id==step.ref}}
    var amount:Figure?{figures.first{$0.id==step.ref}}
    var earTarget:Line{guard let ear=sound else{return []};return earFlip ? ear.contrast : (retry ? ear.transfer:ear.sample)}
    var auto:String?{
        switch step.kind{
        case "Talk":return turn?.q.first
        case "Passage":return story?.model.first
        case "Ear":return earTarget.first
        case "Grammar":return rule?.style==5 ? rule?.extra.first : nil
        case "Listen":return word.map{context($0) ? $0.ex[0]:$0.h}
        default:return nil
        }
    }
    func context(_ w:Word)->Bool{retry || s.b.contextual(w)}
    func makeQuiz(_ a:Sound){
        earFlip=Bool.random()
        quiz=true;help=false;lesson=false
        options=[retry ? a.transfer[2]:a.sample[2],a.contrast[2]].shuffled()
        s.speak(earTarget[0])
    }
    func prepare(){
        if let r=rule{
            tiles=Array(r.chunks.indices).shuffled()
            if tiles==Array(r.chunks.indices){tiles.reverse()}
        }
        if let t=story{options=t.opts.shuffled()}
        if let f=amount{options=[f.amount,f.amount/10,f.amount*10].shuffled().map{$0.formatted()}}
        if let a=sound,old != nil {makeQuiz(a);return}
        if let w=word{
            let distractors=s.b.words.filter{$0.h != w.h && $0.en != w.en && !w.en.contains($0.en) && !$0.en.contains(w.en) && !$0.en.contains("vulgar") && !$0.en.contains("insult")}
            let choices=Array(Set(distractors.map{$0.en})).shuffled().prefix(2)
            options=([w.en]+Array(choices)).shuffled()
        }
        if let str=auto{s.speak(str)}
    }
    func display(){
        if let w=word,!s.h.shown.contains(w.id){s.update{$0.shown.insert(w.id)}}
        reveal=true
    }
    func choose(_ value:String,_ right:String){
        guard !reveal else{return}
        answer=value;correct=value==right;display()
    }
    func tile(_ n:Int){
        guard !reveal,!order.contains(n) else{return}
        order.append(n)
    }
    func grade(_ value:Int){
        guard reveal else{return}
        s.rate(step,value)
    }
    var body:some View{
        VStack(spacing:10){
            ScrollView{
                VStack(alignment:.leading,spacing:15){
                    if let w=word{wordBody(w)}
                    else if let a=sound{earBody(a)}
                    else if let t=scene,let u=turn{talkBody(t,u)}
                    else if let r=rule{grammarBody(r)}
                    else if let p=story{storyBody(p)}
                    else if let f=amount{moneyBody(f)}
                }.panel(23).padding(2)
            }
            if reveal{rating}
        }.onAppear{prepare()}.onDisappear{s.stop()}
    }
    var rating:some View{
        VStack(spacing:8){
            if let correct=correct{
                Text(correct ? "That matches the answer.":"Compare with the model. This will return for practice.").foregroundStyle(correct ? jade:clay)
            } else{note("Rate what you recalled before seeing the model. Other natural replies are welcome.")}
            HStack(spacing:12){
                Button("1   Missed"){grade(0)}.keyboardShortcut("1",modifiers:[])
                if correct != false {
                    Button("2   With help"){grade(1)}.keyboardShortcut("2",modifiers:[])
                    if !primed && !(s.voice==nil && (["Ear","Listen","Talk"].contains(step.kind) || rule?.style==5)){
                        Button("3   Recalled"){grade(2)}.keyboardShortcut("3",modifiers:[])
                        Button("4   Easy"){grade(3)}.keyboardShortcut("4",modifiers:[])
                    }
                }
            }.buttonStyle(Primary())
        }.padding(.vertical,4)
    }
    @ViewBuilder func wordBody(_ w:Word)->some View{
        label(step.kind+"    /    "+(old==nil ? "First attempt":retry ? "Try in context":"Review"))
        if reveal || lesson {
            WordContent(w:w)
            if let answer=answer{note("You chose “"+answer+"”")}
            if retry && reveal {
                note("Try a new sentence with "+w.h+". Change the person, time or situation. Say it again with the example hidden.")
            }
            if lesson && !reveal{
                Button("Hide and practice"){lesson=false;primed=true}.buttonStyle(Primary())
            }
        }else{
            if retry && step.kind=="Read" {
                title("Fill in the missing word")
                Text(w.ex[0].replacingOccurrences(of:w.h,with:"____")).font(.title)
                note(w.ex[2]+"  ·  "+w.pos)
            }else if step.kind=="Listen" {
                title(context(w) ? "What do you hear in context?":"What word did you hear?")
                Button("Play again"){s.speak(context(w) ? w.ex[0]:w.h)}.buttonStyle(Primary()).disabled(s.voice==nil)
                if context(w){note("Try translating the sentence. Focus on the \(w.pos).")}
            }else if step.kind=="Speak"{
                title(w.en)
                note(w.pos+"   ·   Say the Mandarin aloud.")
                if retry{Text(w.ex[2]).font(.title2)}
            }else{
                HStack{Text(w.h).font(.system(size:54,weight:.medium)).foregroundStyle(jade);Play(context(w) ? w.ex[0]:w.h)}
                if context(w){Text(w.ex[0]).font(.title2);note("What does \(w.h) mean here?")}
                else{note("Try the pronunciation and meaning aloud.")}
            }
            if step.kind=="Listen" && s.voice==nil{Sample([w.h,w.py,"Read the model instead of listening."]);note("Use With help when relying on text.")}
            if help {Text(w.py).foregroundStyle(clay).font(.title2)}
            HStack{
                if old==nil && !primed {
                    Button("Learn first"){primed=true;lesson=true;s.update{$0.shown.insert(w.id)};s.speak(context(w) ? w.ex[0]:w.h)}.buttonStyle(Primary())
                }
                Button("Check answer"){if s.voice==nil && step.kind=="Listen"{primed=true};display()}.keyboardShortcut(.space,modifiers:[])
                if !help {Button("Pinyin hint"){help=true;primed=true}}
            }
            if step.kind=="Read"{
                if quizGloss {
                    note("Which meaning fits this example?")
                    Text(w.ex[0]).font(.title3)
                    choices(w.en)
                }else{Button("Choose from three meanings"){quizGloss=true;primed=true}}
            }
        }
    }
    @ViewBuilder func choices(_ key:String) -> some View {
        if !reveal{
            VStack(alignment:.leading,spacing:7){
                ForEach(Array(options.enumerated()),id:\.offset){i,value in
                    Button{choose(value,key)}label:{Text("\(i+1)    "+value).frame(maxWidth:.infinity,alignment:.leading).padding(10).background(jade.opacity(0.06),in:RoundedRectangle(cornerRadius:9)).contentShape(Rectangle())}.buttonStyle(.plain).keyboardShortcut(KeyEquivalent(Character(String(i+1))),modifiers:[])
                }
            }
        }else if let a=answer{note("You chose “"+a+"”")}
    }
    @ViewBuilder func earBody(_ a:Sound) -> some View {
        label("Sound lab   /   "+a.title)
        if reveal {
            Sample(earTarget)
            if let a=answer{note("You chose “"+a+"”")}
            note(a.guide)
            if earFlip {Sample(retry ? a.transfer:a.sample)} else {Sample(a.contrast)}
        }else if !quiz {
            if !lesson {
                HStack{Button("Hear again"){s.speak(a.sample[0])}.buttonStyle(Primary());Button("Slower"){s.speak(a.sample[0],slow:true)}}.disabled(s.voice==nil)
                Text(a.sample[2]).font(.title)
                if s.voice==nil{Sample(a.sample)}else{note("Echo what you heard. Match the rhythm before looking at the spelling.")}
                Button("Show how it sounds"){lesson=true;primed=true}.keyboardShortcut(.space,modifiers:[])
            }else{
                Sample(a.sample);note(a.guide);Sample(a.contrast)
                Button(s.voice==nil ? "Try a reading check":"Hide and test my ear"){makeQuiz(a)}.buttonStyle(Primary()).keyboardShortcut(.defaultAction)
            }
        }else{
            HStack{Button("Replay test"){s.speak(earTarget[0])}.buttonStyle(Primary());Button("Slower"){s.speak(earTarget[0],slow:true)}}.disabled(s.voice==nil)
            if help || s.voice==nil{Text(earTarget[0]+"   ·   "+earTarget[1]).font(.title2)}
            note(s.voice==nil ? "Match this written form to its meaning.":retry ? "The sound may be inside a new phrase. What did you hear?":"Which meaning did you hear?")
            choices(earTarget[2])
            if !help && s.voice != nil{Button("Reveal pinyin"){help=true;primed=true}}
        }
    }
    @ViewBuilder func talkBody(_ t:Talk,_ u:Turn) -> some View {
        let n=(t.all.firstIndex{$0.id==u.id} ?? 0)+1
        let branched=s.h.plan?.tasks.contains(where:{$0.ref==t.id && $0.part==t.branch.first?.id})==true
        label(t.title+"   /   turn \(n) of \(t.turns.count+(branched ? t.branch.count:0))")
        HStack{
            Button("Listen again"){s.speak(u.q[0])}.buttonStyle(Primary()).disabled(s.voice==nil)
            Button("Ask for a repeat"){s.speak("请再说一遍。"+u.q[0],slow:true)}.disabled(s.voice==nil)
            if !reveal && s.voice != nil{Button(help ? "Hide text":"Pinyin & meaning"){help.toggle();primed=true}}
        }
        if help || reveal || s.voice==nil{Sample(u.q)}
        if help{note("请再说一遍  ·  qǐng zài shuō yí biàn  ·  Please say that again.")}
        Divider()
        label("Your reply")
        Text(u.cue).font(.title2)
        if reveal {
            Sample(u.a)
            if !t.branch.isEmpty && t.turns.last?.id==u.id {
                if branched {note("Added follow-up · "+t.choice)}
                else{Button("Add a follow-up · "+t.choice){s.update{$0.branch(t)}}}
            }
        }else{
            note("Speak aloud, then compare with one possible reply.")
            Button("Compare a reply"){display()}.keyboardShortcut(.space,modifiers:[])
        }
    }
    func pieces(_ r:Rule)->[String] {
        let py=r.model[1].replacingOccurrences(of:"?",with:"").replacingOccurrences(of:".",with:"").replacingOccurrences(of:",",with:"").split(separator:" ").map(String.init)
        var n=0
        return r.syllableCounts.map{count in
            defer{n+=count}
            return py.dropFirst(n).prefix(count).joined(separator:" ")
        }
    }
    @ViewBuilder func grammarBody(_ r:Rule) -> some View {
        let py=pieces(r)
        label((r.level==4 ? "Enrichment   /   ":"")+families[r.family-1]+"   /   "+r.title)
        if r.style==5{
            HStack{Button("Hear question"){s.speak(r.extra[0])}.buttonStyle(Primary());Button("Show question"){help=true;primed=true}}.disabled(s.voice==nil)
            if help || reveal || s.voice==nil{Sample(r.extra)}
            note("Answer aloud. Any sensible reply is welcome.")
        }else{Text(r.task.isEmpty ? r.model[2]:r.task).font(.title2)}
        if r.style==2 && !reveal {
            if let swap=swaps[r.family] {
                HStack{Text("Start with  "+swap[0]).font(.title3);Play(swap[0])}
                note("Replace "+swap[1]+" with "+swap[2]+" and rebuild the sentence.")
            }
        }
        if r.style==4 && !reveal,let initial=changes[r.family]{
            HStack{Text("Change  "+initial).font(.title3);Play(initial)}
        }
        if r.style==3 {Text("Repair this order    "+(r.extra.first ?? "")).foregroundStyle(clay).font(.title3)}
        if reveal{
            if !order.isEmpty{
                let attempt=order.map{r.chunks[$0]}.joined()
                Text("Your sequence    "+attempt).font(.title3)
                note(r.accepts(attempt) ? "This matches a taught order.":"This order is outside the checked examples. Compare the model and rate it yourself.")
            }
            Sample(r.model)
            note(r.why)
            ForEach(Array(r.accept.dropFirst()),id:\.self){v in HStack{Text("Also   "+v);Play(v)}}
            if !r.gloss.isEmpty{note("Word order    "+r.gloss)}
            if retry,let alt=s.b.rules.first(where:{$0.family==r.family && $0.id != r.id && $0.style==0}){label("Try the pattern elsewhere");Sample(alt.model)}
        }else if r.style>=5{
            Button("Compare with a model"){display()}.buttonStyle(Primary()).keyboardShortcut(.space,modifiers:[])
        }else{
            HStack{
                Button(model ? "Hide model":"Hear & see model"){model.toggle();primed=true;if model{s.speak(r.model[0])}}
                Button("Listen"){s.speak(r.model[0]);primed=true}.disabled(s.voice==nil)
                if !r.gloss.isEmpty {Button(help ? "Hide literal":"Word order"){help.toggle();primed=true}}
            }
            if model{Sample(r.model);note(r.why)}
            if help{note(r.gloss)}
            if retry,let other=s.b.rules.first(where:{$0.id != r.id && $0.family==r.family && $0.style==0}) {
                note("Related pattern   "+other.model[0]+"   ·   "+other.model[2])
            }
            if s.h.hints && r.style>0 && r.style<5 {
                note(["","Who 谁  ·  When 时间  ·  Where 地点  ·  Action 动作  ·  What 宾语","Means 方式  ·  Action 动作  ·  Goal 目的","Cause 原因 or condition 条件  ·  Result 结果","Time 时间  ·  Action 动作  ·  Aspect 体"][r.family])
            }
            Text(order.isEmpty ? "Choose chunks in order":order.map{r.chunks[$0]}.joined(separator:" ")).font(.system(size:22,weight:.medium)).foregroundStyle(order.isEmpty ? muted:jade).padding(13).frame(maxWidth:.infinity,alignment:.leading).background(paper,in:RoundedRectangle(cornerRadius:10))
            LazyVGrid(columns:[GridItem(.adaptive(minimum:120),spacing:8)],spacing:9){
                ForEach(Array(tiles.enumerated()),id:\.offset){n,i in
                    if r.chunks.indices.contains(i){
                        Button{tile(i)}label:{
                            VStack(spacing:3){
                                Text("\(n+1)   "+r.chunks[i]).font(.system(size:18))
                                if s.h.hints{Text(py[i]).font(.system(size:12)).foregroundStyle(clay)}
                            }.padding(8).frame(maxWidth:.infinity,minHeight:54).background(jade.opacity(0.07),in:RoundedRectangle(cornerRadius:9)).contentShape(Rectangle())
                        }.buttonStyle(.plain).opacity(order.contains(i) ? 0.25:1).disabled(order.contains(i)).keyboardShortcut(KeyEquivalent(Character(String(n+1))),modifiers:[])
                    }
                }
            }
            HStack{
                Button("Undo chunk"){if !order.isEmpty{order.removeLast()}}.disabled(order.isEmpty).keyboardShortcut(.delete,modifiers:[])
                Button("Clear"){order=[]}.disabled(order.isEmpty)
                Spacer()
                Button("Check order"){display()}.keyboardShortcut(.defaultAction).disabled(order.count != r.chunks.count)
            }
            if r.style==0 || r.style==1{note("Use number keys to arrange. Delete takes one back. Return checks your order.")}
        }
    }
    @ViewBuilder func storyBody(_ story:Story) -> some View {
        label("Reading & listening   /   "+story.title)
        HStack{Button("Replay passage"){s.speak(story.model[0])}.buttonStyle(Primary()).disabled(s.voice==nil);Button("Read"){model.toggle()}.disabled(s.voice==nil);Button("Translation"){help.toggle();primed=true}}
        if reveal || model || help || s.voice==nil{Sample(story.model,reveal || help,22)}
        Text(story.q).font(.title3.weight(.medium))
        choices(story.opts[0])
        if reveal{
            note("Answer    "+story.opts[0])
            DisclosureGroup("Explore words",isExpanded:$showWords){
                LazyVGrid(columns:[GridItem(.adaptive(minimum:105))]){
                    ForEach(s.b.links(story)){w in Button(w.h+" · "+w.py){s.showDetail=w}}
                }
            }
        }
    }
    @ViewBuilder func moneyBody(_ f:Figure) -> some View {
        label("Currency   /   Chinese yuan")
        HStack{title(f.id);Play(f.spoken[0])}
        note("Which amount does this represent in yuan?")
        choices(f.amount.formatted())
        if reveal{Sample(f.spoken);Text("= "+f.amount.formatted()+" 元").font(.title2);note("万 is ten thousand. 亿 is one hundred million. Write out the multiplier before adding the zeros.")}
    }
}
