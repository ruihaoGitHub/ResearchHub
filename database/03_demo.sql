-- Synthetic test fixtures only. Public demonstration credentials only; never use in production.
INSERT INTO user_account VALUES (1,'admin','scrypt$098c94f4008438b9773326c249435097$851813e15ebd54383648bca90da3661ac94096d72c8702c02e7476fa578f39860fba1576fcfa0ecb2e3f4a081ca2e8502140c6cff7a50581f9d31eab60a2a0b8','管理员','admin','active',NULL,NOW()),(2,'teacher','scrypt$098c94f4008438b9773326c249435097$851813e15ebd54383648bca90da3661ac94096d72c8702c02e7476fa578f39860fba1576fcfa0ecb2e3f4a081ca2e8502140c6cff7a50581f9d31eab60a2a0b8','教师甲','teacher','active',NULL,NOW()),(3,'student_a','scrypt$098c94f4008438b9773326c249435097$851813e15ebd54383648bca90da3661ac94096d72c8702c02e7476fa578f39860fba1576fcfa0ecb2e3f4a081ca2e8502140c6cff7a50581f9d31eab60a2a0b8','学生甲','student','active',NULL,NOW()),(4,'student_b','scrypt$098c94f4008438b9773326c249435097$851813e15ebd54383648bca90da3661ac94096d72c8702c02e7476fa578f39860fba1576fcfa0ecb2e3f4a081ca2e8502140c6cff7a50581f9d31eab60a2a0b8','学生乙','student','active',NULL,NOW()),(5,'student_c','scrypt$098c94f4008438b9773326c249435097$851813e15ebd54383648bca90da3661ac94096d72c8702c02e7476fa578f39860fba1576fcfa0ecb2e3f4a081ca2e8502140c6cff7a50581f9d31eab60a2a0b8','学生丙','student','active',NULL,NOW());
INSERT INTO teacher_profile VALUES(1,2,'T001','教师','人工智能学院',NULL);
INSERT INTO student_profile VALUES(1,3,'S001','IEEE','计算机',NULL),(2,4,'S002','IEEE','计算机',NULL),(3,5,'S003','IEEE','计算机',NULL);
INSERT INTO research_project VALUES(1,1,'P001','接触动力学建模','验证碰撞预测误差',CURRENT_DATE-INTERVAL 3 DAY,CURRENT_DATE+INTERVAL 180 DAY,'recruiting',NOW()),(2,1,'P002','其他研究课题','测试权限边界',CURRENT_DATE-INTERVAL 3 DAY,CURRENT_DATE+INTERVAL 180 DAY,'executing',NOW());
INSERT INTO recruitment VALUES(1,1,'一名学生',1,NOW()-INTERVAL 1 DAY,NOW()+INTERVAL 30 DAY,'open'),(2,1,'补充招募',2,NOW()-INTERVAL 1 DAY,NOW()+INTERVAL 30 DAY,'open');
INSERT INTO student_application VALUES(1,1,1,NULL,'申请',NOW(),'pending',NULL,NULL),(2,1,2,NULL,'申请',NOW(),'pending',NULL,NULL);
INSERT INTO teacher_invitation VALUES(1,2,1,3,'邀请',NOW(),'pending',NULL);
INSERT INTO project_member(project_member_member_id,research_project_project_id,user_account_user_id,project_member_member_role,project_member_joined_at,project_member_join_source) VALUES(1,1,2,'leader',NOW(),'direct'),(2,2,2,'leader',NOW(),'direct');
INSERT INTO research_phase VALUES(1,1,'验证',1,CURRENT_DATE-INTERVAL 3 DAY,CURRENT_DATE+INTERVAL 30 DAY,'active');
INSERT INTO milestone VALUES(1,1,'碰撞实验',CURRENT_DATE+INTERVAL 30 DAY,'可复现','pending',NULL);
INSERT INTO research_task VALUES(1,1,'刚度扫描','控制变量',CURRENT_DATE+INTERVAL 29 DAY,'pending',NULL);
INSERT INTO project_budget VALUES(1,1,1,'测试预算','approved',NOW());
INSERT INTO budget_item VALUES(1,1,'设备费',10000);
INSERT INTO reimbursement VALUES(1,1,1,1,'设备',NOW(),'paid',NOW(),'已支付',NOW()),(2,1,1,NULL,'设备',NOW(),'pending',NULL,NULL,NULL),(3,1,1,NULL,'设备',NOW(),'pending',NULL,NULL,NULL);
INSERT INTO reimbursement_item VALUES(1,1,1,8000,'V001','已支付'),(2,2,1,1500,'V002','申请一'),(3,3,1,1500,'V003','申请二');
