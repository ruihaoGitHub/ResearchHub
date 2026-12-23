-- MySQL 8.0.46 live metadata snapshot; reference only.
-- Do not use in place of ordered deployment scripts.

CREATE TABLE `academic_activity` (
  `academic_activity_activity_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `project_member_member_id` int NOT NULL,
  `academic_activity_activity_type` varchar(30) NOT NULL,
  `academic_activity_topic` varchar(200) NOT NULL,
  `academic_activity_starts_at` timestamp NOT NULL,
  `academic_activity_ends_at` timestamp NOT NULL,
  `academic_activity_location` varchar(200) DEFAULT NULL,
  `academic_activity_minutes` text,
  PRIMARY KEY (`academic_activity_activity_id`),
  KEY `FK_ACADEMIC_R40_PROJE_RESEARCH` (`research_project_project_id`),
  KEY `FK_ACADEMIC_R41_ORGAN_PROJECT_` (`project_member_member_id`),
  CONSTRAINT `FK_ACADEMIC_R40_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_ACADEMIC_R41_ORGAN_PROJECT_` FOREIGN KEY (`project_member_member_id`) REFERENCES `project_member` (`project_member_member_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_activity_dates` CHECK ((`academic_activity_ends_at` > `academic_activity_starts_at`))
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `activity_attendance` (
  `activity_attendance_attendance_id` int NOT NULL AUTO_INCREMENT,
  `academic_activity_activity_id` int NOT NULL,
  `project_member_member_id` int NOT NULL,
  `activity_attendance_attendance_status` varchar(20) NOT NULL,
  `activity_attendance_confirmed_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`activity_attendance_attendance_id`),
  UNIQUE KEY `AK_AK_activity_member` (`academic_activity_activity_id`,`project_member_member_id`),
  KEY `FK_ACTIVITY_R43_ATTEN_PROJECT_` (`project_member_member_id`),
  CONSTRAINT `FK_ACTIVITY_R42_ACTIV_ACADEMIC` FOREIGN KEY (`academic_activity_activity_id`) REFERENCES `academic_activity` (`academic_activity_activity_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_ACTIVITY_R43_ATTEN_PROJECT_` FOREIGN KEY (`project_member_member_id`) REFERENCES `project_member` (`project_member_member_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `budget_item` (
  `budget_item_budget_item_id` int NOT NULL AUTO_INCREMENT,
  `project_budget_budget_id` int NOT NULL,
  `budget_item_category_name` varchar(80) NOT NULL,
  `budget_item_approved_amount` decimal(14,2) NOT NULL,
  PRIMARY KEY (`budget_item_budget_item_id`),
  UNIQUE KEY `AK_AK_budget_category` (`project_budget_budget_id`,`budget_item_category_name`),
  CONSTRAINT `FK_BUDGET_I_R26_BUDGE_PROJECT_` FOREIGN KEY (`project_budget_budget_id`) REFERENCES `project_budget` (`project_budget_budget_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_budget_amount` CHECK ((`budget_item_approved_amount` >= 0))
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `change_request` (
  `change_request_change_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `teacher_profile_teacher_id` int NOT NULL,
  `user_account_user_id` int DEFAULT NULL,
  `change_request_change_type` varchar(30) NOT NULL,
  `change_request_old_value` text NOT NULL,
  `change_request_proposed_value` text NOT NULL,
  `change_request_reason` text NOT NULL,
  `change_request_submitted_at` timestamp NOT NULL,
  `change_request_change_status` varchar(20) NOT NULL,
  `change_request_reviewed_at` timestamp NULL DEFAULT NULL,
  `change_request_review_comment` text,
  PRIMARY KEY (`change_request_change_id`),
  KEY `FK_CHANGE_R_R44_PROJE_RESEARCH` (`research_project_project_id`),
  KEY `FK_CHANGE_R_R45_SUBMI_TEACHER_` (`teacher_profile_teacher_id`),
  KEY `FK_CHANGE_R_R46_REVIE_USER_ACC` (`user_account_user_id`),
  CONSTRAINT `FK_CHANGE_R_R44_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_CHANGE_R_R45_SUBMI_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_CHANGE_R_R46_REVIE_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `milestone` (
  `milestone_milestone_id` int NOT NULL AUTO_INCREMENT,
  `research_phase_phase_id` int NOT NULL,
  `milestone_milestone_name` varchar(120) NOT NULL,
  `milestone_due_date` date NOT NULL,
  `milestone_acceptance_criteria` text NOT NULL,
  `milestone_milestone_status` varchar(20) NOT NULL,
  `milestone_completed_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`milestone_milestone_id`),
  KEY `FK_MILESTON_R19_PHASE_RESEARCH` (`research_phase_phase_id`),
  CONSTRAINT `FK_MILESTON_R19_PHASE_RESEARCH` FOREIGN KEY (`research_phase_phase_id`) REFERENCES `research_phase` (`research_phase_phase_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `output_claim` (
  `output_claim_claim_id` int NOT NULL AUTO_INCREMENT,
  `research_output_output_id` int NOT NULL,
  `project_member_member_id` int NOT NULL,
  `teacher_profile_teacher_id` int DEFAULT NULL,
  `output_claim_contribution_type` varchar(80) NOT NULL,
  `output_claim_author_order` int DEFAULT NULL,
  `output_claim_claim_status` varchar(20) NOT NULL,
  `output_claim_claimed_at` timestamp NOT NULL,
  `output_claim_reviewed_at` timestamp NULL DEFAULT NULL,
  `output_claim_review_comment` text,
  PRIMARY KEY (`output_claim_claim_id`),
  KEY `FK_OUTPUT_C_R37_OUTPU_RESEARCH` (`research_output_output_id`),
  KEY `FK_OUTPUT_C_R38_CLAIM_PROJECT_` (`project_member_member_id`),
  KEY `FK_OUTPUT_C_R39_REVIE_TEACHER_` (`teacher_profile_teacher_id`),
  CONSTRAINT `FK_OUTPUT_C_R37_OUTPU_RESEARCH` FOREIGN KEY (`research_output_output_id`) REFERENCES `research_output` (`research_output_output_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_OUTPUT_C_R38_CLAIM_PROJECT_` FOREIGN KEY (`project_member_member_id`) REFERENCES `project_member` (`project_member_member_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_OUTPUT_C_R39_REVIE_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `progress_log` (
  `progress_log_progress_id` int NOT NULL AUTO_INCREMENT,
  `task_assignment_assignment_id` int NOT NULL,
  `progress_log_progress_percent` int NOT NULL,
  `progress_log_progress_note` text NOT NULL,
  `progress_log_logged_at` timestamp NOT NULL,
  PRIMARY KEY (`progress_log_progress_id`),
  KEY `FK_PROGRESS_R23_ASSIG_TASK_ASS` (`task_assignment_assignment_id`),
  CONSTRAINT `FK_PROGRESS_R23_ASSIG_TASK_ASS` FOREIGN KEY (`task_assignment_assignment_id`) REFERENCES `task_assignment` (`task_assignment_assignment_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_progress_range` CHECK ((`progress_log_progress_percent` between 0 and 100))
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `project_budget` (
  `project_budget_budget_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `teacher_profile_teacher_id` int NOT NULL,
  `project_budget_budget_description` text NOT NULL,
  `project_budget_budget_status` varchar(20) NOT NULL,
  `project_budget_created_at` timestamp NOT NULL,
  PRIMARY KEY (`project_budget_budget_id`),
  UNIQUE KEY `AK_AK_budget_project` (`research_project_project_id`),
  KEY `FK_PROJECT__R25_CREAT_TEACHER_` (`teacher_profile_teacher_id`),
  CONSTRAINT `FK_PROJECT__R24_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R25_CREAT_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `project_member` (
  `project_member_member_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `user_account_user_id` int NOT NULL,
  `student_application_application_id` int DEFAULT NULL,
  `teacher_invitation_invitation_id` int DEFAULT NULL,
  `project_member_member_role` varchar(20) NOT NULL,
  `project_member_joined_at` timestamp NOT NULL,
  `project_member_left_at` timestamp NULL DEFAULT NULL,
  `project_member_join_source` varchar(20) NOT NULL,
  `active_user_id` int GENERATED ALWAYS AS (if((`project_member_left_at` is null),`user_account_user_id`,NULL)) STORED,
  PRIMARY KEY (`project_member_member_id`),
  UNIQUE KEY `UX_member_application_source` (`student_application_application_id`),
  UNIQUE KEY `UX_member_invitation_source` (`teacher_invitation_invitation_id`),
  UNIQUE KEY `ux_active_project_member` (`research_project_project_id`,`active_user_id`),
  KEY `FK_PROJECT__R15_MEMBE_USER_ACC` (`user_account_user_id`),
  CONSTRAINT `FK_PROJECT__R14_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R15_MEMBE_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R16_APPLI_STUDENT_` FOREIGN KEY (`student_application_application_id`) REFERENCES `student_application` (`student_application_application_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R17_INVIT_TEACHER_` FOREIGN KEY (`teacher_invitation_invitation_id`) REFERENCES `teacher_invitation` (`teacher_invitation_invitation_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_member_dates` CHECK (((`project_member_left_at` is null) or (`project_member_left_at` >= `project_member_joined_at`))),
  CONSTRAINT `ck_member_source` CHECK ((((`project_member_join_source` = _utf8mb4'application') and (`student_application_application_id` is not null) and (`teacher_invitation_invitation_id` is null)) or ((`project_member_join_source` = _utf8mb4'invitation') and (`teacher_invitation_invitation_id` is not null) and (`student_application_application_id` is null)) or ((`project_member_join_source` = _utf8mb4'direct') and (`student_application_application_id` is null) and (`teacher_invitation_invitation_id` is null))))
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `project_proposal` (
  `project_proposal_proposal_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `teacher_profile_teacher_id` int NOT NULL,
  `user_account_user_id` int DEFAULT NULL,
  `project_proposal_version_no` int NOT NULL,
  `project_proposal_title_snapshot` varchar(200) NOT NULL,
  `project_proposal_objective_snapshot` text NOT NULL,
  `project_proposal_start_snapshot` date NOT NULL,
  `project_proposal_end_snapshot` date NOT NULL,
  `project_proposal_materials` text NOT NULL,
  `project_proposal_submitted_at` timestamp NOT NULL,
  `project_proposal_review_status` varchar(20) NOT NULL,
  `project_proposal_reviewed_at` timestamp NULL DEFAULT NULL,
  `project_proposal_review_comment` text,
  PRIMARY KEY (`project_proposal_proposal_id`),
  UNIQUE KEY `AK_AK_proposal_version` (`research_project_project_id`,`project_proposal_version_no`),
  KEY `FK_PROJECT__R05_SUBMI_TEACHER_` (`teacher_profile_teacher_id`),
  KEY `FK_PROJECT__R06_REVIE_USER_ACC` (`user_account_user_id`),
  CONSTRAINT `FK_PROJECT__R04_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R05_SUBMI_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R06_REVIE_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `project_review` (
  `project_review_review_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `teacher_profile_teacher_id` int NOT NULL,
  `user_account_user_id` int DEFAULT NULL,
  `project_review_review_type` varchar(20) NOT NULL,
  `project_review_materials` text NOT NULL,
  `project_review_submitted_at` timestamp NOT NULL,
  `project_review_review_status` varchar(20) NOT NULL,
  `project_review_reviewed_at` timestamp NULL DEFAULT NULL,
  `project_review_review_comment` text,
  PRIMARY KEY (`project_review_review_id`),
  KEY `FK_PROJECT__R32_PROJE_RESEARCH` (`research_project_project_id`),
  KEY `FK_PROJECT__R33_SUBMI_TEACHER_` (`teacher_profile_teacher_id`),
  KEY `FK_PROJECT__R34_REVIE_USER_ACC` (`user_account_user_id`),
  CONSTRAINT `FK_PROJECT__R32_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R33_SUBMI_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R34_REVIE_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `project_status_history` (
  `project_status_history_history_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `user_account_user_id` int NOT NULL,
  `project_status_history_old_status` varchar(30) DEFAULT NULL,
  `project_status_history_new_status` varchar(30) NOT NULL,
  `project_status_history_changed_at` timestamp NOT NULL,
  `project_status_history_reason` text,
  PRIMARY KEY (`project_status_history_history_id`),
  KEY `FK_PROJECT__R47_PROJE_RESEARCH` (`research_project_project_id`),
  KEY `FK_PROJECT__R48_OPERA_USER_ACC` (`user_account_user_id`),
  CONSTRAINT `FK_PROJECT__R47_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_PROJECT__R48_OPERA_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=17 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `recruitment` (
  `recruitment_recruitment_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `recruitment_description` text NOT NULL,
  `recruitment_capacity` int NOT NULL,
  `recruitment_opens_at` timestamp NOT NULL,
  `recruitment_closes_at` timestamp NOT NULL,
  `recruitment_recruitment_status` varchar(20) NOT NULL,
  PRIMARY KEY (`recruitment_recruitment_id`),
  KEY `FK_RECRUITM_R07_PROJE_RESEARCH` (`research_project_project_id`),
  CONSTRAINT `FK_RECRUITM_R07_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_recruit_capacity` CHECK ((`recruitment_capacity` > 0)),
  CONSTRAINT `ck_recruit_dates` CHECK ((`recruitment_opens_at` < `recruitment_closes_at`))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `reimbursement` (
  `reimbursement_reimbursement_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `project_member_member_id` int NOT NULL,
  `user_account_user_id` int DEFAULT NULL,
  `reimbursement_purpose` text NOT NULL,
  `reimbursement_submitted_at` timestamp NULL DEFAULT NULL,
  `reimbursement_reimbursement_status` varchar(20) NOT NULL,
  `reimbursement_reviewed_at` timestamp NULL DEFAULT NULL,
  `reimbursement_review_comment` text,
  `reimbursement_paid_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`reimbursement_reimbursement_id`),
  KEY `FK_REIMBURS_R27_PROJE_RESEARCH` (`research_project_project_id`),
  KEY `FK_REIMBURS_R28_APPLI_PROJECT_` (`project_member_member_id`),
  KEY `FK_REIMBURS_R29_REVIE_USER_ACC` (`user_account_user_id`),
  CONSTRAINT `FK_REIMBURS_R27_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_REIMBURS_R28_APPLI_PROJECT_` FOREIGN KEY (`project_member_member_id`) REFERENCES `project_member` (`project_member_member_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_REIMBURS_R29_REVIE_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `reimbursement_item` (
  `reimbursement_item_reimbursement_item_id` int NOT NULL AUTO_INCREMENT,
  `reimbursement_reimbursement_id` int NOT NULL,
  `budget_item_budget_item_id` int NOT NULL,
  `reimbursement_item_amount` decimal(14,2) NOT NULL,
  `reimbursement_item_voucher_no` varchar(100) NOT NULL,
  `reimbursement_item_description` text,
  PRIMARY KEY (`reimbursement_item_reimbursement_item_id`),
  UNIQUE KEY `ux_voucher` (`reimbursement_item_voucher_no`),
  KEY `FK_REIMBURS_R30_REIMB_REIMBURS` (`reimbursement_reimbursement_id`),
  KEY `FK_REIMBURS_R31_BUDGE_BUDGET_I` (`budget_item_budget_item_id`),
  CONSTRAINT `FK_REIMBURS_R30_REIMB_REIMBURS` FOREIGN KEY (`reimbursement_reimbursement_id`) REFERENCES `reimbursement` (`reimbursement_reimbursement_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_REIMBURS_R31_BUDGE_BUDGET_I` FOREIGN KEY (`budget_item_budget_item_id`) REFERENCES `budget_item` (`budget_item_budget_item_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_reimb_amount` CHECK ((`reimbursement_item_amount` > 0))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `research_output` (
  `research_output_output_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `project_member_member_id` int NOT NULL,
  `research_output_output_type` varchar(30) NOT NULL,
  `research_output_title` varchar(255) NOT NULL,
  `research_output_external_identifier` varchar(255) DEFAULT NULL,
  `research_output_resource_url` varchar(500) DEFAULT NULL,
  `research_output_registered_at` timestamp NOT NULL,
  PRIMARY KEY (`research_output_output_id`),
  KEY `FK_RESEARCH_R35_PROJE_RESEARCH` (`research_project_project_id`),
  KEY `FK_RESEARCH_R36_REGIS_PROJECT_` (`project_member_member_id`),
  CONSTRAINT `FK_RESEARCH_R35_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_RESEARCH_R36_REGIS_PROJECT_` FOREIGN KEY (`project_member_member_id`) REFERENCES `project_member` (`project_member_member_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `research_phase` (
  `research_phase_phase_id` int NOT NULL AUTO_INCREMENT,
  `research_project_project_id` int NOT NULL,
  `research_phase_phase_name` varchar(120) NOT NULL,
  `research_phase_sequence_no` int NOT NULL,
  `research_phase_planned_start` date NOT NULL,
  `research_phase_planned_end` date NOT NULL,
  `research_phase_phase_status` varchar(20) NOT NULL,
  PRIMARY KEY (`research_phase_phase_id`),
  UNIQUE KEY `AK_AK_phase_sequence` (`research_project_project_id`,`research_phase_sequence_no`),
  CONSTRAINT `FK_RESEARCH_R18_PROJE_RESEARCH` FOREIGN KEY (`research_project_project_id`) REFERENCES `research_project` (`research_project_project_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_phase_dates` CHECK ((`research_phase_planned_end` >= `research_phase_planned_start`))
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `research_project` (
  `research_project_project_id` int NOT NULL AUTO_INCREMENT,
  `teacher_profile_teacher_id` int NOT NULL,
  `research_project_project_no` varchar(30) NOT NULL,
  `research_project_project_name` varchar(200) NOT NULL,
  `research_project_objective` text NOT NULL,
  `research_project_start_date` date NOT NULL,
  `research_project_end_date` date NOT NULL,
  `research_project_project_status` varchar(30) NOT NULL,
  `research_project_created_at` timestamp NOT NULL,
  PRIMARY KEY (`research_project_project_id`),
  UNIQUE KEY `AK_AK_research_project` (`research_project_project_no`),
  KEY `FK_RESEARCH_R03_LEADE_TEACHER_` (`teacher_profile_teacher_id`),
  CONSTRAINT `FK_RESEARCH_R03_LEADE_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `ck_project_dates` CHECK ((`research_project_end_date` >= `research_project_start_date`))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `research_task` (
  `research_task_task_id` int NOT NULL AUTO_INCREMENT,
  `milestone_milestone_id` int NOT NULL,
  `research_task_task_name` varchar(120) NOT NULL,
  `research_task_task_description` text NOT NULL,
  `research_task_due_date` date NOT NULL,
  `research_task_task_status` varchar(20) NOT NULL,
  `research_task_completed_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`research_task_task_id`),
  KEY `IX_task_status_due` (`research_task_task_status`,`research_task_due_date`),
  KEY `FK_RESEARCH_R20_MILES_MILESTON` (`milestone_milestone_id`),
  CONSTRAINT `FK_RESEARCH_R20_MILES_MILESTON` FOREIGN KEY (`milestone_milestone_id`) REFERENCES `milestone` (`milestone_milestone_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `student_application` (
  `student_application_application_id` int NOT NULL AUTO_INCREMENT,
  `recruitment_recruitment_id` int NOT NULL,
  `student_profile_student_id` int NOT NULL,
  `teacher_profile_teacher_id` int DEFAULT NULL,
  `student_application_motivation` text NOT NULL,
  `student_application_submitted_at` timestamp NOT NULL,
  `student_application_application_status` varchar(20) NOT NULL,
  `student_application_decided_at` timestamp NULL DEFAULT NULL,
  `student_application_decision_comment` text,
  PRIMARY KEY (`student_application_application_id`),
  KEY `FK_STUDENT__R08_RECRU_RECRUITM` (`recruitment_recruitment_id`),
  KEY `FK_STUDENT__R09_APPLI_STUDENT_` (`student_profile_student_id`),
  KEY `FK_STUDENT__R10_DECID_TEACHER_` (`teacher_profile_teacher_id`),
  CONSTRAINT `FK_STUDENT__R08_RECRU_RECRUITM` FOREIGN KEY (`recruitment_recruitment_id`) REFERENCES `recruitment` (`recruitment_recruitment_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_STUDENT__R09_APPLI_STUDENT_` FOREIGN KEY (`student_profile_student_id`) REFERENCES `student_profile` (`student_profile_student_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_STUDENT__R10_DECID_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `student_profile` (
  `student_profile_student_id` int NOT NULL AUTO_INCREMENT,
  `user_account_user_id` int NOT NULL,
  `student_profile_student_no` varchar(30) NOT NULL,
  `student_profile_class_name` varchar(80) NOT NULL,
  `student_profile_major` varchar(80) NOT NULL,
  `student_profile_research_interest` text,
  PRIMARY KEY (`student_profile_student_id`),
  UNIQUE KEY `AK_AK_student_profile` (`student_profile_student_no`),
  UNIQUE KEY `AK_AK_student_account` (`user_account_user_id`),
  CONSTRAINT `FK_STUDENT__R01_STUDE_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `task_assignment` (
  `task_assignment_assignment_id` int NOT NULL AUTO_INCREMENT,
  `research_task_task_id` int NOT NULL,
  `project_member_member_id` int NOT NULL,
  `task_assignment_responsibility` text NOT NULL,
  `task_assignment_assigned_at` timestamp NOT NULL,
  `task_assignment_ended_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`task_assignment_assignment_id`),
  KEY `FK_TASK_ASS_R21_TASK_RESEARCH` (`research_task_task_id`),
  KEY `FK_TASK_ASS_R22_ASSIG_PROJECT_` (`project_member_member_id`),
  CONSTRAINT `FK_TASK_ASS_R21_TASK_RESEARCH` FOREIGN KEY (`research_task_task_id`) REFERENCES `research_task` (`research_task_task_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_TASK_ASS_R22_ASSIG_PROJECT_` FOREIGN KEY (`project_member_member_id`) REFERENCES `project_member` (`project_member_member_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `teacher_invitation` (
  `teacher_invitation_invitation_id` int NOT NULL AUTO_INCREMENT,
  `recruitment_recruitment_id` int NOT NULL,
  `teacher_profile_teacher_id` int NOT NULL,
  `student_profile_student_id` int NOT NULL,
  `teacher_invitation_message` text NOT NULL,
  `teacher_invitation_invited_at` timestamp NOT NULL,
  `teacher_invitation_invitation_status` varchar(20) NOT NULL,
  `teacher_invitation_responded_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`teacher_invitation_invitation_id`),
  KEY `FK_TEACHER__R11_RECRU_RECRUITM` (`recruitment_recruitment_id`),
  KEY `FK_TEACHER__R12_INVIT_TEACHER_` (`teacher_profile_teacher_id`),
  KEY `FK_TEACHER__R13_INVIT_STUDENT_` (`student_profile_student_id`),
  CONSTRAINT `FK_TEACHER__R11_RECRU_RECRUITM` FOREIGN KEY (`recruitment_recruitment_id`) REFERENCES `recruitment` (`recruitment_recruitment_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_TEACHER__R12_INVIT_TEACHER_` FOREIGN KEY (`teacher_profile_teacher_id`) REFERENCES `teacher_profile` (`teacher_profile_teacher_id`) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT `FK_TEACHER__R13_INVIT_STUDENT_` FOREIGN KEY (`student_profile_student_id`) REFERENCES `student_profile` (`student_profile_student_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=3 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `teacher_profile` (
  `teacher_profile_teacher_id` int NOT NULL AUTO_INCREMENT,
  `user_account_user_id` int NOT NULL,
  `teacher_profile_employee_no` varchar(30) NOT NULL,
  `teacher_profile_academic_title` varchar(80) DEFAULT NULL,
  `teacher_profile_department` varchar(100) NOT NULL,
  `teacher_profile_research_direction` text,
  PRIMARY KEY (`teacher_profile_teacher_id`),
  UNIQUE KEY `AK_AK_teacher_profile` (`teacher_profile_employee_no`),
  UNIQUE KEY `AK_AK_teacher_account` (`user_account_user_id`),
  CONSTRAINT `FK_TEACHER__R02_TEACH_USER_ACC` FOREIGN KEY (`user_account_user_id`) REFERENCES `user_account` (`user_account_user_id`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `user_account` (
  `user_account_user_id` int NOT NULL AUTO_INCREMENT,
  `user_account_login_name` varchar(80) NOT NULL,
  `user_account_password_hash` varchar(255) NOT NULL,
  `user_account_display_name` varchar(80) NOT NULL,
  `user_account_system_role` varchar(20) NOT NULL,
  `user_account_account_status` varchar(20) NOT NULL,
  `user_account_email` varchar(160) DEFAULT NULL,
  `user_account_created_at` timestamp NOT NULL,
  PRIMARY KEY (`user_account_user_id`),
  UNIQUE KEY `AK_AK_user_account` (`user_account_login_name`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
