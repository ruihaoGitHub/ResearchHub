"""Presentation-level test: role-scope, counts, empty states. No MySQL required."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from role_dashboard import build_role_dashboard

t=build_role_dashboard('teacher',2,[{'owner_id':'2','status':'executing','name':'A','outputs':'3'},{'owner_id':'9','status':'closed','name':'not owned','outputs':'100'}],[{}],[],[],[],[])
assert [x[1] for x in t['metrics']]==[1,1,1,3]
assert t['distribution']['total']==1 and t['bars'][0]['label']=='A'
s=build_role_dashboard('student',3,[],[],[{'status':'executing','left_at':None},{'status':'closed','left_at':None},{'status':'executing','left_at':'2026-01-01'}],[{'type':'paper'}],[{'status':'pending'},{'status':'rejected'}],[{}])
assert [x[1] for x in s['metrics']]==[1,1,1,1] and s['distribution']['total']==3
e=build_role_dashboard('student',3,[],[],[],[],[],[])
assert e['distribution']['total']==0 and e['bars']==[]
assert build_role_dashboard('admin',1,[],[],[],[],[],[]) is None
print('PASS role-scoped dashboard, correct metrics and empty states')
