"""Altura do assento: lê 'sela X' dos registros das criaturas e reescreve ASSENTO. uso: assento.py registro..."""
import re,sys
d={}
for f in sys.argv[1:]:
    for l in open(f):
        m=re.match(r'PRONTO (\w+) .*sela ([\d.]+)',l)
        if m and float(m[2])>0: d[m[1]]=float(m[2])
p='scripts/itens.gd'; s=open(p).read(); A=dict(re.findall(r'"(\w+)": (\[[^\]]+\])',re.search(r'const ASSENTO := \{(.*)\}',s)[1]))
for k,z in d.items(): A[k]=f'[{z-.74:.2f}, 0.0]'
s=re.sub(r'const ASSENTO := \{.*\}','const ASSENTO := {'+', '.join(f'"{k}": {v}' for k,v in A.items())+'}',s); open(p,'w').write(s); print(A)
