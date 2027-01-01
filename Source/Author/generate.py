from order import *
from pypinyin import lazy_pinyin,pinyin,Style
from pypinyin.contrib.tone_convert import to_tone3
import re,unicodedata as u,json,collections
def base(s):
 return ''.join(c for c in u.normalize('NFD',s.lower().replace('u\u0308','ü').replace('ü','v').replace('ǚ','v').replace('ǜ','v').replace('ǖ','v').replace('ǘ','v')) if c.isascii() and c.isalpha())
def splitpy(h,reading):
 a=reading.lower().replace('’','').replace(' ','').replace('-','')
 def step(chars,s):
  if not chars:return [] if not s else None
  c=chars[0]
  for head in sorted({base(x) for x in pinyin(c,style=Style.TONE,heteronym=True)[0]}|({'r'} if c=='儿' else set()),key=len,reverse=True):
   if base(s).startswith(head):
    tail=step(chars[1:],s[len(head):])
    if tail!=None:return [s[:len(head)]]+tail
 res=step(h,a)
 if not res:print('split',h,reading)
 return res or lazy_pinyin(h,style=Style.TONE)
def num(a):return ''.join(to_tone3(s,neutral_tone_with_five=True).replace('ü','v') if s!='r' else s for s in a)
fix=dict(x.split(':') for x in '''哦:ò 嗯:ǹg 看看:kànkan 不过:búguò 呃:è 一切:yíqiè 伙计:huǒji 亲爱:qīn’ài 美国:Měiguó 俩:liǎ 谈谈:tántan 消息:xiāoxi 好好:hǎohǎo 麻烦:máfan 身上:shēnshang 儿:r 主意:zhǔyi 杰克:Jiékè 部分:bùfen 纽约:Niǔyuē 点儿:diǎnr 太太:tàitai 不再:búzài 耶:yē 精神:jīngshen 屁股:pìgu 姑娘:gūniang 生意:shēngyi 事儿:shìr 尽:jìn 北京:Běijīng 投资银行:tóuzīyínháng 合同:hétong 美元:Měiyuán 喔:ō'''.split())
readings= [line.split("\t") for line in Path("Author/readings.tsv").read_text().splitlines()]
assert [r[0] for r in readings]==H
pys=[s[1] for s in readings]+[fix.get(w,''.join(lazy_pinyin(w,style=Style.TONE))) for w in words[len(hs):]]
syll=[splitpy(h,p) if h!='嗯' else [p] for h,p in zip(words,pys)]
lex={h:a for h,a in zip(words,syll) if len(h)>1}
lex.update({s[0]:s[1:] for s in [l.split() for l in '''了 le
吗 ma
呢 ne
吧 ba
的 de
个 ge
谁 shéi
着 zhe
得 de
过 guo
还 hái
长 cháng
只 zhǐ
地 dì
干 gàn
喂 wèi
行 xíng
为 wèi
教 jiāo
啊 a
啦 la
呀 ya
都 dōu
哦 ò
嗯 ǹg
呃 è
耶 yē
尽 jìn
数 shù
发 fā
种 zhǒng
几 jǐ
转 zhuǎn
倒 dào
处 chù
得了 dé le
我得走 wǒ děi zǒu
量一下 liáng yí xià
量身 liáng shēn
脏 zāng
别过 bié guò
问问 wèn wen
看看 kàn kan
睡觉 shuì jiào
读一读 dú yi dú
得去 děi qù
只猫 zhī māo
长大 zhǎng dà
买了 mǎi le
还钱 huán qián
还你 huán nǐ
还我 huán wǒ
一边 yì biān
新鲜 xīn xiān
给我 gěi wǒ
说得 shuō de
还没 hái méi
再说 zài shuō
还了 huán le
着火 zháo huǒ
没看 méi kàn
正在 zhèng zài
还在 hái zài
没还 méi huán
第一 dì yī
长短 cháng duǎn
一点 yì diǎn
过桥 guò qiáo
一块 yí kuài
庄稼 zhuāng jia
再见 zài jiàn
得买 děi mǎi
过街 guò jiē
好看 hǎo kàn
还书 huán shū
还给 huán gěi
只狗 zhī gǒu
只猫 zhī māo
只鸡 zhī jī
只鸟 zhī niǎo
一只 yì zhī
两只 liǎng zhī
这只 zhè zhī
只小 zhī xiǎo
过马路 guò mǎ lù
经过 jīng guò
过得 guò de
借过 jiè guò
过春节 guò chūn jié
长高 zhǎng gāo
长了 cháng le
长大 zhǎng dà
长得很快 zhǎng de hěn kuài
长得 zhǎng de
这只是 zhè zhǐ shì
过新年 guò xīn nián
热闹 rè nao
睡着 shuì zháo
干了 gān le
地说 de shuō
地看 de kàn
走过 zǒu guò
为他 wèi tā
行为 xíng wéi
离开 lí kāi
得动 de dòng
得见 de jiàn
着急 zháo jí
家里 jiā lǐ
地上 dì shang
门口 mén kǒu
时候 shí hou
看起来 kàn qǐ lái
听听 tīng ting
说说 shuō shuo
试试 shì shi
慢慢 màn màn
名字 míng zi
哪里 nǎ lǐ
什么 shén me
上海 shàng hǎi
见面 jiàn miàn
有空 yǒu kòng
没空 méi kòng
空房 kòng fáng
外地 wài dì
地方 dì fang
一会儿 yí huì r
面条儿 miàn tiáo r
喝点儿 hē diǎn r
点儿 diǎn r
哪儿 nǎ r
这儿 zhè r
那儿 nà r
男孩儿 nán hái r
女孩儿 nǚ hái r
累 lèi
重 zhòng
不行 bù xíng
银行 yín háng
哪家 nǎ jiā
衣服 yī fu
钥匙 yào shi
留学生 liú xué shēng
口语 kǒu yǔ
不着 bu zháo
着呢 zhe ne
只要 zhǐ yào
好好 hǎo hǎo
几乎 jī hū
得好 de hǎo
头发 tóu fa
都来 dōu lái
没电 méi diàn
分开 fēn kāi
地方 dì fang
一遍 yí biàn
信用卡 xìn yòng kǎ
卡 kǎ
衣服干 yī fu gān
空了 kōng le
行李 xíng li
大夫 dài fu
耳朵 ěr duo
星期日 xīng qī rì
答应 dā yìng
看上去 kàn shàng qù
一杯 yì bēi
感觉 gǎn jué
阿明 ā míng
种花 zhòng huā
除了 chú le
目的 mù dì
就要 jiù yào
几口 jǐ kǒu
不用 bú yòng
会议 huì yì
行业 háng yè
还有 hái yǒu
过来 guò lái
看过 kàn guo
听过 tīng guo
跳舞 tiào wǔ
打折 dǎ zhé
大概 dà gài
得分 dé fēn
了解 liǎo jiě
得不 de bù
唱歌 chàng gē
音乐 yīn yuè
少 shǎo
了不起 liǎo bu qǐ
没关系 méi guān xi
关心 guān xīn
着走 zhe zǒu
发烧 fā shāo
一起 yì qǐ
一共 yí gòng
得意 dé yì
请假 qǐng jià
放假 fàng jià
家人 jiā rén
等我 děng wǒ
见到 jiàn dào
起床 qǐ chuáng
一支 yì zhī
一只 yì zhī
看病 kàn bìng
同一个 tóng yí ge
重新 chóng xīn
哪年 nǎ nián
朵 duǒ
会儿 huì r
浇水 jiāo shuǐ
锻炼 duàn liàn
便宜 pián yi
学校 xué xiào
书 shū
坐坐 zuò zuo
非得 fēi děi
总得 zǒng děi
几个人 jǐ ge rén
卖得 mài de
几点开 jǐ diǎn kāi
三个人 sān ge rén
两个人 liǎng ge rén
十分 shí fēn
得奖 dé jiǎng
这一个 zhè yí ge
老人 lǎo rén
第一本 dì yī běn
头发长 tóu fa cháng
种树 zhòng shù
小时觉 xiǎo shí jiào
离不开 lí bu kāi
完不成 wán bu chéng
干干净净 gān gān jìng jìng
看看 kàn kan
帮忙 bāng máng
过马路 guò mǎ lù
讲讲 jiǎng jiang
地走 de zǒu
地说 de shuō
为了 wèi le
还给 huán gěi
送给 sòng gěi
得快 de kuài
得早 děi zǎo
个个 gè gè
干干净净 gān gān jìng jìng
小时觉 xiǎo shí jiào
看不懂 kàn bu dǒng
看不见 kàn bu jiàn
还需要 hái xū yào
右转 yòu zhuǎn
两名 liǎng míng
一场 yì chǎng
逛逛 guàng guang
举行 jǔ xíng
几匹 jǐ pǐ
现在 xiàn zài
想想 xiǎng xiang
谈谈 tán tan
帮帮 bāng bang
骑走 qí zǒu
退烧 tuì shāo
还给 huán gěi
待多久 dāi duō jiǔ
贷款 dài kuǎn
降价 jiàng jià
下降 xià jiàng
坐坐 zuò zuo
弹琴 tán qín
任课 rèn kè
好像 hǎo xiàng
介绍 jiè shào
看看 kàn kan
我俩 wǒ liǎ
我们俩 wǒ men liǎ
我们两个 wǒ men liǎng ge
你们两个 nǐ men liǎng ge
举行 jǔ xíng
了解 liǎo jiě
哪位 nǎ wèi
谁的 shéi de
认识 rèn shi
理解 lǐ jiě
得早起 děi zǎo qǐ
得很 de hěn
发展得 fā zhǎn de
得很快 de hěn kuài
高兴地 gāo xìng de
长高 zhǎng gāo
越来越 yuè lái yuè
亲爱 qīn ài
请客 qǐng kè
拿着 ná zhe
当地 dāng dì
头发长得很快 tóu fa zhǎng de hěn kuài
便宜 pián yi'''.splitlines()]})
def tone(s):return to_tone3(s)[-1:] if s else ''
def sound(s):
 a=[];i=0
 while i<len(s):
  for n in range(min(6,len(s)-i),0,-1):
   part=s[i:i+n]
   if part in lex:
    a+=lex[part];i+=n;break
  else:a+=lazy_pinyin(s[i],style=Style.TONE);i+=1
 assert len(s)==len(a),(s,a)
 for i in range(len(a)-1):
  h=s[i];prev=s[i-1] if i else '';nxt=s[i+1]
  if h=='一' and prev!='第' and prev!='唯' and (not prev or prev not in '二三四五六七八九十百千万亿月比之') and re.match('[一-鿿]',nxt):
   a[i]='yi' if prev==nxt and prev!='张' else 'yí' if nxt=='个' or tone(a[i+1])=='4' else 'yì'
  if h=='不' and tone(a[i+1])=='4' and nxt!='了':a[i]='bú'
  if h=='不' and prev==nxt:a[i]='bu'
 return a
