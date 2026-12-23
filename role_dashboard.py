"""Role-scoped presentation models. Aggregate only already authorized read-model rows."""
from collections import Counter

STATE_INFO=[
 ('draft','草稿','#9daeb1'),('submitted','待立项','#d39543'),
 ('approved','已批准','#85a49f'),('recruiting','招募中','#58a59e'),
 ('executing','执行中','#18867c'),('closing','待结题','#8d80bb'),
 ('closed','已结题','#397c56')]
OUTPUT_TYPES={'paper':'论文','code':'代码','patent':'专利','report':'研究报告'}
def distribution(counts,items):
    total=sum(counts.values()); pos=0; segments=[]; legend=[]
    for key,label,color in items:
        n=counts.get(key,0)
        legend.append(dict(key=key,label=label,color=color,count=n))
        if n and total:
            end=pos+100*n/total
            segments.append(f'{color} {pos:.6f}% {end:.6f}%')
            pos=end
    return dict(total=total,legend=legend,gradient=','.join(segments) or '#e3ebed 0% 100%')

def build_role_dashboard(role,uid,all_projects,pending,portfolio,outputs,claims,opportunities):
    if role=='teacher':
        owned=[p for p in all_projects if str(p['owner_id'])==str(uid)]
        counts=Counter(p['status'] for p in owned)
        states=distribution(counts,STATE_INFO)
        rows=sorted(owned,key=lambda p:(-int(p.get('outputs') or 0),str(p['name'])))[:4]
        peak=max([1]+[int(p.get('outputs') or 0) for p in rows])
        return dict(metrics=[
          ('负责课题',len(owned),'全部状态','projects'),
          ('正在研究',counts['executing'],'当前执行中','active'),
          ('待我处理',len(pending),'需要处理的事项','pending'),
          ('登记成果',sum(int(p.get('outputs') or 0) for p in owned),'负责课题内的累计登记','outputs')],
          distribution=states,distribution_title='负责课题 · 生命周期',center_label='负责课题',
          bars_title='课题成果登记情况',bars_note='登记成果数量，不代表已发表论文或科研质量',
          bars=[dict(label=p['name'],count=int(p.get('outputs') or 0),width=100*int(p.get('outputs') or 0)/peak) for p in rows])
    if role=='student':
        active=[p for p in portfolio if not p.get('left_at') and p.get('status')!='closed']
        counts=Counter(c.get('status') for c in claims)
        counts['approved']=len(outputs)
        states=distribution(counts,[('approved','已确认','#307e6b'),('pending','待教师确认','#d39343'),('rejected','已退回','#cc6b61')])
        types=Counter(OUTPUT_TYPES.get(o.get('type'),'其他') for o in outputs)
        peak=max([1]+list(types.values()))
        return dict(metrics=[
          ('当前参与',len(active),'未退出且未结题','active'),
          ('已确认成果',len(outputs),'经教师审核确认','outputs'),
          ('待确认认领',counts['pending'],'等待教师确认','pending'),
          ('可申请机会',len(opportunities),'符合当前申请条件','projects')],
          distribution=states,distribution_title='成果与贡献 · 审核状态',center_label='贡献记录',
          bars_title='已确认成果类型',bars_note='只统计自己经教师确认的成果',
          bars=[dict(label=k,count=v,width=100*v/peak) for k,v in sorted(types.items(),key=lambda p:(-p[1],p[0]))])
    return None
