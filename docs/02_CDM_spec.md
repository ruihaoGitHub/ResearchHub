# 第二阶段 CDM 概念数据模型 V1.0（待 PowerDesigner 验证）

依据：最新选题库第13、15页，Lab 04 英文指导书第3、6页及第4章，第一阶段需求规格 V0.1。目标 MySQL 8.0；CDM 不提前手工迁移外键。25 个实体、48 条联系。

## 实体与属性字典

PI=主标识符；AK=候选标识符。Vn=长度 n 的可变字符串，D(p,s)=精确十进制，Integer/Date/Timestamp/Text 为概念类型。可空属性以“否”标识必填；关系产生的属性留待 LDM。所有代码在脚本内使用实体前缀，避免全局 Data Item 重用。

### 01 用户账号（`user_account`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 用户编号 | `user_id` | Integer | 是 | PI |
| 登录名 | `login_name` | V80 | 是 | AK |
| 密码摘要 | `password_hash` | V255 | 是 | — |
| 姓名 | `display_name` | V80 | 是 | — |
| 系统角色 | `system_role` | V20 | 是 | — |
| 账号状态 | `account_status` | V20 | 是 | — |
| 电子邮箱 | `email` | V160 | 否 | — |
| 创建时间 | `created_at` | Timestamp | 是 | — |

### 02 学生档案（`student_profile`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 学生编号 | `student_id` | Integer | 是 | PI |
| 学号 | `student_no` | V30 | 是 | AK |
| 班级 | `class_name` | V80 | 是 | — |
| 专业 | `major` | V80 | 是 | — |
| 研究兴趣 | `research_interest` | Text | 否 | — |

### 03 教师档案（`teacher_profile`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 教师编号 | `teacher_id` | Integer | 是 | PI |
| 工号 | `employee_no` | V30 | 是 | AK |
| 职称 | `academic_title` | V80 | 否 | — |
| 所属单位 | `department` | V100 | 是 | — |
| 研究方向 | `research_direction` | Text | 否 | — |

### 04 科研课题（`research_project`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 课题内部编号 | `project_id` | Integer | 是 | PI |
| 课题业务编号 | `project_no` | V30 | 是 | AK |
| 课题名称 | `project_name` | V200 | 是 | — |
| 研究目标 | `objective` | Text | 是 | — |
| 开始日期 | `start_date` | Date | 是 | — |
| 结束日期 | `end_date` | Date | 是 | — |
| 课题状态 | `project_status` | V30 | 是 | — |
| 课题创建时间 | `created_at` | Timestamp | 是 | — |

### 05 立项申报（`project_proposal`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 申报编号 | `proposal_id` | Integer | 是 | PI |
| 申报版本 | `version_no` | Integer | 是 | — |
| 申报名称快照 | `title_snapshot` | V200 | 是 | — |
| 申报目标快照 | `objective_snapshot` | Text | 是 | — |
| 申报开始日期 | `start_snapshot` | Date | 是 | — |
| 申报结束日期 | `end_snapshot` | Date | 是 | — |
| 申报材料 | `materials` | Text | 是 | — |
| 提交时间 | `submitted_at` | Timestamp | 是 | — |
| 审核状态 | `review_status` | V20 | 是 | — |
| 审核时间 | `reviewed_at` | Timestamp | 否 | — |
| 审核意见 | `review_comment` | Text | 否 | — |

### 06 招募计划（`recruitment`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 招募编号 | `recruitment_id` | Integer | 是 | PI |
| 招募要求 | `description` | Text | 是 | — |
| 名额 | `capacity` | Integer | 是 | — |
| 开放时间 | `opens_at` | Timestamp | 是 | — |
| 截止时间 | `closes_at` | Timestamp | 是 | — |
| 招募状态 | `recruitment_status` | V20 | 是 | — |

### 07 学生申请（`student_application`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 申请编号 | `application_id` | Integer | 是 | PI |
| 申请理由 | `motivation` | Text | 是 | — |
| 申请时间 | `submitted_at` | Timestamp | 是 | — |
| 申请状态 | `application_status` | V20 | 是 | — |
| 处理时间 | `decided_at` | Timestamp | 否 | — |
| 处理意见 | `decision_comment` | Text | 否 | — |

