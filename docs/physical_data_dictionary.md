# V0.5 实际数据库数据字典
来源：独立 MySQL 8.0.46 测试库 information_schema，2026-12-04。此文件反映实际物理结构；原生 PDM 仍为建模基线。

## academic_activity
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| academic_activity_activity_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| project_member_member_id | int | NO | — |
| academic_activity_activity_type | varchar(30) | NO | — |
| academic_activity_topic | varchar(200) | NO | — |
| academic_activity_starts_at | timestamp | NO | — |
| academic_activity_ends_at | timestamp | NO | — |
| academic_activity_location | varchar(200) | YES | — |
| academic_activity_minutes | text | YES | — |

约束：
- FOREIGN KEY FK_ACADEMIC_R40_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_ACADEMIC_R41_ORGAN_PROJECT_: (project_member_member_id) → project_member (project_member_member_id)
- PRIMARY KEY PRIMARY: (academic_activity_activity_id)
- CHECK ck_activity_dates: (`academic_activity_ends_at` > `academic_activity_starts_at`)

## activity_attendance
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| activity_attendance_attendance_id | int | NO | auto_increment |
| academic_activity_activity_id | int | NO | — |
| project_member_member_id | int | NO | — |
| activity_attendance_attendance_status | varchar(20) | NO | — |
| activity_attendance_confirmed_at | timestamp | YES | — |

约束：
- UNIQUE AK_AK_activity_member: (academic_activity_activity_id, project_member_member_id)
- FOREIGN KEY FK_ACTIVITY_R42_ACTIV_ACADEMIC: (academic_activity_activity_id) → academic_activity (academic_activity_activity_id)
- FOREIGN KEY FK_ACTIVITY_R43_ATTEN_PROJECT_: (project_member_member_id) → project_member (project_member_member_id)
- PRIMARY KEY PRIMARY: (activity_attendance_attendance_id)

## budget_item
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| budget_item_budget_item_id | int | NO | auto_increment |
| project_budget_budget_id | int | NO | — |
| budget_item_category_name | varchar(80) | NO | — |
| budget_item_approved_amount | decimal(14,2) | NO | — |

约束：
- UNIQUE AK_AK_budget_category: (project_budget_budget_id, budget_item_category_name)
- FOREIGN KEY FK_BUDGET_I_R26_BUDGE_PROJECT_: (project_budget_budget_id) → project_budget (project_budget_budget_id)
- PRIMARY KEY PRIMARY: (budget_item_budget_item_id)
- CHECK ck_budget_amount: (`budget_item_approved_amount` >= 0)

## change_request
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| change_request_change_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| teacher_profile_teacher_id | int | NO | — |
| user_account_user_id | int | YES | — |
| change_request_change_type | varchar(30) | NO | — |
| change_request_old_value | text | NO | — |
| change_request_proposed_value | text | NO | — |
| change_request_reason | text | NO | — |
| change_request_submitted_at | timestamp | NO | — |
| change_request_change_status | varchar(20) | NO | — |
| change_request_reviewed_at | timestamp | YES | — |
| change_request_review_comment | text | YES | — |

约束：
- FOREIGN KEY FK_CHANGE_R_R44_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_CHANGE_R_R45_SUBMI_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- FOREIGN KEY FK_CHANGE_R_R46_REVIE_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- PRIMARY KEY PRIMARY: (change_request_change_id)

## milestone
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| milestone_milestone_id | int | NO | auto_increment |
| research_phase_phase_id | int | NO | — |
| milestone_milestone_name | varchar(120) | NO | — |
| milestone_due_date | date | NO | — |
| milestone_acceptance_criteria | text | NO | — |
| milestone_milestone_status | varchar(20) | NO | — |
| milestone_completed_at | timestamp | YES | — |

约束：
- FOREIGN KEY FK_MILESTON_R19_PHASE_RESEARCH: (research_phase_phase_id) → research_phase (research_phase_phase_id)
- PRIMARY KEY PRIMARY: (milestone_milestone_id)

