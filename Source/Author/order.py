from pathlib import Path
def table(f):return [s.split('\t') for s in Path('Data/'+f+'.tsv').read_text().splitlines()]
hs=table('hsk')
H=[s[0] for s in hs];F=[s[0] for s in table('rank')]
L=[s.split()[0] for s in open('vocab.txt') if s.strip()!='+']
B=[s.split()[0] for s in Path('vocab.txt').read_text().split('\n+\n')[1].splitlines() if s]
words=H+[w for w in F if w not in H]+[w for w in L if w not in H+F]
if __name__=='__main__':
 lines=Path('Author/rows').read_text().splitlines()
 for i,(w,l) in enumerate(zip(words,lines)):
  if w not in l:print(i+1,w,l)
 print(len(lines))
 for i in range(1000,len(words),10):print(i+1,*words[i:i+10])
