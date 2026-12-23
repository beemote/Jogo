import re,sys,glob
for f in glob.glob('scripts/*.gd'):
    L=open(f).read().split('\n')
    for i,l in enumerate(L):
        ind=len(l)-len(l.lstrip('\t')); s=l.strip()
        n=len(re.findall(r'(?:^|[:;]\s)(?:if|for|while|elif|else)\b[^;]*?:(?=\s)',s))
        nx=L[i+1] if i+1<len(L) else ''
        ni=len(nx)-len(nx.lstrip('\t'))
        if n>=1 and nx.strip() and ni>ind and not s.endswith((':','(','[','{','\\',',')): print(f,i+1,'BLOCO',s[:110])
        if n>=2 and ni==ind and re.match(r'(else|elif)\b',nx.strip()): print(f,i+1,'ELSE',s[:110])
        elif re.match(r'(else|elif)\b',nx.strip()) and ni<ind: pass