## output_claim
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| output_claim_claim_id | int | NO | auto_increment |
| research_output_output_id | int | NO | — |
| project_member_member_id | int | NO | — |
| teacher_profile_teacher_id | int | YES | — |
| output_claim_contribution_type | varchar(80) | NO | — |
| output_claim_author_order | int | YES | — |
| output_claim_claim_status | varchar(20) | NO | — |
| output_claim_claimed_at | timestamp | NO | — |
| output_claim_reviewed_at | timestamp | YES | — |
| output_claim_review_comment | text | YES | — |

约束：
- FOREIGN KEY FK_OUTPUT_C_R37_OUTPU_RESEARCH: (research_output_output_id) → research_output (research_output_output_id)
- FOREIGN KEY FK_OUTPUT_C_R38_CLAIM_PROJECT_: (project_member_member_id) → project_member (project_member_member_id)
- FOREIGN KEY FK_OUTPUT_C_R39_REVIE_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- PRIMARY KEY PRIMARY: (output_claim_claim_id)

## progress_log
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| progress_log_progress_id | int | NO | auto_increment |
| task_assignment_assignment_id | int | NO | — |
| progress_log_progress_percent | int | NO | — |
| progress_log_progress_note | text | NO | — |
| progress_log_logged_at | timestamp | NO | — |

约束：
- FOREIGN KEY FK_PROGRESS_R23_ASSIG_TASK_ASS: (task_assignment_assignment_id) → task_assignment (task_assignment_assignment_id)
- PRIMARY KEY PRIMARY: (progress_log_progress_id)
- CHECK ck_progress_range: (`progress_log_progress_percent` between 0 and 100)

## project_budget
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| project_budget_budget_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| teacher_profile_teacher_id | int | NO | — |
| project_budget_budget_description | text | NO | — |
| project_budget_budget_status | varchar(20) | NO | — |
| project_budget_created_at | timestamp | NO | — |

约束：
- UNIQUE AK_AK_budget_project: (research_project_project_id)
- FOREIGN KEY FK_PROJECT__R24_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_PROJECT__R25_CREAT_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- PRIMARY KEY PRIMARY: (project_budget_budget_id)

## project_member
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| project_member_member_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| user_account_user_id | int | NO | — |
| student_application_application_id | int | YES | — |
| teacher_invitation_invitation_id | int | YES | — |
| project_member_member_role | varchar(20) | NO | — |
| project_member_joined_at | timestamp | NO | — |
| project_member_left_at | timestamp | YES | — |
| project_member_join_source | varchar(20) | NO | — |
| active_user_id | int | YES | STORED GENERATED |

