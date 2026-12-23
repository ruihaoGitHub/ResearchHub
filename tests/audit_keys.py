"""Compare exact key column order and foreign-key endpoint pairs with PDM, not just counts."""
import sys, collections, xml.etree.ElementTree as ET
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
n={'o':'object','a':'attribute','c':'collection'}
r=ET.parse(app.BASE/'models/ieee_research_PDM_v1.1.pdm')
objects={e.attrib['Id']:e for e in r.iter() if 'Id' in e.attrib}
def code(e):return e.findtext('a:Code',namespaces=n)
def ref(e,path):return objects[e.find(path,n).attrib['Ref']]
def codes(e,path):return tuple(code(objects[x.attrib['Ref']]) for x in e.findall(path,n))
pk=set(); uk=set(); fk=set(); idx=set()
for t in r.findall('.//o:Table',n):
 if 'Id' not in t.attrib:continue
 tn=code(t); primary=ref(t,'c:PrimaryKey/o:Key')
 for k in t.findall('c:Keys/o:Key',n):
  entry=(tn,codes(k,'c:Key.Columns/o:Column'))
  (pk if k is primary else uk).add(entry)
 for i in t.findall('c:Indexes/o:Index',n):
  cols=codes(i,'c:IndexColumns/o:IndexColumn/c:Column/o:Column')
  if code(i) in ('UX_member_application_source','UX_member_invitation_source'):uk.add((tn,cols))
  if code(i)=='IX_task_status_due':idx.add((tn,cols))
for e in r.findall('.//o:Reference',n):
 if 'Id' not in e.attrib:continue
 joins=e.findall('c:Joins/o:ReferenceJoin',n)
 fk.add((code(ref(e,'c:ChildTable/o:Table')),tuple(code(ref(j,'c:Object2/o:Column')) for j in joins),code(ref(e,'c:ParentTable/o:Table')),tuple(code(ref(j,'c:Object1/o:Column')) for j in joins)))
actual_pk=set();actual_uk=set();actual_fk=set()
groups=collections.defaultdict(list)
for row in app.rows(f"SELECT c.TABLE_NAME t,c.CONSTRAINT_NAME n,c.CONSTRAINT_TYPE kind,k.COLUMN_NAME col,k.REFERENCED_TABLE_NAME rt,k.REFERENCED_COLUMN_NAME rc FROM information_schema.TABLE_CONSTRAINTS c JOIN information_schema.KEY_COLUMN_USAGE k USING(CONSTRAINT_SCHEMA,TABLE_NAME,CONSTRAINT_NAME) WHERE c.CONSTRAINT_SCHEMA='{app.DB}' ORDER BY c.TABLE_NAME,c.CONSTRAINT_NAME,k.ORDINAL_POSITION"):
 groups[(row['t'],row['n'],row['kind'])].append(row)
for (t,name,kind),rs in groups.items():
 cols=tuple(x['col'] for x in rs)
 if kind=='PRIMARY KEY':actual_pk.add((t,cols))
 elif kind=='UNIQUE':actual_uk.add((t,cols))
 elif kind=='FOREIGN KEY':actual_fk.add((t,cols,rs[0]['rt'],tuple(x['rc'] for x in rs)))
print('Primary keys:',len(pk),len(actual_pk),'exact match:',pk==actual_pk);assert pk==actual_pk
print('Foreign key endpoint mappings:',len(fk),len(actual_fk),'exact match:',fk==actual_fk);assert fk==actual_fk,(fk-actual_fk,actual_fk-fk)
print('Model unique keys:',len(uk),'actual:',len(actual_uk),'all model keys enforced:',uk<=actual_uk);assert uk<=actual_uk
extra={('project_member',('research_project_project_id','active_user_id')),('reimbursement_item',('reimbursement_item_voucher_no',))}
print('Additional unique keys:',sorted(actual_uk-uk));assert actual_uk-uk==extra
stat=collections.defaultdict(list)
for x in app.rows(f"SELECT TABLE_NAME t,INDEX_NAME n,COLUMN_NAME c FROM information_schema.STATISTICS WHERE TABLE_SCHEMA='{app.DB}' ORDER BY TABLE_NAME,INDEX_NAME,SEQ_IN_INDEX"):
 stat[x['t'],x['n']].append(x['c'])
assert idx and idx<={(t,tuple(v)) for (t,_),v in stat.items()};print('Non-key query index column order matched:',idx)
for x in app.rows(f"SELECT CONSTRAINT_NAME n,UPDATE_RULE u,DELETE_RULE d FROM information_schema.REFERENTIAL_CONSTRAINTS WHERE CONSTRAINT_SCHEMA='{app.DB}'"):
 assert x['u']=='RESTRICT' and x['d']=='RESTRICT',x
print('All 48 foreign keys restrict UPDATE/DELETE')
print('PASS exact physical key contract')
