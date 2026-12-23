-- Optional synthetic demonstration, not test results or real university records.
INSERT INTO user_account(user_account_login_name,user_account_password_hash,user_account_display_name,user_account_system_role,user_account_account_status,user_account_created_at)
 SELECT 'teacher_b',user_account_password_hash,'教师乙','teacher','active',NOW() FROM user_account WHERE user_account_login_name='teacher';
INSERT INTO teacher_profile(user_account_user_id,teacher_profile_employee_no,teacher_profile_academic_title,teacher_profile_department,teacher_profile_research_direction)
 SELECT user_account_user_id,'T002','教师','人工智能学院','计算机视觉' FROM user_account WHERE user_account_login_name='teacher_b';
SET @tb=(SELECT user_account_user_id FROM user_account WHERE user_account_login_name='teacher_b');
-- Rename baseline fixture for presentation only.
UPDATE research_project SET research_project_project_name='智能感知实验平台',research_project_objective='探索传感器数据处理与实验平台构建' WHERE research_project_project_no='P002';
UPDATE student_application SET student_application_motivation='希望参与物理建模与仿真实验，具备 Python 基础。' WHERE student_application_application_id=1;
UPDATE student_application SET student_application_motivation='对碰撞预测感兴趣，希望学习数据分析。' WHERE student_application_application_id=2;
UPDATE recruitment SET recruitment_description='Python 编程、物理建模基础；参与碰撞实验与数据分析。' WHERE recruitment_recruitment_id=1;
UPDATE recruitment SET recruitment_description='协助整理实验结果，适合初次参与科研的同学。' WHERE recruitment_recruitment_id=2;
CALL sp_accept_member('application',1,2);
CALL sp_create_project(@tb,'P003','多模态图像理解','探索图像与文本信息融合及鲁棒识别。',CURRENT_DATE,CURRENT_DATE+INTERVAL 180 DAY);
SET @p=(SELECT research_project_project_id FROM research_project WHERE research_project_project_no='P003');
CALL sp_submit_proposal(@p,@tb,'研究计划：数据准备、模型训练、鲁棒性评价。');
SET @pro=(SELECT MAX(project_proposal_proposal_id) FROM project_proposal WHERE research_project_project_id=@p);
CALL sp_decide_proposal(@pro,1,1,'同意立项'); CALL sp_advance_project(@p,@tb,'recruiting');
CALL sp_portal_write('recruit',@tb,@p,JSON_OBJECT('a','熟悉 Python 或有计算机视觉兴趣；招募 3 人，欢迎初学者。','x',3,'end',DATE_FORMAT(NOW()+INTERVAL 21 DAY,'%Y-%m-%d %H:%i:%s')));
CALL sp_create_project(2,'P004','机器人策略学习','研究轻量机器人操作策略，形成可复现实验。',CURRENT_DATE,CURRENT_DATE+INTERVAL 180 DAY);
SET @p=(SELECT research_project_project_id FROM research_project WHERE research_project_project_no='P004');
CALL sp_submit_proposal(@p,2,'比较策略训练方案，记录实验和评估结果。');
SET @pro=(SELECT MAX(project_proposal_proposal_id) FROM project_proposal WHERE research_project_project_id=@p);
CALL sp_decide_proposal(@pro,1,1,'同意立项'); CALL sp_advance_project(@p,2,'recruiting');
CALL sp_portal_write('recruit',2,@p,JSON_OBJECT('a','对机器人学习感兴趣。','x',3,'end',DATE_FORMAT(NOW()+INTERVAL 21 DAY,'%Y-%m-%d %H:%i:%s')));
SET @r=(SELECT MAX(recruitment_recruitment_id) FROM recruitment WHERE research_project_project_id=@p);
CALL sp_portal_write('apply',3,@p,JSON_OBJECT('x',@r,'a','希望开展强化学习实验。'));
SET @a=(SELECT MAX(student_application_application_id) FROM student_application WHERE recruitment_recruitment_id=@r);
CALL sp_accept_member('application',@a,2);CALL sp_advance_project(@p,2,'executing');
CALL sp_register_output(@p,3,'report','机器人策略基线实验记录',NULL,NULL);
SET @o=(SELECT MAX(research_output_output_id) FROM research_output WHERE research_project_project_id=@p);
CALL sp_claim_output(@o,3,'基线实现与实验验证',NULL);
SET @c=(SELECT MAX(output_claim_claim_id) FROM output_claim WHERE research_output_output_id=@o);
CALL sp_decide_claim(@c,2,1,'确认实验贡献');
CALL sp_create_project(@tb,'P005','轻量视觉识别','探索小样本识别方法。',CURRENT_DATE,CURRENT_DATE+INTERVAL 150 DAY);
SET @p=(SELECT research_project_project_id FROM research_project WHERE research_project_project_no='P005');
CALL sp_submit_proposal(@p,@tb,'申请立项：完成实验基线及研究报告。');
-- V0.7: enrich the synthetic analysis data through existing business routines.
SET @p=(SELECT research_project_project_id FROM research_project WHERE research_project_project_no='P004');
CALL sp_register_output(@p,3,'code','策略训练与评估代码',NULL,NULL);
CALL sp_register_output(@p,3,'report','仿真结果与误差分析',NULL,NULL);
CALL sp_portal_write('budget',2,@p,JSON_OBJECT('a','仿真实验和设备费用'));
CALL sp_portal_write('budget_item',2,@p,JSON_OBJECT('a','实验设备','amount',6000));
CALL sp_portal_write('budget_item',2,@p,JSON_OBJECT('a','计算资源','amount',4000));
CALL sp_portal_write('approve_budget',1,@p,JSON_OBJECT());
SET @bi=(SELECT bi.budget_item_budget_item_id FROM budget_item bi JOIN project_budget pb USING(project_budget_budget_id) WHERE pb.research_project_project_id=@p AND bi.budget_item_category_name='计算资源');
CALL sp_portal_write('reimburse',3,@p,JSON_OBJECT('x',@bi,'a','仿真计算资源','b','SHOW-V07-001','amount',1800));
SET @rr=(SELECT MAX(reimbursement_reimbursement_id) FROM reimbursement WHERE research_project_project_id=@p);
CALL sp_approve_reimbursement(@rr,1);
CALL sp_portal_write('reimburse',3,@p,JSON_OBJECT('x',@bi,'a','实验评估计算资源','b','SHOW-V07-002','amount',700));
SET @rr=(SELECT MAX(reimbursement_reimbursement_id) FROM reimbursement WHERE research_project_project_id=@p);
CALL sp_approve_reimbursement(@rr,1);
CALL sp_portal_write('pay',1,@p,JSON_OBJECT('x',@rr));
SET @p=(SELECT research_project_project_id FROM research_project WHERE research_project_project_no='P002');
CALL sp_register_output(@p,2,'paper','传感器融合研究论文草稿',NULL,NULL);
CALL sp_submit_change(@p,2,'end_date',DATE_FORMAT(CURRENT_DATE+INTERVAL 20 DAY,'%Y-%m-%d'),'演示：调整研究周期');
SET @ch=(SELECT MAX(change_request_change_id) FROM change_request WHERE research_project_project_id=@p);
CALL sp_decide_change(@ch,1,1,'同意调整');