def spell(a):return re.sub(r' *([，。？！、])',lambda m:dict(zip('，。？！、',',.?!,'))[m[1]],' '.join(a).replace(' r ','r ').removesuffix(' r')+('r' if a[-1]=='r' else ''))
def pair(h,e):return [h,spell(sound(h)),e]
pos=dict(zip('名动形代数副助连介量叹','noun verb adjective pronoun numeral adverb particle conjunction preposition classifier interjection'.split()))
pos.update({'数量':'quantity','后缀':'suffix','前缀':'prefix','':'phrase'})
codes=dict(zip('ndvacpmqrix','noun adverb verb adjective conjunction particle classifier preposition pronoun interjection phrase'.split()))
measure={}
for l in '''本 běn 书 课本 词典 字典 本子 笔记本 电子书 杂志
张 zhāng 桌子 票 门票 机票 照片 纸 地图 卡 银行卡 信用卡
位 wèi 老师 医生 先生 女士 朋友 客户 同事 经理 学生 大学生 分析师 律师 警察 警官 实习生 股东 画家 司机 记者 客人 创始人
只 zhī 猫 狗 鸟 鸡 大熊猫
条 tiáo 鱼 裤子 短裤 裙子 路 河 街 马路 消息 新闻
件 jiàn 衣服 上衣 大衣 衬衫 事 事情 礼物 行李
家 jiā 公司 银行 医院 商店 企业 饭店 餐馆 饭馆 店 超市 酒店 电影院 书店 投资银行 酒吧 药店
辆 liàng 车 自行车 汽车 出租车 公交车
架 jià 飞机
台 tái 电视 电脑 洗衣机 冰箱 空调 相机
部 bù 电影 手机
双 shuāng 筷子 鞋 眼睛
把 bǎ 伞 椅子 勺子 钥匙
杯 bēi 水 果汁 咖啡 茶 牛奶 奶茶 绿茶 红茶 啤酒
碗 wǎn 米饭 面条儿
封 fēng 信 邮件
份 fèn 报告 合同 工作 礼物 作业 报纸
支 zhī 笔 铅笔
间 jiān 教室 房间 办公室
所 suǒ 学校 大学 小学 中学 医院
朵 duǒ 花
首 shǒu 歌
个 gè 人 孩子 苹果 包子 鸡蛋 饺子 杯子 瓶子 名字 小时 月 星期 问题 班 车站 故事 机会 箱子 城市 家庭 男孩 女孩 项目 国家 市场 产品 团队 计划 生日 周末 东西 办法 游戏 机场
棵 kē 树
场 chǎng 比赛 会议 晚会
块 kuài 蛋糕 手表
种 zhǒng 语言 水果 颜色 药
座 zuò 山 桥 楼 城市
头 tóu 牛
门 mén 外语 课
次 cì 旅行 交易 机会
道 dào 题 菜 难题
双 shuāng 手 耳朵
瓶 píng 矿泉水 饮料
根 gēn 香蕉
间 jiān 屋子
笔 bǐ 投资 收入 交易 债务 融资 钱
列 liè 火车 地铁
个 gè 汉字 字 同学 同事 小朋友 小学生 中学生 男朋友 女朋友 男孩儿 女孩儿 小孩儿 姓名 爱好 书包 包 家 词 国 地方 站 主意 目标 计划 任务 原因 结果 地点 会议室 季节 饭店 月亮 盘子 句子 生日 号码 学期 篮球 足球 球 市场 国家 问题 梦 名字 故事 方法 例子 间 会议 习惯 节日
位 wèi 同事 同学 名人 选手 作家 运动员 法官 老板 总统 客人 画家 邻居 叔叔 阿姨 先生 女士 朋友
家 jiā 饭店 商场 咖啡馆 法院 公司 银行
碗 wǎn 面条儿 米饭
张 zhāng 床 名单 照片 纸 桌子 海报
扇 shàn 门
本 běn 杂志
本 běn 词典
套 tào 房子 衣服
场 chǎng 会议 演出 考试 婚礼 比赛
场 cháng 病 雪 雨
顿 dùn 饭 早饭 午饭 晚饭
块 kuài 面包 肉 手表 蛋糕
门 mén 汉语 中文 语言 外语
幅 fú 画
间 jiān 卫生间 洗手间 教室
所 suǒ 高中 初中 中学 小学 大学
通 tōng 电话
种 zhǒng 运动 方法
段 duàn 时间 历史 对话
辆 liàng 公交车 出租车
把 bǎ 钥匙
份 fèn 报纸
根 gēn 线
部 bù 手机
台 tái 机器
只 zhī 羊 鸟 脚
双 shuāng 鞋
项 xiàng 技术 项目 任务 研究
件 jiàn 事儿 衬衫 衣服 行李
首 shǒu 歌'''.splitlines():
 m,p,*terms=l.split()
 for term in terms:measure[term]=m+' '+p