### 08 教师邀请（`teacher_invitation`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 邀请编号 | `invitation_id` | Integer | 是 | PI |
| 邀请说明 | `message` | Text | 是 | — |
| 邀请时间 | `invited_at` | Timestamp | 是 | — |
| 邀请状态 | `invitation_status` | V20 | 是 | — |
| 回复时间 | `responded_at` | Timestamp | 否 | — |

### 09 课题成员（`project_member`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 成员编号 | `member_id` | Integer | 是 | PI |
| 课题角色 | `member_role` | V20 | 是 | — |
| 加入时间 | `joined_at` | Timestamp | 是 | — |
| 退出时间 | `left_at` | Timestamp | 否 | — |
| 加入来源 | `join_source` | V20 | 是 | — |

### 10 研究阶段（`research_phase`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 阶段编号 | `phase_id` | Integer | 是 | PI |
| 阶段名称 | `phase_name` | V120 | 是 | — |
| 阶段序号 | `sequence_no` | Integer | 是 | — |
| 计划开始日期 | `planned_start` | Date | 是 | — |
| 计划结束日期 | `planned_end` | Date | 是 | — |
| 阶段状态 | `phase_status` | V20 | 是 | — |

### 11 里程碑（`milestone`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 里程碑编号 | `milestone_id` | Integer | 是 | PI |
| 里程碑名称 | `milestone_name` | V120 | 是 | — |
| 里程碑截止日期 | `due_date` | Date | 是 | — |
| 验收标准 | `acceptance_criteria` | Text | 是 | — |
| 里程碑状态 | `milestone_status` | V20 | 是 | — |
| 里程碑完成时间 | `completed_at` | Timestamp | 否 | — |

### 12 科研任务（`research_task`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 任务编号 | `task_id` | Integer | 是 | PI |
| 任务名称 | `task_name` | V120 | 是 | — |
| 任务说明 | `task_description` | Text | 是 | — |
| 任务截止日期 | `due_date` | Date | 是 | — |
| 任务状态 | `task_status` | V20 | 是 | — |
| 任务完成时间 | `completed_at` | Timestamp | 否 | — |

### 13 任务分工（`task_assignment`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 分工编号 | `assignment_id` | Integer | 是 | PI |
| 具体职责 | `responsibility` | Text | 是 | — |
| 分配时间 | `assigned_at` | Timestamp | 是 | — |
| 分工结束时间 | `ended_at` | Timestamp | 否 | — |

### 14 进度记录（`progress_log`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 进度编号 | `progress_id` | Integer | 是 | PI |
| 完成百分比 | `progress_percent` | Integer | 是 | — |
| 进展说明 | `progress_note` | Text | 是 | — |
| 记录时间 | `logged_at` | Timestamp | 是 | — |

### 15 经费预算（`project_budget`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 预算编号 | `budget_id` | Integer | 是 | PI |
| 预算说明 | `budget_description` | Text | 是 | — |
| 预算状态 | `budget_status` | V20 | 是 | — |
| 预算创建时间 | `created_at` | Timestamp | 是 | — |

### 16 预算科目（`budget_item`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 科目编号 | `budget_item_id` | Integer | 是 | PI |
| 科目名称 | `category_name` | V80 | 是 | — |
| 核定额度 | `approved_amount` | D14,2 | 是 | — |

### 17 报销申请（`reimbursement`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 报销编号 | `reimbursement_id` | Integer | 是 | PI |
| 报销用途 | `purpose` | Text | 是 | — |
| 报销提交时间 | `submitted_at` | Timestamp | 否 | — |
| 报销状态 | `reimbursement_status` | V20 | 是 | — |
| 报销审核时间 | `reviewed_at` | Timestamp | 否 | — |
| 报销审核意见 | `review_comment` | Text | 否 | — |
| 报销确认时间 | `paid_at` | Timestamp | 否 | — |

### 18 报销明细（`reimbursement_item`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 明细编号 | `reimbursement_item_id` | Integer | 是 | PI |
| 报销金额 | `amount` | D14,2 | 是 | — |
| 凭证编号 | `voucher_no` | V100 | 是 | — |
| 明细说明 | `description` | Text | 否 | — |

### 19 检查验收（`project_review`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 检查编号 | `review_id` | Integer | 是 | PI |
| 检查类型 | `review_type` | V20 | 是 | — |
| 检查材料 | `materials` | Text | 是 | — |
| 检查提交时间 | `submitted_at` | Timestamp | 是 | — |
| 检查状态 | `review_status` | V20 | 是 | — |
| 检查审核时间 | `reviewed_at` | Timestamp | 否 | — |
| 检查审核意见 | `review_comment` | Text | 否 | — |

