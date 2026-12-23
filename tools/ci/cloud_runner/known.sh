#!/bin/bash
# mark all reds up to now as read
python3 -c "
import json
print(' '.join(json.loads(l)['id'] for l in open('/home/user/gt7/results.jsonl')))" > /home/user/gt7/known_red.txt
