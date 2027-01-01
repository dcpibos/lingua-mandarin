from generate import *
def lines(name):return Path('Author/'+name).read_text().splitlines()
def slug(s):return re.sub('[^a-z0-9]+','-',s.lower()).strip('-')
def sentence(h,e):
 if h[-1] not in '！。？':h+='？' if e.endswith('?') else '！' if e.endswith('!') else '。'
 return pair(h,e)
def turn(t,idx):
 if len(t)==7: q=t[:3];a=t[4:];cue=t[3]
 else:
  h,e,cue,r,l=t;q=sentence(h,e);a=sentence(r,l)
 return dict(id=idx,q=q,cue=cue,a=a)
talks=[]
for line in Path('talks.txt').read_text().splitlines()+lines('scenes'):
 if line.startswith('#'):
  title,*k=line[1:].split('|')
  talks.append(dict(id=slug(title),title=title,biz=k==['Business'],turns=[],choice='',branch=[]))
 else:
  scene=talks[-1]
  scene['turns'].append(turn(line.split('|'),'line-'+slug(line.split('|')[-1])))
for i,choice,t in [
 (0,'Ask about tomorrow','明天你来吗|Are you coming tomorrow?|Say yes, then ask when.|我来，几点见|Yes. What time shall we meet?'),
 (1,'Find a study partner','要一起练习吗|Shall we practice together?|Suggest after class.|好，下课以后吧|Sure, after class.'),
 (2,'Choose a route','你怎么去上海|How will you get to Shanghai?|Say you plan to fly.|我打算坐飞机去|I plan to fly.'),
 (4,'Check the last train','对了，你有票吗|By the way, do you have a ticket?|No. Ask when the last train leaves.|没有，最后一班车几点开|No. When does the last train leave?'),
 (5,'Check what you heard','那我们十点见，好吗|Then shall we meet at ten?|Check whether they said ten in the morning.|是上午十点吗|Is that ten in the morning?'),
 (6,'Explore a market','主要是制造企业|Mainly manufacturers.|Ask which product sells best.|哪种产品卖得最好|Which product sells best?'),
 (8,'Compare two years','对，去年是百分之十，前年是百分之八|Right. Ten percent last year, eight the year before.|Describe the change in percentage points.|提高了两个百分点|It rose two percentage points.'),
 (9,'Confirm the next step','对，还要看什么|Correct. What else should we look at?|Ask to see the contract first.|我想先看看合同|I would like to see the contract first.'),
 (3,'Switch to iced tea','冰茶要加糖吗|Sugar in your iced tea?|Say no sugar.|不要糖，谢谢|No sugar, thanks.'),
 (7,'Move the meeting online','改成网上开会可以吗|Can we meet online instead?|Agree and confirm the same time.|可以，时间不变|Yes. Same time.'),
 (12,'Consider a second fruit','橙子一斤八块，来点儿吗|Oranges are eight yuan per half kilo. Want some?|Ask for half a kilo.|来一斤吧|Half a kilo, please.'),
 (20,'Go along with a new plan','那去看电影怎么样|How about seeing a movie instead?|Ask what time it starts.|好，几点开始|Sure, when does it start?'),
 (31,'Check the valuation too','估值也是两亿五千万吗|Is the valuation also 250 million?|Explain that this was revenue.|不是，那是收入|No, that was revenue.')]:
 scene=talks[i];scene.update(choice=choice,branch=[turn(t.split('|'),'option-'+slug(choice))])
dump('talks',talks)
rules=[]
for i,line in enumerate(lines('rules'),1):
 f,title,ch,en,why,alts=(line+'|').split('|')[:6]
 h=ch.replace(' ','')
 rules.append(dict(id=slug(title),title=title,family=int(f),chunks=ch.split(),model=sentence(h,en),why=why,accept=[h]+alts.split('/') if alts else [h],level=3 if i in (9,11,14) else 2 if i in (7,10,12,13,17,19,20) else 1 if i<=44 or title=="Build hello" else 2 if i<=70 else 3,task='',gloss='',extra=[],style=0))
for i,line in enumerate(lines('workshops')):
 f,title,ch,en,lit,alts,extra,answer=(line+'|||').split('|')[:8]
 h=ch.replace(' ','')
 why=['Time can frame the sentence first. The place of an activity goes before the action. Destinations follow 去.','Show how you travel or which tool you use before the action. Movement can lead into purpose.','Match cause with result, condition with consequence, or expectation with contrast. A reply can leave the shared part unsaid.','正在 before a verb shows progress. Event 了 follows a verb, 完 supplies a result, 要 can signal intention and 过 marks experience.'][int(f)-1]
 extraLine=pair(extra,['Where do you study?','How do you travel to Shanghai?','Why didn’t you come?','Has he finished the report?'][int(f)-1]) if i%6==4 else [extra] if extra else []
 rules.append(dict(id='lab'+f+'-'+slug(title),family=int(f),chunks=ch.split(),model=sentence(h,answer or en),title=title,accept=[h]+(alts.split('/') if alts else []),why=why,gloss=lit,level=0,extra=extraLine,task=en,style=1+i%6))