### 20 科研成果（`research_output`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 成果编号 | `output_id` | Integer | 是 | PI |
| 成果类型 | `output_type` | V30 | 是 | — |
| 成果标题 | `title` | V255 | 是 | — |
| 成果外部标识 | `external_identifier` | V255 | 否 | — |
| 成果链接 | `resource_url` | V500 | 否 | — |
| 成果登记时间 | `registered_at` | Timestamp | 是 | — |

### 21 成果认领（`output_claim`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 认领编号 | `claim_id` | Integer | 是 | PI |
| 贡献类型 | `contribution_type` | V80 | 是 | — |
| 署名顺序 | `author_order` | Integer | 否 | — |
| 认领状态 | `claim_status` | V20 | 是 | — |
| 认领时间 | `claimed_at` | Timestamp | 是 | — |
| 认领审核时间 | `reviewed_at` | Timestamp | 否 | — |
| 认领审核意见 | `review_comment` | Text | 否 | — |

### 22 学术活动（`academic_activity`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 活动编号 | `activity_id` | Integer | 是 | PI |
| 活动类型 | `activity_type` | V30 | 是 | — |
| 活动主题 | `topic` | V200 | 是 | — |
| 活动开始时间 | `starts_at` | Timestamp | 是 | — |
| 活动结束时间 | `ends_at` | Timestamp | 是 | — |
| 活动地点 | `location` | V200 | 否 | — |
| 活动纪要 | `minutes` | Text | 否 | — |

### 23 活动出席（`activity_attendance`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 出席编号 | `attendance_id` | Integer | 是 | PI |
| 出席状态 | `attendance_status` | V20 | 是 | — |
| 出席确认时间 | `confirmed_at` | Timestamp | 否 | — |

### 24 课题变更（`change_request`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 变更编号 | `change_id` | Integer | 是 | PI |
| 变更类型 | `change_type` | V30 | 是 | — |
| 变更前值 | `old_value` | Text | 是 | — |
| 拟变更值 | `proposed_value` | Text | 是 | — |
| 变更原因 | `reason` | Text | 是 | — |
| 变更提交时间 | `submitted_at` | Timestamp | 是 | — |
| 变更状态 | `change_status` | V20 | 是 | — |
| 变更审核时间 | `reviewed_at` | Timestamp | 否 | — |
| 变更审核意见 | `review_comment` | Text | 否 | — |

### 25 课题状态历史（`project_status_history`）

| 属性 | 逻辑代码 | 概念类型 | 必填 | 标识符 |
|---|---|---|---|---|
| 历史编号 | `history_id` | Integer | 是 | PI |
| 原状态 | `old_status` | V30 | 否 | — |
| 新状态 | `new_status` | V30 | 是 | — |
| 状态变更时间 | `changed_at` | Timestamp | 是 | — |
| 状态变更原因 | `reason` | Text | 否 | — |

## 联系与基数

每行 A→B 表示每个 A 可有多少 B；B→A 表示每个 B 可有多少 A。0,n=零到多，1,1=恰好一。关联实体保留自己的标识符，不再创建同义 M:N 关系。

