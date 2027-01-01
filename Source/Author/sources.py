from pathlib import Path
import re,hashlib,sys
root=Path(sys.argv[1])
import pymupdf
if not __debug__:raise RuntimeError('Run without optimization')
assert hashlib.sha256((root/'HSK.pdf').read_bytes()).hexdigest()=='d8b6646599bc9a0c9616a4cb06d4b37461f8792f70a3171016d00fcd8eda09ad','PDF snapshot changed. Inspect before re-extracting.'
doc=pymupdf.open(root/'HSK.pdf')
hs=[]
for i in range(79,104):
 t=doc[i].get_text().split('词性\n')[1].split('汉考国际')[0]
 for j in range(40):
  n=len(hs)+1
  end='\n'+str(n+1)+'\n'
  a=t.split(end)[0].strip().splitlines()
  assert int(a[0])==n and a[1][0]==str(1+(n>300)+(n>500)),a
  assert len(a) in (4,5),(n,a)
  hs.append([re.match('[一-鿿]+',a[2])[0],a[0],a[1][0]])
  t=t[len('\n'.join(a))+1:]
f=[]
for i in range(1,11):
 t=(root/f'{i}.html').read_text()
 for n,h in re.findall(r'frequency-position" aria-hidden="true">([0-9,]+)</span>.*?class="row-hanzi" lang="zh-Hans">([^<]+)<',t):
  n=n.replace(",","");assert int(n)==len(f)+1
  f.append([h,n])
for rows,sha in [(hs,'05f24309ecf036681f68d8ea9fd5bfe337cfdcd181419973a87f4d14883909ae'),(f,'7f7bf768aa269405b31cd4a5a72a93210027f849973e1ae2176a8315aeb83446')]:
 assert len(rows)==1000 and hashlib.sha256(''.join(x[0]+'\n' for x in rows).encode()).hexdigest()==sha,'Source list changed. Review before replacing the snapshot.'
for name,ls in [('hsk',hs),('rank',f)]:
 s=''.join(x[0]+'\n' for x in ls)
 print(name,len(ls),len(set(s.split())),hashlib.sha256(s.encode()).hexdigest())
 Path('Data/'+name+'.tsv').write_text(''.join('\t'.join(x)+'\n' for x in ls))
H=[x[0] for x in hs];F=[x[0] for x in f];L=[l.split()[0] for l in open('vocab.txt') if l.strip()!='+']
assert F[:100]==open('freq.txt').read().split()
print(len(set(H)&set(F)),len(set(F+H)),len(set(F+H+L)))
print([x for x in hs if H.count(x[0])>1])
for j in (80,104):doc[j-1].get_pixmap().save(str(root/f'{j}.png'))