for line in lines('extra'):
 lv,title,ch,en,why=line.split('|')
 h=ch.replace(' ','')
 rules.append(dict(id=slug(title),title=title,family=4 if title in ("An early arrival","Already late","A change on the shelf","Test a possibility","Give a destination","A result for a topic","Still waiting","Reveal a result","Transfer something","Keep going") else 2 if title in ("Try the other direction","Offer a choice","A route from here","With a time limit","Getting married") else 3 if title in ("Two uses of because","Choose between plans","Several options","Two descriptions","A shared goal") else 1,level=int(lv),chunks=ch.split(),model=sentence(h,en),why=why,accept=[h],task='',gloss='',extra=[],style=0))

stories=[]
for line in lines('stories'):
 k,title,h,e,q,*opts=line.split('|')
 stories.append(dict(id=k,title=title,model=pair(h,e),q=q,opts=opts))
dump('stories',stories)
# Executed from course.py. Vocabulary teaching sequence is distinct from both source orders.
data=json.loads(Path('Data/words.json').read_text())
lessons=[];picked=set()
byId={w['id']:w for w in data}
def splitids(level,terms):
 result=[]
 for h in terms:
  a=next(w for w in data if w['level']==level and w['h']==h and w['id'] not in picked)
  picked.add(a['id']);result.append(a['id'])
 return result
def lesson(group,ids,title,r):
 assert ids and len(ids)<=5 and r['id'] in {x['id'] for x in rules}
 lessons.append(dict(id=group+'-'+ids[0],group=group,title=title,words=ids,drill=r['id']))
def attach(group,ids,title,ch,en):
 h=ch.replace(' ','')
 existing=next((x for x in rules if x['style']==0 and h in x['accept']),None)
 if existing:lesson(group,ids,title,existing);return
 chunks=ch.split()
 key='unit-'+group+'-'+slug(title)
 why=unitnotes[title]
 fam=3 if title in ('Ask why','Choose a set','Which drink?') else 4 if title in ('Ask about prices','On screen','Describe a day','Tell a story','Consider options') else 2 if title in ('Use transport','Feel better','A movie night','Find the shop','A trip together','Ask about the route','Up and down','Travel abroad') else 1
 spoken=h.replace('小林你呢','小林，你呢').replace('谢谢你老师','谢谢你，老师').replace('很累所以','很累，所以')
 follow=dict(id=key,title=title,family=fam,level=int(group[1]),chunks=chunks,model=sentence(spoken,en),why=why,accept=[h],task='',gloss='',extra=[],style=0)
 rules.append(follow)
 lesson(group,ids,title,follow)
unitnotes={l.split('|')[0]:l.split('|')[1] for l in lines('tips')}
bridges=iter(lines("bridges"))
def contextualLesson(group,ids,title):
 f,ch,en,why=next(bridges).split('|')
 h=ch.replace(' ','')
 assert any(byId[i]['h'] in h or (byId[i]['h']=='洗澡' and '洗完澡' in h) for i in ids),title
 key='unit-'+group+'-'+ids[0]
 r=dict(id=key,title=title,family=int(f),level=3 if group=='H3' else 4,chunks=ch.split(),model=sentence(h,en),why=why,accept=[h],gloss='',task='',style=0,extra=[])
 rules.append(r)
 lesson(group,ids,title,r)
for line in lines('units')+lines('topics'):
 if line.startswith('#'):group=line[1:];continue
 title,terms,*bridge=line.split('|')
 ids=splitids(int(group[1]),terms.split())
 if bridge:attach(group,ids,title,*bridge)
 else:
  for i in [0,5]:
   chosen=ids[i:i+5]
   contextualLesson(group,chosen,title+(' · A' if i==0 else ' · B'))
# Work through increasing subtitle rank bands, starting with short utterances in each.
pool=[w for w in data if not w['level'] and not w['biz']]
lead='没 是的 话 就是 一点 还有 看到 回家 今晚 计划 北京 火车站'.split()
pool=sorted(pool,key=lambda w:(lead.index(w['h']) if w['h'] in lead else 100+(w['rank']-1)//200,len(w['ex'][0]),w['h']))
for group,items in [('F',pool),('B',sorted([w for w in data if not w['level'] and w['biz']],key=lambda w:B.index(w['h'])))]:
 for j in range(0,len(items),5):
  entries=items[j:j+5];ids=[w['id'] for w in entries];picked.update(ids)
  name=('Screen dialogue' if group=='F' else 'Finance')+' · '+entries[0]['en']
  if group=='B':name=['Clients at the bank','Who buys our software?','The analyst team','Signing the contract','Revenue versus profit','The balance sheet','Funding an acquisition','Which currency?'][j//5]
  contextualLesson(group,ids,name)
assert next(bridges,None) is None
assert len(picked)==len(data)
dump('lessons',lessons)
dump('rules',rules)

print(len(lessons),'lessons',len(rules),'rules',len(talks),'talks',sum(len(t['turns']+t['branch']) for t in talks),'turns')
for t in talks:
 assert len({r['id'] for r in t['turns']})==len(t['turns'])
for items in (talks,lessons,rules):
 assert len(set(x['id'] for x in items))==len(items)
