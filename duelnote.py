import glob
W='/home/user/w/res/1230_200915_dungeons-duel_gt3/'
o=[]; T=[]
for k in ('old_readers_old','old_readers_new','new_readers_old','new_readers_new','apart_readers_new','plain_readers_new'):
    try: L=[l.rstrip() for l in open(W+f'duel2_games_{k}.log') if l.startswith(('DUEL','TABLE')) or 'SCRIPT ERROR' in l]
    except OSError: continue
    o+=L; T+=[l for l in L if l.startswith('TABLE')]
head=open(W+'HEAD.md').read() if glob.glob(W+'HEAD.md') else ''
open(W+'NOTE.md','w').write("```\n"+"\n".join(T)+"\n```\n\n"+head+"\n**Every line, whole:**\n\n```\n"+"\n".join(o)+"\n```\n")
print("\n".join(T))