notes={'了':'After an event or at the end for a new situation. Compare 买了书 and 天冷了.','没':'Use 没(有) for something that did not happen.','不':'Usually bú before a fourth tone.','一':'Read yí before tone 4 and yì before tones 1–3 in a quantity.','把':'Also a classifier for handled objects, as in 一把伞.','的':'Put the owner or description before 的, then the noun.','地':'Read de before a verb for manner, dì for ground.','得':'de links a complement, dé means obtain, děi means have to.','只':'zhī counts animals. zhǐ limits a statement.','谁':'Also read shuí.','点':'Compare 三点 (three o’clock) and 点菜 (order dishes).','还':'hái adds or continues. huán returns something.','长':'cháng describes length. zhǎng means grow.','花':'Use with time or money for spend. Use 一朵花 for a flower.','过去':'Time in 过去很忙. Movement in 走过去.','儿':'Here the suffix merges with the preceding syllable. Compare 女儿 nǚ’ér.','子':'A light syllable in many nouns.','着':'Use zhe after a verb for a continuing state.','会':'Compare 会说 (can speak) and 开会 (meet).','喂':'Often sounds like wéi when answering a call.','个':'Often light ge after a number.','为':'Compare 为你 wèi nǐ with 成为 chéngwéi.','元':'One yuan is ten 角 or one hundred 分.','银行':'行 reads háng here. Compare 行吗 xíng ma.','小姐':'Use a surname before this title. 女士 is safer in formal settings.','见':'Add a time before 见 to arrange a meeting.','过':'guò is stressed in cross or pass. Light guo marks experience.','可':'Also used for permission in formal writing, as in 此处可停车.','血':'Also pronounced xiě in casual speech.','干吗':'Casual alternative to 干什么.','操':'Here it means exercises. In isolation it can be vulgar.','万':'10,000. Read 2,500万 as 两千五百万.','亿':'100,000,000. Read 2.5亿 as 两亿五千万.'}
def dump(name,x):Path('Data/'+name+'.json').write_text(json.dumps(x,ensure_ascii=False,indent=1)+'\n')
def generate():
 out=[];lines=Path('Author/rows').read_text().splitlines()
 assert len(lines)==len(words)
 for i,(w,py,line,sy) in enumerate(zip(words,pys,lines,syll)):
  gloss,h,e=re.fullmatch('([^一-鿿]+)([一-鿿，]+) (.+)',line).groups()
  assert w in h,(w,h)
  if i<len(hs):
   p=readings[i][2]
  else:p=codes[gloss[0]];gloss=gloss[1:]
  if w=='亿':p='numeral'
  if w=='儿':p='suffix'
  if w=='信任':p='noun / verb'
  stop='？' if e.endswith('?') else '！' if e.endswith('!') else '。'
  a=sound(h);b=h.index(w)
  assert sy==a[b:b+len(w)] or w in ('一','不','个'),(i+1,w,py,h,spell(a))
  row=i+1 if i<len(hs) else 0
  out.append(dict(id='h'+str(row) if row else 'x'+w,h=w,py=py,numeric=num(sy),en=gloss,pos=p,rank=F.index(w)+1 if w in F else 0,row=row,level=int(hs[i][2][0]) if row else 0,legacy=w in Path('hsk.txt').read_text().split(),biz=w in B,old=w in L,ex=pair(h+stop,e+('.' if e[-1] not in '.!?' else '')),cl=measure.get(w,'') if 'noun' in p.split(' / ') else '',note=notes.get(w,'')))
 assert len(set(w['ex'][0] for w in out))==len(out)
 dump('words',out)
if __name__=='__main__':generate()