| 编号 | A | 联系 | B | A→B | B→A | B 端引用角色 |
|---|---|---|---|---|---|---|
| R01 | 用户账号 | 学生账号 | 学生档案 | 0,1 | 1,1 | `student_account` |
| R02 | 用户账号 | 教师账号 | 教师档案 | 0,1 | 1,1 | `teacher_account` |
| R03 | 教师档案 | 负责课题 | 科研课题 | 0,n | 1,1 | `leader` |
| R04 | 科研课题 | 历次申报 | 立项申报 | 0,n | 1,1 | `project` |
| R05 | 教师档案 | 提交申报 | 立项申报 | 0,n | 1,1 | `submitter` |
| R06 | 用户账号 | 审核立项 | 立项申报 | 0,n | 0,1 | `reviewer` |
| R07 | 科研课题 | 发布招募 | 招募计划 | 0,n | 1,1 | `project` |
| R08 | 招募计划 | 接收申请 | 学生申请 | 0,n | 1,1 | `recruitment` |
| R09 | 学生档案 | 申请课题 | 学生申请 | 0,n | 1,1 | `applicant` |
| R10 | 教师档案 | 审核申请 | 学生申请 | 0,n | 0,1 | `decider` |
| R11 | 招募计划 | 发出邀请 | 教师邀请 | 0,n | 1,1 | `recruitment` |
| R12 | 教师档案 | 邀请学生 | 教师邀请 | 0,n | 1,1 | `inviter` |
| R13 | 学生档案 | 收到邀请 | 教师邀请 | 0,n | 1,1 | `invitee` |
| R14 | 科研课题 | 组建团队 | 课题成员 | 0,n | 1,1 | `project` |
| R15 | 用户账号 | 参与课题 | 课题成员 | 0,n | 1,1 | `member_user` |
| R16 | 学生申请 | 申请入组来源 | 课题成员 | 0,1 | 0,1 | `application_source` |
| R17 | 教师邀请 | 邀请入组来源 | 课题成员 | 0,1 | 0,1 | `invitation_source` |
| R18 | 科研课题 | 划分阶段 | 研究阶段 | 0,n | 1,1 | `project` |
| R19 | 研究阶段 | 设置里程碑 | 里程碑 | 0,n | 1,1 | `phase` |
| R20 | 里程碑 | 分解任务 | 科研任务 | 0,n | 1,1 | `milestone` |
| R21 | 科研任务 | 分配任务 | 任务分工 | 0,n | 1,1 | `task` |
| R22 | 课题成员 | 承担任务 | 任务分工 | 0,n | 1,1 | `assignee` |
| R23 | 任务分工 | 提交进度 | 进度记录 | 0,n | 1,1 | `assignment` |
| R24 | 科研课题 | 设置预算 | 经费预算 | 0,1 | 1,1 | `project` |
| R25 | 教师档案 | 编制预算 | 经费预算 | 0,n | 1,1 | `creator` |
| R26 | 经费预算 | 划分科目 | 预算科目 | 0,n | 1,1 | `budget` |
| R27 | 科研课题 | 产生报销 | 报销申请 | 0,n | 1,1 | `project` |
| R28 | 课题成员 | 提交报销 | 报销申请 | 0,n | 1,1 | `applicant_member` |
| R29 | 用户账号 | 审核报销 | 报销申请 | 0,n | 0,1 | `reviewer` |
| R30 | 报销申请 | 包含明细 | 报销明细 | 0,n | 1,1 | `reimbursement` |
| R31 | 预算科目 | 归属科目 | 报销明细 | 0,n | 1,1 | `budget_item` |
| R32 | 科研课题 | 历次检查 | 检查验收 | 0,n | 1,1 | `project` |
| R33 | 教师档案 | 提交检查 | 检查验收 | 0,n | 1,1 | `submitter` |
| R34 | 用户账号 | 审核检查 | 检查验收 | 0,n | 0,1 | `reviewer` |
| R35 | 科研课题 | 产出成果 | 科研成果 | 0,n | 1,1 | `project` |
| R36 | 课题成员 | 登记成果 | 科研成果 | 0,n | 1,1 | `registrant_member` |
| R37 | 科研成果 | 成果贡献 | 成果认领 | 0,n | 1,1 | `output` |
| R38 | 课题成员 | 认领成果 | 成果认领 | 0,n | 1,1 | `claimant_member` |
| R39 | 教师档案 | 审核认领 | 成果认领 | 0,n | 0,1 | `reviewer` |
| R40 | 科研课题 | 开展活动 | 学术活动 | 0,n | 1,1 | `project` |
| R41 | 课题成员 | 组织活动 | 学术活动 | 0,n | 1,1 | `organizer_member` |
| R42 | 学术活动 | 活动出席 | 活动出席 | 0,n | 1,1 | `activity` |
| R43 | 课题成员 | 参与活动 | 活动出席 | 0,n | 1,1 | `attendee_member` |
| R44 | 科研课题 | 申请变更 | 课题变更 | 0,n | 1,1 | `project` |
| R45 | 教师档案 | 提交变更 | 课题变更 | 0,n | 1,1 | `submitter` |
| R46 | 用户账号 | 审核变更 | 课题变更 | 0,n | 0,1 | `reviewer` |
| R47 | 科研课题 | 状态变迁 | 课题状态历史 | 0,n | 1,1 | `project` |
| R48 | 用户账号 | 操作状态 | 课题状态历史 | 0,n | 1,1 | `operator` |

## 不能仅凭基数保证的规则（LDM/PDM/事务验收清单）