约束：
- FOREIGN KEY FK_PROJECT__R14_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_PROJECT__R15_MEMBE_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- FOREIGN KEY FK_PROJECT__R16_APPLI_STUDENT_: (student_application_application_id) → student_application (student_application_application_id)
- FOREIGN KEY FK_PROJECT__R17_INVIT_TEACHER_: (teacher_invitation_invitation_id) → teacher_invitation (teacher_invitation_invitation_id)
- PRIMARY KEY PRIMARY: (project_member_member_id)
- UNIQUE ux_active_project_member: (research_project_project_id, active_user_id)
- UNIQUE UX_member_application_source: (student_application_application_id)
- UNIQUE UX_member_invitation_source: (teacher_invitation_invitation_id)
- CHECK ck_member_dates: ((`project_member_left_at` is null) or (`project_member_left_at` >= `project_member_joined_at`))
- CHECK ck_member_source: (((`project_member_join_source` = _utf8mb4\'application\') and (`student_application_application_id` is not null) and (`teacher_invitation_invitation_id` is null)) or ((`project_member_join_source` = _utf8mb4\'invitation\') and (`teacher_invitation_invitation_id` is not null) and (`student_application_application_id` is null)) or ((`project_member_join_source` = _utf8mb4\'direct\') and (`student_application_application_id` is null) and (`teacher_invitation_invitation_id` is null)))
- 生成表达式 active_user_id: if((`project_member_left_at` is null),`user_account_user_id`,NULL)

## project_proposal
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| project_proposal_proposal_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| teacher_profile_teacher_id | int | NO | — |
| user_account_user_id | int | YES | — |
| project_proposal_version_no | int | NO | — |
| project_proposal_title_snapshot | varchar(200) | NO | — |
| project_proposal_objective_snapshot | text | NO | — |
| project_proposal_start_snapshot | date | NO | — |
| project_proposal_end_snapshot | date | NO | — |
| project_proposal_materials | text | NO | — |
| project_proposal_submitted_at | timestamp | NO | — |
| project_proposal_review_status | varchar(20) | NO | — |
| project_proposal_reviewed_at | timestamp | YES | — |
| project_proposal_review_comment | text | YES | — |

约束：
- UNIQUE AK_AK_proposal_version: (research_project_project_id, project_proposal_version_no)
- FOREIGN KEY FK_PROJECT__R04_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_PROJECT__R05_SUBMI_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- FOREIGN KEY FK_PROJECT__R06_REVIE_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- PRIMARY KEY PRIMARY: (project_proposal_proposal_id)

## project_review
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| project_review_review_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| teacher_profile_teacher_id | int | NO | — |
| user_account_user_id | int | YES | — |
| project_review_review_type | varchar(20) | NO | — |
| project_review_materials | text | NO | — |
| project_review_submitted_at | timestamp | NO | — |
| project_review_review_status | varchar(20) | NO | — |
| project_review_reviewed_at | timestamp | YES | — |
| project_review_review_comment | text | YES | — |

约束：
- FOREIGN KEY FK_PROJECT__R32_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_PROJECT__R33_SUBMI_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- FOREIGN KEY FK_PROJECT__R34_REVIE_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- PRIMARY KEY PRIMARY: (project_review_review_id)

## project_status_history
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| project_status_history_history_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| user_account_user_id | int | NO | — |
| project_status_history_old_status | varchar(30) | YES | — |
| project_status_history_new_status | varchar(30) | NO | — |
| project_status_history_changed_at | timestamp | NO | — |
| project_status_history_reason | text | YES | — |

约束：
- FOREIGN KEY FK_PROJECT__R47_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_PROJECT__R48_OPERA_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- PRIMARY KEY PRIMARY: (project_status_history_history_id)

## recruitment
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| recruitment_recruitment_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| recruitment_description | text | NO | — |
| recruitment_capacity | int | NO | — |
| recruitment_opens_at | timestamp | NO | — |
| recruitment_closes_at | timestamp | NO | — |
| recruitment_recruitment_status | varchar(20) | NO | — |

约束：
- FOREIGN KEY FK_RECRUITM_R07_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- PRIMARY KEY PRIMARY: (recruitment_recruitment_id)
- CHECK ck_recruit_capacity: (`recruitment_capacity` > 0)
- CHECK ck_recruit_dates: (`recruitment_opens_at` < `recruitment_closes_at`)

## reimbursement
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| reimbursement_reimbursement_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| project_member_member_id | int | NO | — |
| user_account_user_id | int | YES | — |
| reimbursement_purpose | text | NO | — |
| reimbursement_submitted_at | timestamp | YES | — |
| reimbursement_reimbursement_status | varchar(20) | NO | — |
| reimbursement_reviewed_at | timestamp | YES | — |
| reimbursement_review_comment | text | YES | — |
| reimbursement_paid_at | timestamp | YES | — |

约束：
- FOREIGN KEY FK_REIMBURS_R27_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_REIMBURS_R28_APPLI_PROJECT_: (project_member_member_id) → project_member (project_member_member_id)
- FOREIGN KEY FK_REIMBURS_R29_REVIE_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- PRIMARY KEY PRIMARY: (reimbursement_reimbursement_id)

## reimbursement_item
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| reimbursement_item_reimbursement_item_id | int | NO | auto_increment |
| reimbursement_reimbursement_id | int | NO | — |
| budget_item_budget_item_id | int | NO | — |
| reimbursement_item_amount | decimal(14,2) | NO | — |
| reimbursement_item_voucher_no | varchar(100) | NO | — |
| reimbursement_item_description | text | YES | — |

约束：
- FOREIGN KEY FK_REIMBURS_R30_REIMB_REIMBURS: (reimbursement_reimbursement_id) → reimbursement (reimbursement_reimbursement_id)
- FOREIGN KEY FK_REIMBURS_R31_BUDGE_BUDGET_I: (budget_item_budget_item_id) → budget_item (budget_item_budget_item_id)
- PRIMARY KEY PRIMARY: (reimbursement_item_reimbursement_item_id)
- UNIQUE ux_voucher: (reimbursement_item_voucher_no)
- CHECK ck_reimb_amount: (`reimbursement_item_amount` > 0)

## research_output
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| research_output_output_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| project_member_member_id | int | NO | — |
| research_output_output_type | varchar(30) | NO | — |
| research_output_title | varchar(255) | NO | — |
| research_output_external_identifier | varchar(255) | YES | — |
| research_output_resource_url | varchar(500) | YES | — |
| research_output_registered_at | timestamp | NO | — |

约束：
- FOREIGN KEY FK_RESEARCH_R35_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- FOREIGN KEY FK_RESEARCH_R36_REGIS_PROJECT_: (project_member_member_id) → project_member (project_member_member_id)
- PRIMARY KEY PRIMARY: (research_output_output_id)

## research_phase
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| research_phase_phase_id | int | NO | auto_increment |
| research_project_project_id | int | NO | — |
| research_phase_phase_name | varchar(120) | NO | — |
| research_phase_sequence_no | int | NO | — |
| research_phase_planned_start | date | NO | — |
| research_phase_planned_end | date | NO | — |
| research_phase_phase_status | varchar(20) | NO | — |

约束：
- UNIQUE AK_AK_phase_sequence: (research_project_project_id, research_phase_sequence_no)
- FOREIGN KEY FK_RESEARCH_R18_PROJE_RESEARCH: (research_project_project_id) → research_project (research_project_project_id)
- PRIMARY KEY PRIMARY: (research_phase_phase_id)
- CHECK ck_phase_dates: (`research_phase_planned_end` >= `research_phase_planned_start`)

## research_project
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| research_project_project_id | int | NO | auto_increment |
| teacher_profile_teacher_id | int | NO | — |
| research_project_project_no | varchar(30) | NO | — |
| research_project_project_name | varchar(200) | NO | — |
| research_project_objective | text | NO | — |
| research_project_start_date | date | NO | — |
| research_project_end_date | date | NO | — |
| research_project_project_status | varchar(30) | NO | — |
| research_project_created_at | timestamp | NO | — |

约束：
- UNIQUE AK_AK_research_project: (research_project_project_no)
- FOREIGN KEY FK_RESEARCH_R03_LEADE_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- PRIMARY KEY PRIMARY: (research_project_project_id)
- CHECK ck_project_dates: (`research_project_end_date` >= `research_project_start_date`)

## research_task
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| research_task_task_id | int | NO | auto_increment |
| milestone_milestone_id | int | NO | — |
| research_task_task_name | varchar(120) | NO | — |
| research_task_task_description | text | NO | — |
| research_task_due_date | date | NO | — |
| research_task_task_status | varchar(20) | NO | — |
| research_task_completed_at | timestamp | YES | — |

约束：
- FOREIGN KEY FK_RESEARCH_R20_MILES_MILESTON: (milestone_milestone_id) → milestone (milestone_milestone_id)
- PRIMARY KEY PRIMARY: (research_task_task_id)

## student_application
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| student_application_application_id | int | NO | auto_increment |
| recruitment_recruitment_id | int | NO | — |
| student_profile_student_id | int | NO | — |
| teacher_profile_teacher_id | int | YES | — |
| student_application_motivation | text | NO | — |
| student_application_submitted_at | timestamp | NO | — |
| student_application_application_status | varchar(20) | NO | — |
| student_application_decided_at | timestamp | YES | — |
| student_application_decision_comment | text | YES | — |

约束：
- FOREIGN KEY FK_STUDENT__R08_RECRU_RECRUITM: (recruitment_recruitment_id) → recruitment (recruitment_recruitment_id)
- FOREIGN KEY FK_STUDENT__R09_APPLI_STUDENT_: (student_profile_student_id) → student_profile (student_profile_student_id)
- FOREIGN KEY FK_STUDENT__R10_DECID_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- PRIMARY KEY PRIMARY: (student_application_application_id)

## student_profile
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| student_profile_student_id | int | NO | auto_increment |
| user_account_user_id | int | NO | — |
| student_profile_student_no | varchar(30) | NO | — |
| student_profile_class_name | varchar(80) | NO | — |
| student_profile_major | varchar(80) | NO | — |
| student_profile_research_interest | text | YES | — |

约束：
- UNIQUE AK_AK_student_account: (user_account_user_id)
- UNIQUE AK_AK_student_profile: (student_profile_student_no)
- FOREIGN KEY FK_STUDENT__R01_STUDE_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- PRIMARY KEY PRIMARY: (student_profile_student_id)

## task_assignment
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| task_assignment_assignment_id | int | NO | auto_increment |
| research_task_task_id | int | NO | — |
| project_member_member_id | int | NO | — |
| task_assignment_responsibility | text | NO | — |
| task_assignment_assigned_at | timestamp | NO | — |
| task_assignment_ended_at | timestamp | YES | — |

约束：
- FOREIGN KEY FK_TASK_ASS_R21_TASK_RESEARCH: (research_task_task_id) → research_task (research_task_task_id)
- FOREIGN KEY FK_TASK_ASS_R22_ASSIG_PROJECT_: (project_member_member_id) → project_member (project_member_member_id)
- PRIMARY KEY PRIMARY: (task_assignment_assignment_id)

## teacher_invitation
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| teacher_invitation_invitation_id | int | NO | auto_increment |
| recruitment_recruitment_id | int | NO | — |
| teacher_profile_teacher_id | int | NO | — |
| student_profile_student_id | int | NO | — |
| teacher_invitation_message | text | NO | — |
| teacher_invitation_invited_at | timestamp | NO | — |
| teacher_invitation_invitation_status | varchar(20) | NO | — |
| teacher_invitation_responded_at | timestamp | YES | — |

约束：
- FOREIGN KEY FK_TEACHER__R11_RECRU_RECRUITM: (recruitment_recruitment_id) → recruitment (recruitment_recruitment_id)
- FOREIGN KEY FK_TEACHER__R12_INVIT_TEACHER_: (teacher_profile_teacher_id) → teacher_profile (teacher_profile_teacher_id)
- FOREIGN KEY FK_TEACHER__R13_INVIT_STUDENT_: (student_profile_student_id) → student_profile (student_profile_student_id)
- PRIMARY KEY PRIMARY: (teacher_invitation_invitation_id)

## teacher_profile
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| teacher_profile_teacher_id | int | NO | auto_increment |
| user_account_user_id | int | NO | — |
| teacher_profile_employee_no | varchar(30) | NO | — |
| teacher_profile_academic_title | varchar(80) | YES | — |
| teacher_profile_department | varchar(100) | NO | — |
| teacher_profile_research_direction | text | YES | — |

约束：
- UNIQUE AK_AK_teacher_account: (user_account_user_id)
- UNIQUE AK_AK_teacher_profile: (teacher_profile_employee_no)
- FOREIGN KEY FK_TEACHER__R02_TEACH_USER_ACC: (user_account_user_id) → user_account (user_account_user_id)
- PRIMARY KEY PRIMARY: (teacher_profile_teacher_id)

## user_account
| 字段 | 类型 | 可空 | 扩展 |
|---|---|---|---|
| user_account_user_id | int | NO | auto_increment |
| user_account_login_name | varchar(80) | NO | — |
| user_account_password_hash | varchar(255) | NO | — |
| user_account_display_name | varchar(80) | NO | — |
| user_account_system_role | varchar(20) | NO | — |
| user_account_account_status | varchar(20) | NO | — |
| user_account_email | varchar(160) | YES | — |
| user_account_created_at | timestamp | NO | — |

约束：
- UNIQUE AK_AK_user_account: (user_account_login_name)
- PRIMARY KEY PRIMARY: (user_account_user_id)
