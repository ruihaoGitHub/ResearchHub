import os,shlex,subprocess,threading,concurrent.futures
cmd=shlex.split(os.environ.get('MYSQL_COMMAND','mysql -uroot'))+['--batch','--skip-column-names',os.environ.get('TEST_DB','ieee_research')]
def run(s): return subprocess.run(cmd+['-e',s],capture_output=True,text=True)
def good(name,s,expected):
 r=run(s); assert r.returncode==0 and r.stdout.strip()==expected,(name,r.stderr,r.stdout); print('PASS',name,r.stdout.strip())
def bad(name,s,fragment):
 r=run(s); assert r.returncode and fragment in r.stderr,(name,r.stderr); print('PASS',name,r.stderr.strip().splitlines()[-1])
good('initial budget','SELECT remaining_amount FROM v_budget_execution WHERE budget_item_id=1','2000.00')
bad('teacher cannot approve','CALL sp_approve_reimbursement(2,2)','Only admin')
b=threading.Barrier(2)
def race(i): b.wait(); return run(f'CALL sp_approve_reimbursement({i},1)')
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as e: results=list(e.map(race,[2,3]))
assert sorted(r.returncode==0 for r in results)==[False,True],[(r.returncode,r.stderr) for r in results]
assert 'Budget exceeded' in next(r.stderr for r in results if r.returncode),results
print('PASS concurrent reimbursement: one approved, one rejected (Budget exceeded)')
good('budget remaining','SELECT remaining_amount FROM v_budget_execution WHERE budget_item_id=1','500.00')
good('pending reimbursement retained','SELECT COUNT(*) FROM reimbursement WHERE reimbursement_reimbursement_status="pending"','1')
bad('repeat approval','CALL sp_approve_reimbursement((SELECT reimbursement_reimbursement_id FROM reimbursement WHERE reimbursement_reimbursement_status="approved"),1)','not pending')
