SET NAMES utf8mb4;
SET time_zone = "+00:00";
/*==============================================================*/
/* Table: academic_activity                                     */
/*==============================================================*/
create table academic_activity
(
   academic_activity_activity_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   project_member_member_id int not null  comment '',
   academic_activity_activity_type varchar(30) not null  comment '',
   academic_activity_topic varchar(200) not null  comment '',
   academic_activity_starts_at timestamp not null  comment '',
   academic_activity_ends_at timestamp not null  comment '',
   academic_activity_location varchar(200)  comment '',
   academic_activity_minutes text  comment '',
   primary key (academic_activity_activity_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: activity_attendance                                   */
/*==============================================================*/
create table activity_attendance
(
   activity_attendance_attendance_id int not null auto_increment  comment '',
   academic_activity_activity_id int not null  comment '',
   project_member_member_id int not null  comment '',
   activity_attendance_attendance_status varchar(20) not null  comment '',
   activity_attendance_confirmed_at timestamp NULL DEFAULT NULL comment '',
   primary key (activity_attendance_attendance_id),
   unique key AK_AK_activity_member (academic_activity_activity_id, project_member_member_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: budget_item                                           */
/*==============================================================*/
create table budget_item
(
   budget_item_budget_item_id int not null auto_increment  comment '',
   project_budget_budget_id int not null  comment '',
   budget_item_category_name varchar(80) not null  comment '',
   budget_item_approved_amount decimal(14,2) not null  comment '',
   primary key (budget_item_budget_item_id),
   unique key AK_AK_budget_category (project_budget_budget_id, budget_item_category_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: change_request                                        */
/*==============================================================*/
create table change_request
(
   change_request_change_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   teacher_profile_teacher_id int not null  comment '',
   user_account_user_id int  comment '',
   change_request_change_type varchar(30) not null  comment '',
   change_request_old_value text not null  comment '',
   change_request_proposed_value text not null  comment '',
   change_request_reason text not null  comment '',
   change_request_submitted_at timestamp not null  comment '',
   change_request_change_status varchar(20) not null  comment '',
   change_request_reviewed_at timestamp NULL DEFAULT NULL comment '',
   change_request_review_comment text  comment '',
   primary key (change_request_change_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: milestone                                             */
/*==============================================================*/
create table milestone
(
   milestone_milestone_id int not null auto_increment  comment '',
   research_phase_phase_id int not null  comment '',
   milestone_milestone_name varchar(120) not null  comment '',
   milestone_due_date   date not null  comment '',
   milestone_acceptance_criteria text not null  comment '',
   milestone_milestone_status varchar(20) not null  comment '',
   milestone_completed_at timestamp NULL DEFAULT NULL comment '',
   primary key (milestone_milestone_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: output_claim                                          */
/*==============================================================*/
create table output_claim
(
   output_claim_claim_id int not null auto_increment  comment '',
   research_output_output_id int not null  comment '',
   project_member_member_id int not null  comment '',
   teacher_profile_teacher_id int  comment '',
   output_claim_contribution_type varchar(80) not null  comment '',
   output_claim_author_order int  comment '',
   output_claim_claim_status varchar(20) not null  comment '',
   output_claim_claimed_at timestamp not null  comment '',
   output_claim_reviewed_at timestamp NULL DEFAULT NULL comment '',
   output_claim_review_comment text  comment '',
   primary key (output_claim_claim_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: progress_log                                          */
/*==============================================================*/
create table progress_log
(
   progress_log_progress_id int not null auto_increment  comment '',
   task_assignment_assignment_id int not null  comment '',
   progress_log_progress_percent int not null  comment '',
   progress_log_progress_note text not null  comment '',
   progress_log_logged_at timestamp not null  comment '',
   primary key (progress_log_progress_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: project_budget                                        */
/*==============================================================*/
create table project_budget
(
   project_budget_budget_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   teacher_profile_teacher_id int not null  comment '',
   project_budget_budget_description text not null  comment '',
   project_budget_budget_status varchar(20) not null  comment '',
   project_budget_created_at timestamp not null  comment '',
   primary key (project_budget_budget_id),
   unique key AK_AK_budget_project (research_project_project_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: project_member                                        */
/*==============================================================*/
create table project_member
(
   project_member_member_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   user_account_user_id int not null  comment '',
   student_application_application_id int  comment '',
   teacher_invitation_invitation_id int  comment '',
   project_member_member_role varchar(20) not null  comment '',
   project_member_joined_at timestamp not null  comment '',
   project_member_left_at timestamp NULL DEFAULT NULL comment '',
   project_member_join_source varchar(20) not null  comment '',
   primary key (project_member_member_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Index: UX_member_application_source                          */
/*==============================================================*/
create unique index UX_member_application_source on project_member
(
   student_application_application_id
);

/*==============================================================*/
/* Index: UX_member_invitation_source                           */
/*==============================================================*/
create unique index UX_member_invitation_source on project_member
(
   teacher_invitation_invitation_id
);

/*==============================================================*/
/* Table: project_proposal                                      */
/*==============================================================*/
create table project_proposal
(
   project_proposal_proposal_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   teacher_profile_teacher_id int not null  comment '',
   user_account_user_id int  comment '',
   project_proposal_version_no int not null  comment '',
   project_proposal_title_snapshot varchar(200) not null  comment '',
   project_proposal_objective_snapshot text not null  comment '',
   project_proposal_start_snapshot date not null  comment '',
   project_proposal_end_snapshot date not null  comment '',
   project_proposal_materials text not null  comment '',
   project_proposal_submitted_at timestamp not null  comment '',
   project_proposal_review_status varchar(20) not null  comment '',
   project_proposal_reviewed_at timestamp NULL DEFAULT NULL comment '',
   project_proposal_review_comment text  comment '',
   primary key (project_proposal_proposal_id),
   unique key AK_AK_proposal_version (research_project_project_id, project_proposal_version_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: project_review                                        */
/*==============================================================*/
create table project_review
(
   project_review_review_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   teacher_profile_teacher_id int not null  comment '',
   user_account_user_id int  comment '',
   project_review_review_type varchar(20) not null  comment '',
   project_review_materials text not null  comment '',
   project_review_submitted_at timestamp not null  comment '',
   project_review_review_status varchar(20) not null  comment '',
   project_review_reviewed_at timestamp NULL DEFAULT NULL comment '',
   project_review_review_comment text  comment '',
   primary key (project_review_review_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: project_status_history                                */
/*==============================================================*/
create table project_status_history
(
   project_status_history_history_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   user_account_user_id int not null  comment '',
   project_status_history_old_status varchar(30)  comment '',
   project_status_history_new_status varchar(30) not null  comment '',
   project_status_history_changed_at timestamp not null  comment '',
   project_status_history_reason text  comment '',
   primary key (project_status_history_history_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: recruitment                                           */
/*==============================================================*/
create table recruitment
(
   recruitment_recruitment_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   recruitment_description text not null  comment '',
   recruitment_capacity int not null  comment '',
   recruitment_opens_at timestamp not null  comment '',
   recruitment_closes_at timestamp not null  comment '',
   recruitment_recruitment_status varchar(20) not null  comment '',
   primary key (recruitment_recruitment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: reimbursement                                         */
/*==============================================================*/
create table reimbursement
(
   reimbursement_reimbursement_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   project_member_member_id int not null  comment '',
   user_account_user_id int  comment '',
   reimbursement_purpose text not null  comment '',
   reimbursement_submitted_at timestamp NULL DEFAULT NULL comment '',
   reimbursement_reimbursement_status varchar(20) not null  comment '',
   reimbursement_reviewed_at timestamp NULL DEFAULT NULL comment '',
   reimbursement_review_comment text  comment '',
   reimbursement_paid_at timestamp NULL DEFAULT NULL comment '',
   primary key (reimbursement_reimbursement_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: reimbursement_item                                    */
/*==============================================================*/
create table reimbursement_item
(
   reimbursement_item_reimbursement_item_id int not null auto_increment  comment '',
   reimbursement_reimbursement_id int not null  comment '',
   budget_item_budget_item_id int not null  comment '',
   reimbursement_item_amount decimal(14,2) not null  comment '',
   reimbursement_item_voucher_no varchar(100) not null  comment '',
   reimbursement_item_description text  comment '',
   primary key (reimbursement_item_reimbursement_item_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: research_output                                       */
/*==============================================================*/
create table research_output
(
   research_output_output_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   project_member_member_id int not null  comment '',
   research_output_output_type varchar(30) not null  comment '',
   research_output_title varchar(255) not null  comment '',
   research_output_external_identifier varchar(255)  comment '',
   research_output_resource_url varchar(500)  comment '',
   research_output_registered_at timestamp not null  comment '',
   primary key (research_output_output_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: research_phase                                        */
/*==============================================================*/
create table research_phase
(
   research_phase_phase_id int not null auto_increment  comment '',
   research_project_project_id int not null  comment '',
   research_phase_phase_name varchar(120) not null  comment '',
   research_phase_sequence_no int not null  comment '',
   research_phase_planned_start date not null  comment '',
   research_phase_planned_end date not null  comment '',
   research_phase_phase_status varchar(20) not null  comment '',
   primary key (research_phase_phase_id),
   unique key AK_AK_phase_sequence (research_project_project_id, research_phase_sequence_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: research_project                                      */
/*==============================================================*/
create table research_project
(
   research_project_project_id int not null auto_increment  comment '',
   teacher_profile_teacher_id int not null  comment '',
   research_project_project_no varchar(30) not null  comment '',
   research_project_project_name varchar(200) not null  comment '',
   research_project_objective text not null  comment '',
   research_project_start_date date not null  comment '',
   research_project_end_date date not null  comment '',
   research_project_project_status varchar(30) not null  comment '',
   research_project_created_at timestamp not null  comment '',
   primary key (research_project_project_id),
   unique key AK_AK_research_project (research_project_project_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: research_task                                         */
/*==============================================================*/
create table research_task
(
   research_task_task_id int not null auto_increment  comment '',
   milestone_milestone_id int not null  comment '',
   research_task_task_name varchar(120) not null  comment '',
   research_task_task_description text not null  comment '',
   research_task_due_date date not null  comment '',
   research_task_task_status varchar(20) not null  comment '',
   research_task_completed_at timestamp NULL DEFAULT NULL comment '',
   primary key (research_task_task_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Index: IX_task_status_due                                    */
/*==============================================================*/
create index IX_task_status_due on research_task
(
   research_task_task_status,
   research_task_due_date
);

/*==============================================================*/
/* Table: student_application                                   */
/*==============================================================*/
create table student_application
(
   student_application_application_id int not null auto_increment  comment '',
   recruitment_recruitment_id int not null  comment '',
   student_profile_student_id int not null  comment '',
   teacher_profile_teacher_id int  comment '',
   student_application_motivation text not null  comment '',
   student_application_submitted_at timestamp not null  comment '',
   student_application_application_status varchar(20) not null  comment '',
   student_application_decided_at timestamp NULL DEFAULT NULL comment '',
   student_application_decision_comment text  comment '',
   primary key (student_application_application_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: student_profile                                       */
/*==============================================================*/
create table student_profile
(
   student_profile_student_id int not null auto_increment  comment '',
   user_account_user_id int not null  comment '',
   student_profile_student_no varchar(30) not null  comment '',
   student_profile_class_name varchar(80) not null  comment '',
   student_profile_major varchar(80) not null  comment '',
   student_profile_research_interest text  comment '',
   primary key (student_profile_student_id),
   unique key AK_AK_student_profile (student_profile_student_no),
   unique key AK_AK_student_account (user_account_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: task_assignment                                       */
/*==============================================================*/
create table task_assignment
(
   task_assignment_assignment_id int not null auto_increment  comment '',
   research_task_task_id int not null  comment '',
   project_member_member_id int not null  comment '',
   task_assignment_responsibility text not null  comment '',
   task_assignment_assigned_at timestamp not null  comment '',
   task_assignment_ended_at timestamp NULL DEFAULT NULL comment '',
   primary key (task_assignment_assignment_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: teacher_invitation                                    */
/*==============================================================*/
create table teacher_invitation
(
   teacher_invitation_invitation_id int not null auto_increment  comment '',
   recruitment_recruitment_id int not null  comment '',
   teacher_profile_teacher_id int not null  comment '',
   student_profile_student_id int not null  comment '',
   teacher_invitation_message text not null  comment '',
   teacher_invitation_invited_at timestamp not null  comment '',
   teacher_invitation_invitation_status varchar(20) not null  comment '',
   teacher_invitation_responded_at timestamp NULL DEFAULT NULL comment '',
   primary key (teacher_invitation_invitation_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: teacher_profile                                       */
/*==============================================================*/
create table teacher_profile
(
   teacher_profile_teacher_id int not null auto_increment  comment '',
   user_account_user_id int not null  comment '',
   teacher_profile_employee_no varchar(30) not null  comment '',
   teacher_profile_academic_title varchar(80)  comment '',
   teacher_profile_department varchar(100) not null  comment '',
   teacher_profile_research_direction text  comment '',
   primary key (teacher_profile_teacher_id),
   unique key AK_AK_teacher_profile (teacher_profile_employee_no),
   unique key AK_AK_teacher_account (user_account_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

/*==============================================================*/
/* Table: user_account                                          */
/*==============================================================*/
create table user_account
(
   user_account_user_id int not null auto_increment  comment '',
   user_account_login_name varchar(80) not null  comment '',
   user_account_password_hash varchar(255) not null  comment '',
   user_account_display_name varchar(80) not null  comment '',
   user_account_system_role varchar(20) not null  comment '',
   user_account_account_status varchar(20) not null  comment '',
   user_account_email   varchar(160)  comment '',
   user_account_created_at timestamp not null  comment '',
   primary key (user_account_user_id),
   unique key AK_AK_user_account (user_account_login_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

alter table academic_activity add constraint FK_ACADEMIC_R40_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table academic_activity add constraint FK_ACADEMIC_R41_ORGAN_PROJECT_ foreign key (project_member_member_id)
      references project_member (project_member_member_id) on delete restrict on update restrict;

alter table activity_attendance add constraint FK_ACTIVITY_R42_ACTIV_ACADEMIC foreign key (academic_activity_activity_id)
      references academic_activity (academic_activity_activity_id) on delete restrict on update restrict;

alter table activity_attendance add constraint FK_ACTIVITY_R43_ATTEN_PROJECT_ foreign key (project_member_member_id)
      references project_member (project_member_member_id) on delete restrict on update restrict;

alter table budget_item add constraint FK_BUDGET_I_R26_BUDGE_PROJECT_ foreign key (project_budget_budget_id)
      references project_budget (project_budget_budget_id) on delete restrict on update restrict;

alter table change_request add constraint FK_CHANGE_R_R44_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table change_request add constraint FK_CHANGE_R_R45_SUBMI_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table change_request add constraint FK_CHANGE_R_R46_REVIE_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

alter table milestone add constraint FK_MILESTON_R19_PHASE_RESEARCH foreign key (research_phase_phase_id)
      references research_phase (research_phase_phase_id) on delete restrict on update restrict;

alter table output_claim add constraint FK_OUTPUT_C_R37_OUTPU_RESEARCH foreign key (research_output_output_id)
      references research_output (research_output_output_id) on delete restrict on update restrict;

alter table output_claim add constraint FK_OUTPUT_C_R38_CLAIM_PROJECT_ foreign key (project_member_member_id)
      references project_member (project_member_member_id) on delete restrict on update restrict;

alter table output_claim add constraint FK_OUTPUT_C_R39_REVIE_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table progress_log add constraint FK_PROGRESS_R23_ASSIG_TASK_ASS foreign key (task_assignment_assignment_id)
      references task_assignment (task_assignment_assignment_id) on delete restrict on update restrict;

alter table project_budget add constraint FK_PROJECT__R24_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table project_budget add constraint FK_PROJECT__R25_CREAT_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table project_member add constraint FK_PROJECT__R14_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table project_member add constraint FK_PROJECT__R15_MEMBE_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

alter table project_member add constraint FK_PROJECT__R16_APPLI_STUDENT_ foreign key (student_application_application_id)
      references student_application (student_application_application_id) on delete restrict on update restrict;

alter table project_member add constraint FK_PROJECT__R17_INVIT_TEACHER_ foreign key (teacher_invitation_invitation_id)
      references teacher_invitation (teacher_invitation_invitation_id) on delete restrict on update restrict;

alter table project_proposal add constraint FK_PROJECT__R04_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table project_proposal add constraint FK_PROJECT__R05_SUBMI_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table project_proposal add constraint FK_PROJECT__R06_REVIE_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

alter table project_review add constraint FK_PROJECT__R32_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table project_review add constraint FK_PROJECT__R33_SUBMI_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table project_review add constraint FK_PROJECT__R34_REVIE_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

alter table project_status_history add constraint FK_PROJECT__R47_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table project_status_history add constraint FK_PROJECT__R48_OPERA_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

alter table recruitment add constraint FK_RECRUITM_R07_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table reimbursement add constraint FK_REIMBURS_R27_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table reimbursement add constraint FK_REIMBURS_R28_APPLI_PROJECT_ foreign key (project_member_member_id)
      references project_member (project_member_member_id) on delete restrict on update restrict;

alter table reimbursement add constraint FK_REIMBURS_R29_REVIE_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

alter table reimbursement_item add constraint FK_REIMBURS_R30_REIMB_REIMBURS foreign key (reimbursement_reimbursement_id)
      references reimbursement (reimbursement_reimbursement_id) on delete restrict on update restrict;

alter table reimbursement_item add constraint FK_REIMBURS_R31_BUDGE_BUDGET_I foreign key (budget_item_budget_item_id)
      references budget_item (budget_item_budget_item_id) on delete restrict on update restrict;

alter table research_output add constraint FK_RESEARCH_R35_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table research_output add constraint FK_RESEARCH_R36_REGIS_PROJECT_ foreign key (project_member_member_id)
      references project_member (project_member_member_id) on delete restrict on update restrict;

alter table research_phase add constraint FK_RESEARCH_R18_PROJE_RESEARCH foreign key (research_project_project_id)
      references research_project (research_project_project_id) on delete restrict on update restrict;

alter table research_project add constraint FK_RESEARCH_R03_LEADE_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table research_task add constraint FK_RESEARCH_R20_MILES_MILESTON foreign key (milestone_milestone_id)
      references milestone (milestone_milestone_id) on delete restrict on update restrict;

alter table student_application add constraint FK_STUDENT__R08_RECRU_RECRUITM foreign key (recruitment_recruitment_id)
      references recruitment (recruitment_recruitment_id) on delete restrict on update restrict;

alter table student_application add constraint FK_STUDENT__R09_APPLI_STUDENT_ foreign key (student_profile_student_id)
      references student_profile (student_profile_student_id) on delete restrict on update restrict;

alter table student_application add constraint FK_STUDENT__R10_DECID_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table student_profile add constraint FK_STUDENT__R01_STUDE_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

alter table task_assignment add constraint FK_TASK_ASS_R21_TASK_RESEARCH foreign key (research_task_task_id)
      references research_task (research_task_task_id) on delete restrict on update restrict;

alter table task_assignment add constraint FK_TASK_ASS_R22_ASSIG_PROJECT_ foreign key (project_member_member_id)
      references project_member (project_member_member_id) on delete restrict on update restrict;

alter table teacher_invitation add constraint FK_TEACHER__R11_RECRU_RECRUITM foreign key (recruitment_recruitment_id)
      references recruitment (recruitment_recruitment_id) on delete restrict on update restrict;

alter table teacher_invitation add constraint FK_TEACHER__R12_INVIT_TEACHER_ foreign key (teacher_profile_teacher_id)
      references teacher_profile (teacher_profile_teacher_id) on delete restrict on update restrict;

alter table teacher_invitation add constraint FK_TEACHER__R13_INVIT_STUDENT_ foreign key (student_profile_student_id)
      references student_profile (student_profile_student_id) on delete restrict on update restrict;

alter table teacher_profile add constraint FK_TEACHER__R02_TEACH_USER_ACC foreign key (user_account_user_id)
      references user_account (user_account_user_id) on delete restrict on update restrict;

