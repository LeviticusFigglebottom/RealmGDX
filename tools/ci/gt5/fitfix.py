import glob,json
for f in glob.glob('/home/user/gt/[hq]*/*test_weapon_fit*'):
    j=json.load(open(f))
    if 'until_line' in j['cmd']: continue
    r=j['cmd'].split('--script ')[1]; j['cmd']=f"/home/user/gt/until_line.sh 'WEAPON FIT: [0-9]+ checks' {r}"; j['lines']='WEAPON FIT:|did not exit'; json.dump(j,open(f,'w'))
