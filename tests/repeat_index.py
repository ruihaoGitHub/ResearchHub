"""Repeat paired EXPLAIN ANALYZE runs on a dedicated perf_task fixture.
First execute 09_index_experiment.sql in an isolated benchmark database.
Use MYSQL_COMMAND and TEST_DB to select that database. Does not write data.
"""
import os,shlex,subprocess,re,statistics
cmd=shlex.split(os.environ.get('MYSQL_COMMAND','mysql -uroot'))+['--batch','--skip-column-names','--raw',os.environ.get('TEST_DB','ieee_index_test')]
def run(sql):return subprocess.run(cmd,input=sql,text=True,capture_output=True,check=True).stdout
assert run('SELECT COUNT(*) FROM perf_task;').strip()=='100000'
where=" WHERE research_task_task_status='pending' AND research_task_due_date BETWEEN '2026-12-01' AND '2026-12-07'"
assert run('SELECT COUNT(*) FROM perf_task'+where).strip()=='189'
queries={'scan':'EXPLAIN ANALYZE SELECT COUNT(*) FROM perf_task IGNORE INDEX(IX_task_status_due)'+where,'index':'EXPLAIN ANALYZE SELECT COUNT(*) FROM perf_task'+where}
def measure(k):
 s=run(queries[k]);m=re.search(r'actual time=[\d.]+\.\.([\d.]+) rows=1 loops=1',s);assert m,s
 assert ('Table scan on perf_task' if k=='scan' else 'index range scan on perf_task using IX_task_status_due') in s,s
 return float(m.group(1))
for k in queries:measure(k)
results={k:[] for k in queries}
for i in range(10):
 for k in (['scan','index'] if i%2==0 else ['index','scan']):results[k].append(measure(k))
 print(f"pair {i+1:02d}: scan={results['scan'][-1]} ms, index={results['index'][-1]} ms")
for k,v in results.items(): print(f'{k}: median={statistics.median(v):.4f} ms, min={min(v):.4f}, max={max(v):.4f}')
print(f"ratio of medians={statistics.median(results['scan'])/statistics.median(results['index']):.2f}")
print('10 paired warm-cache measurements; synthetic dataset; server iterator times, not HTTP latency.')
