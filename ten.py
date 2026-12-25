import json,sys
a=json.load(open('/home/user/w/twenty/old.json')); b=json.load(open('/home/user/w/twenty/new.json'))
k=[str(i) for i in range(10) if str(i) in a and str(i) in b]
json.dump({i:a[i] for i in k},open('/home/user/w/twenty/old10.json','w')); json.dump({i:b[i] for i in k},open('/home/user/w/twenty/new10.json','w')); print(len(k))
