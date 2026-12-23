"""Compare PDM's physical table/column contract with live MySQL. Python standard library only."""
import sys,xml.etree.ElementTree as ET
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import app
ns={'o':'object','a':'attribute','c':'collection'}
r=ET.parse(app.BASE/'models/ieee_research_PDM_v1.1.pdm')
model={}
for t in r.findall('.//o:Table',ns):
 if 'Id' not in t.attrib:continue
 name=t.findtext('a:Code',namespaces=ns)
 model[name]={c.findtext('a:Code',namespaces=ns):(c.findtext('a:DataType',namespaces=ns), 'NO' if c.findtext('a:Column.Mandatory',namespaces=ns)=='1' else 'YES') for c in t.findall('c:Columns/o:Column',ns)}
actual={}
for c in app.rows(f"SELECT TABLE_NAME t,COLUMN_NAME c,COLUMN_TYPE typ,IS_NULLABLE nullable,EXTRA extra FROM information_schema.COLUMNS JOIN information_schema.TABLES USING(TABLE_SCHEMA,TABLE_NAME) WHERE TABLE_SCHEMA='{app.DB}' AND TABLE_TYPE='BASE TABLE' ORDER BY TABLE_NAME,ORDINAL_POSITION"):
 actual.setdefault(c['t'],{})[c['c']]=c
assert set(model)==set(actual),(set(model)-set(actual),set(actual)-set(model))
print('Tables matched:',len(model))
missing=[];extra=[];mismatch=[]
for t,cs in model.items():
 for c,(typ,nullable) in cs.items():
  if c not in actual[t]:missing.append((t,c));continue
  a=actual[t][c]
  if (typ.lower(),nullable)!=(a['typ'].lower(),a['nullable']):mismatch.append((t,c,typ,nullable,a['typ'],a['nullable']))
 extra.extend((t,c,a['extra']) for c,a in actual[t].items() if c not in cs)
print('Model business columns:',sum(map(len,model.values())))
print('Actual columns:',sum(map(len,actual.values())))
print('Missing columns:',missing,'\nAdditional columns:',extra,'\nType/nullability differences:',mismatch)
print('Auto-increment columns:',sum(a['extra']=='auto_increment' for cs in actual.values() for a in cs.values()))
assert not missing and not mismatch and [(t,c) for t,c,_ in extra]==[('project_member','active_user_id')]
print('PASS business column contract')
for c in app.rows(f"SELECT CONSTRAINT_TYPE kind,COUNT(*) n FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA='{app.DB}' GROUP BY CONSTRAINT_TYPE"):
 print(c['kind'],c['n'])
