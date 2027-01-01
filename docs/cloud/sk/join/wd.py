import sys,re,difflib
f=sys.argv[1]; s=open(f,encoding='utf8').read()
for n,m in enumerate(re.finditer(r'<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',s,re.S)):
    o,t=(re.findall(r'\s+|[^\s]+',x) for x in m.groups()); print('#',n)
    for a,i,j,k,l in difflib.SequenceMatcher(None,o,t,False).get_opcodes():
        if a!='equal': print('  ',a,'| ctx',''.join(o[max(0,i-8):i])[-50:].replace('\n','⏎'),'| OURS:',''.join(o[i:j])[:900],'| THEIRS:',''.join(t[k:l])[:900])
