import SwiftUI
import AppKit
import UniformTypeIdentifiers

let jade=Color(red:0.055,green:0.275,blue:0.235)
let clay=Color(red:0.57,green:0.23,blue:0.125)
let paper=Color(red:0.975,green:0.968,blue:0.939)
let muted=Color(red:0.29,green:0.34,blue:0.32)
let nav=["Today","Course","Sentence Builder","Conversations","Word Bank","Progress","Settings"]
let symbols=["sun.min","list.number","rectangle.3.group","bubble.left.and.bubble.right","book","chart.bar","gearshape"]

func title(_ t:String)->some View{Text(t).font(.system(size:31,weight:.medium,design:.serif)).foregroundStyle(jade)}
func label(_ t:String)->some View{Text(t.uppercased()).font(.system(size:11,weight:.bold)).tracking(1.3).foregroundStyle(clay)}
func note(_ s:String)->some View{Text(s).font(.system(size:14)).foregroundStyle(muted).lineSpacing(3).fixedSize(horizontal:false,vertical:true)}
struct Primary:ButtonStyle {
    func makeBody(configuration:Configuration)->some View{
        configuration.label.font(.system(size:14,weight:.semibold)).padding(.horizontal,19).padding(.vertical,11).foregroundStyle(.white).background(jade.opacity(configuration.isPressed ? 0.7:1),in:RoundedRectangle(cornerRadius:10))
    }
}
extension View {
    func panel(_ pad:CGFloat=21)->some View {
        padding(pad).frame(maxWidth:.infinity,alignment:.leading).background(.white,in:RoundedRectangle(cornerRadius:16)).overlay(RoundedRectangle(cornerRadius:16).stroke(jade.opacity(0.1)))
    }
}
func voiceAvailable(_ name:String)->Bool{
    let p=Process(),pipe=Pipe()
    p.executableURL=URL(fileURLWithPath:"/usr/bin/say");p.arguments=["-v","?"];p.standardOutput=pipe
    do{
        try p.run()
        let lines=String(decoding:pipe.fileHandleForReading.readDataToEndOfFile(),as:UTF8.self).split(separator:"\n")
        p.waitUntilExit()
        return lines.contains{$0.hasPrefix(name+" ") && $0.contains("zh_CN")}
    }catch{return false}
}
@MainActor final class Study:ObservableObject {
    let b:Bank,store:Store
    @Published var h=History()
    @Published var page=0
    @Published var issue=""
    @Published var locked=false
    @Published var slowNotice=""
    @Published var query=""
    @Published var bankFilter="All"
    @Published var showDetail:Word?
    @Published var clock=Date()
    @Published var pending:Plan?
    @Published var last:History?
    @Published var notice=""
    let voice:String?
    var player:Process?,lastPress=Date.distantPast
    init(_ b:Bank,_ store:Store){
        self.b=b;self.store=store
        let preferred=CommandLine.arguments.contains("--qa-root") ? ProcessInfo.processInfo.environment["LINGUA_TEST_VOICE"] ?? "Tingting" : "Tingting"
        voice=voiceAvailable(preferred) ? preferred:nil
        if voice==nil{slowNotice="The mainland Mandarin voice is unavailable. Use text and pinyin, or enable Tingting in macOS Accessibility."}
        do{h=try store.load(b)}
        catch{locked=true;issue="Saving paused. "+error.localizedDescription+" Restore a valid backup in Settings."}
    }
    func update(_ f:(inout History)->Void){
        guard !locked else{return}
        var next=h;f(&next)
        do{try store.save(next);h=next;clock=Date()}
        catch{issue="Could not save this change. "+error.localizedDescription}
    }
    func bind<T>(_ key:WritableKeyPath<History,T>)->Binding<T>{
        Binding(get:{self.h[keyPath:key]},set:{v in self.update{$0[keyPath:key]=v}})
    }
    func go(_ n:Int){stop();page=n;clock=Date();notice=""}
    func start(_ p:Plan,override:Bool=false){
        guard !locked else{go(6);return}
        if p.tasks.isEmpty {notice="Nothing is due right now. You can practice any lesson from Course.";return}
        showDetail=nil
        let new=Set(p.tasks.filter{$0.word}.map{$0.ref}).subtracting(h.reviewed)
        if !override && new.count>h.allowance(Date()) {pending=p;return}
        last=nil;showDetail=nil
        update{if override{$0.overrideDay=day(Date())};$0.start(p)}
        go(7)
    }
    func study(_ name:String,_ tasks:[Step]){start(Plan(name,tasks))}
    func resume(){go(7)}
    func swap(){last=nil;update{$0.swap()};resume()}
    func rate(_ item:Step,_ grade:Int){
        guard h.current==item,Date().timeIntervalSince(lastPress)>0.24 else{return}
        lastPress=Date();stop();last=h
        update{_=$0.rate(item,grade,Date(),b)}
    }
    func undo(){
        if var prior=last {
            stop();prior.batch=h.batch;prior.length=h.length;prior.limit=h.limit;prior.slow=h.slow;prior.hints=h.hints
            update{$0=prior};last=nil;resume()
        }
    }
    func stop(){if let p=player,p.isRunning {p.terminate()};player=nil}
    func speak(_ str:String,slow:Bool=false) {
        stop()
        guard let voice else{return}
        let p=Process()
        p.executableURL=URL(fileURLWithPath:"/usr/bin/say")
        p.arguments=["-v",voice,"-r",h.slow || slow ? "105":"152",str]
        p.terminationHandler={ [weak self] p in
            DispatchQueue.main.async {
                guard let self=self,self.player===p else{return}
                if p.terminationStatus != 0 {self.slowNotice="Voice unavailable. Reveal the line for pinyin and meaning. Check Tingting in macOS Accessibility."}
                self.player=nil
            }
        }
        do{try p.run();player=p}catch{slowNotice="Audio unavailable. Use the written model and tone marks."}
    }
    func export(_ data:Data,_ name:String){
        let p=NSSavePanel();p.nameFieldStringValue=name
        if p.runModal() == .OK,let url=p.url{
            do{
                try require(![store.old,store.file].contains(url),"Choose another destination to protect live study data.")
                try data.write(to:url,options:.atomic);notice="Saved "+url.lastPathComponent
            }catch{issue=error.localizedDescription}
        }
    }
    func restore(){
        let p=NSOpenPanel();p.allowedContentTypes=[.json];p.directoryURL=store.backups
        if p.runModal() == .OK,let u=p.url{
            do{stop();h=try store.restore(u,b);last=nil;locked=false;issue="";notice="Restored. Any previous save is in Backups."}
            catch{issue="Restore failed. "+error.localizedDescription}
        }
    }
    func backup(){
        do{try store.save(h);let url=try store.backup();notice="Backed up as "+url.lastPathComponent}
        catch{issue=error.localizedDescription}
    }
    func wordsCSV()->Data{
        var rows=[["ID","Hanzi","Pinyin","Meaning","Usage","Classifier","Rank","HSK row","Level","Business","Legacy","Lesson","Example","Reading","English"]]
        for w in b.words {
            rows.append([w.id,w.h,w.py,w.en,w.pos,w.cl,w.rank==0 ? "":String(w.rank),w.row==0 ? "":String(w.row),w.level==0 ? "":String(w.level),String(w.biz),String(w.legacy),b.whereTaught[w.id] ?? ""]+w.ex)
        }
        let txt=rows.map{$0.map{"\""+$0.replacingOccurrences(of:"\"",with:"\"\"")+"\""}.joined(separator:",")}.joined(separator:"\r\n")
        return Data(("\u{feff}"+txt).utf8)
    }
}
struct Play:View{
    @EnvironmentObject var s:Study
    var text:String
    init(_ text:String){self.text=text}
    var body:some View{
        Button{s.speak(text)} label:{Image(systemName:"speaker.wave.2.fill").font(.title3).foregroundStyle(jade).frame(width:36,height:36).background(jade.opacity(0.08),in:Circle())}.buttonStyle(.plain).disabled(s.voice==nil).opacity(s.voice==nil ? 0.4:1).accessibilityLabel("Play Mandarin").help(s.voice==nil ? "Mandarin voice unavailable":"Play Mandarin")
    }
}
struct Sample:View{
    var a:Line
    var hints=true
    var size:CGFloat=24
    var playback:String?
    init(_ a:Line,_ hints:Bool=true,_ size:CGFloat=24,_ playback:String?=nil){self.playback=playback;self.a=a;self.hints=hints;self.size=size}
    var body:some View{
        if a.count==3{
            VStack(alignment:.leading,spacing:5){
                HStack{Text(a[0]).font(.system(size:size,weight:.medium)).lineSpacing(5).foregroundStyle(jade).fixedSize(horizontal:false,vertical:true);Play(playback ?? a[0])}
                if hints{Text(a[1]).font(.system(size:17)).foregroundStyle(clay).fixedSize(horizontal:false,vertical:true);Text(a[2]).font(.system(size:15)).fixedSize(horizontal:false,vertical:true)}
            }.textSelection(.enabled)
        }
    }
}
struct Home:View{
    @StateObject var s:Study
    var body:some View{
        HStack(spacing:0){
            VStack(alignment:.leading,spacing:7){
                HStack{Text("语").font(.system(size:22,weight:.semibold)).padding(6).background(clay,in:RoundedRectangle(cornerRadius:8));Text("Lingua").font(.system(size:25,design:.serif))}.padding(.bottom,25)
                ForEach(nav.indices,id:\.self){i in
                    if i==5{Spacer()}
                    Button{s.go(i)} label:{
                        HStack(spacing:10){Image(systemName:symbols[i]).frame(width:18);Text(nav[i]);Spacer(minLength:0)}
                            .font(.system(size:14,weight:.medium)).padding(11).background(.white.opacity(i==s.page ? 0.17:0),in:RoundedRectangle(cornerRadius:10)).contentShape(Rectangle())
                    }.buttonStyle(.plain).keyboardShortcut(KeyEquivalent(Character(String(i+1))),modifiers:.command)
                }
                Divider().overlay(.white.opacity(0.3)).padding(.vertical,9)
                Text("MANDARIN   /   简体").font(.caption.weight(.medium)).tracking(1).foregroundStyle(.white.opacity(0.8))
                Text("\(s.h.practice[day(s.clock)] ?? 0) today").font(.callout)
            }.padding(.vertical,25).padding(.horizontal,16).frame(width:207).foregroundStyle(.white).background(jade)
            VStack(alignment:.leading,spacing:12){
                HStack{
                    title(nav.indices.contains(s.page) ? nav[s.page]:"Practice")
                    Spacer()
                    if s.page==7 {Button("Pause"){s.go(0)}.keyboardShortcut(.cancelAction)}
                    Toggle("Slow audio",isOn:s.bind(\.slow)).toggleStyle(.switch).controlSize(.small).disabled(s.locked || s.voice==nil)
                }
                if !s.issue.isEmpty{Text(s.issue).foregroundStyle(clay).textSelection(.enabled)}
                if !s.slowNotice.isEmpty {note(s.slowNotice)}
                if !s.notice.isEmpty {Text(s.notice).foregroundStyle(jade)}
                if s.page==7 {Session()}
                else if s.page==4{DictionaryPage()}
                else{
                    ScrollView{
                        VStack(alignment:.leading,spacing:14){
                            switch s.page {
                            case 1:Course()
                            case 2:Builder()
                            case 3:Conversations()
                            case 5:ProgressScreen()
                            case 6:SettingsScreen()
                            default:Today()
                            }
                        }.frame(maxWidth:900,alignment:.leading).frame(maxWidth:.infinity).padding(2)
                    }.id(s.page)
                }
            }.padding(24).background(paper)
        }.frame(minWidth:850,minHeight:590).background(paper).preferredColorScheme(.light).tint(jade)
        .sheet(item:$s.showDetail){word in WordSheet(w:word).environmentObject(s)}
        .alert("Go beyond today’s new-word limit?",isPresented:Binding(get:{s.pending != nil},set:{if !$0{s.pending=nil}}),presenting:s.pending){p in
            Button("Allow more today"){s.start(p,override:true)}
            Button("Cancel",role:.cancel){}
        }message:{_ in Text("This practice includes more new words than your remaining allowance. The override expires at midnight.")}
        .environmentObject(s)
        .onDisappear{s.stop()}.onReceive(Timer.publish(every:20,on:.main,in:.common).autoconnect()){s.clock=$0}
    }
}
@main struct LinguaApp:App {
    let study:Study?,problem:String
    init(){
        let args=CommandLine.arguments,testing=args.contains("--self-test")
        do{
            guard let dir=Bundle.main.resourceURL else{throw Fault("Missing application resources.")}
            let b=try Bank(dir.appendingPathComponent("Data"))
            if testing{try Checks.run(b);exit(0)}
            let fm=FileManager.default
            let root:URL
            if let test=args.firstIndex(of:"--qa-root") {
                guard args.indices.contains(test+1) else{throw Fault("Missing test path")}
                root=URL(fileURLWithPath:args[test+1],isDirectory:true)
                try require(root.lastPathComponent.hasPrefix("LinguaQA-"),"Test profile must be isolated")
            }else{
                root=try fm.url(for:.applicationSupportDirectory,in:.userDomainMask,appropriateFor:nil,create:true).appendingPathComponent("LinguaMandarin")
            }
            study=Study(b,Store(root:root));problem=""
        }catch{
            if testing {print("FAIL",error.localizedDescription);exit(1)}
            study=nil;problem=error.localizedDescription
        }
    }
    var body:some Scene{
        Window("Lingua",id:"study"){
            if let study=study{Home(s:study)}
            else{VStack(alignment:.leading,spacing:18){title("Course unavailable");Text(problem).textSelection(.enabled);Text("Your progress is untouched. Re-extract the full app or rebuild it from Source.")}.padding(36).frame(width:540)}
        }.defaultSize(width:1070,height:760).commands{CommandGroup(replacing:.newItem){}}
    }
}
