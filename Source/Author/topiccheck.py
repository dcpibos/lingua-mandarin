from order import *
from collections import Counter
for j,g in enumerate(Path('Author/topics').read_text().split('#H')[1:]):
 arr=Counter(r[0] for r in hs if int(r[2][0])==j+3)
 lines=g.splitlines()[1:]
 for line in lines:
  title,words,*other=line.split('|')
  for w in words.split():
   arr[w]-=1
   if arr[w]<0:print('extra',w,title)
 print(j+1,len(lines),list(arr.elements()))