1. 账号角色互斥；学生/教师档案的账号唯一且必有对应账号；管理员不建档案。R01/R02 生成 LDM 时选账号为主导方，档案持有唯一非空外键。
2. 每个课题有唯一负责人，立项后负责人必须是有效成员；申报提交、立项/验收/变更审批及时间字段按状态要求必填。审核管理员角色；教师不得自行行政审批。
3. 立项申报版本号在课题内唯一，申报保留名称、目标、日期快照。批准后才能招募；招募名额正数，开放时间早于结束时间。
4. 双选：一个成员最多来自一个学生申请或教师邀请（R16/R17 互斥）；二者都空只允许负责人/经批准的教师成员。一个成功来源最多产生一条成员记录；同一课题、账号最多一条有效成员记录。申请/邀请所属招募课题、学生账号必须和成员匹配。初版招募成功占用配额，退出不释放；审批/接受以事务原子完成并锁定招募与课题。R16/R17 可选一对一，LDM 明确由成员持有来源外键。
5. 阶段顺序在课题内唯一；里程碑与任务日期不能超出相应上级计划。分工、成果认领、活动出席、报销人、登记人、组织者必须是同一课题成员；新增操作时必须有效在组。活动出席(活动,成员)唯一；认领同一成果和成员仅一个有效记录；署名顺序按成果类型限制。
6. 分工进度范围 0–100，任务进度由有效分工的最新记录计算（同时间以进度编号排序）；无有效分工为未分配。任务完成需要至少一项有效分工且均达100%；里程碑和阶段完成需至少一项下级且均已完成并确认验收。
7. 每课题至多一份预算；预算科目名在预算内唯一，核定额度非负。R24 由预算持有唯一非空课题外键。报销明细金额正数；与预算同课题；提交时至少一条明细；审批时锁定科目并核对已批准/已报销金额总计；禁止重复审批和超额支出。
8. 检查类型为中期/结题；结题前至少有一次通过的中期检查、阶段和里程碑已完成、至少一项获批准的成果认领、无待处理变更和待审批/待报销单。检查提交与审批都要验证，已结题禁止修改核心数据。
9. 课题变更支持名称、目标、结束日期；审批校验原值与当前值一致，日期不得早于开始日和现有阶段/里程碑/任务截止日期。批准时原子更新。课题状态历史记录每次状态变化，初始状态允许原状态为空；操作者为账号，应用必须传递真实业务用户。
10. 合作网络由成员关系推导；共同参与的不同课题计数，不重复存表；历史成员时间区间必须与对方及筛选窗口交叠。

## 主状态及独立状态约定

课题：draft → pending_approval → approved → recruiting → active → pending_close → closed；立项驳回回 draft，结题退回 active；管理员终止为 terminated。申报/检查/变更/认领：pending → approved/rejected；招募：draft/open/closed；申请：pending/accepted/rejected/withdrawn；邀请：pending/accepted/declined/cancelled；阶段/里程碑/任务：planned/in_progress/completed（任务可 blocked）；预算：draft/active/closed；报销：draft/pending/approved/rejected/paid；出席：pending/present/absent/excused。账号：active/disabled。具体状态迁移、审核人非空规则由 PDM 和服务实现。

## 十项功能覆盖

| 功能 | 主要实体 |
|---|---|
| 课题申报与立项 | 科研课题、立项申报、用户账号、教师档案 |
| 师生双选组队 | 招募计划、学生申请、教师邀请、课题成员 |
| 阶段与里程碑 | 研究阶段、里程碑 |
| 任务分工与进度 | 科研任务、任务分工、进度记录 |
| 经费预算与报销 | 经费预算、预算科目、报销申请、报销明细 |
| 中期检查与结题验收 | 检查验收、科研课题、状态历史 |
| 成果产出与认领 | 科研成果、成果认领 |
| 学术活动与组会记录 | 学术活动、活动出席 |
| 变更与延期申请 | 课题变更、状态历史 |
| 合作网络统计 | 课题成员、教师/学生档案、科研课题（查询/视图） |

## 检查记录与限制

通过生成器静态检查：25 个实体各有一个主标识符；48 条联系编码唯一、端点存在、引用角色在同一子实体内无冲突；图连通；SVG 已由 Graphviz 成功生成。PowerDesigner 脚本尚未在 Windows 实机运行，1:1 主导方向与实际模型检查需验证。尚未执行 LDM/PDM 转换、范式审查及项目 SQL 测试。此处具体业务规则属于自主设计，不是老师逐条规定。
