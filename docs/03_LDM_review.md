# LDM 审查记录 V1.1

输入：用户在 PowerDesigner 16.7.1 生成的原生 CDM 和 LDM；第二阶段 JSON 模型和设计说明。

## 实际解析与修订

- 原 LDM：25 实体、200 属性（147 原属性 + 53 迁移属性）、53 联系、25 主标识符、4 备用标识符。
- 五条一对一关系 R01/R02/R16/R17/R24 各自动生成了两个方向。按照实际 RelationshipJoin 的父子字段核对，保留 48 个正确的迁移关系，删除五个反向关系及其迁移属性和图形符号。
- 同步在 CDM 的五条关系中设置 DominantRole=A（依据原 LDM 中 A 方向的实际字段映射；原 CDM 的 Object1 为子方、Object2 为父方）。
- 新 LDM：25 实体、195 属性、48 联系、25 主标识符、11 备用标识符、73 图形符号。所有对象 ID 唯一、内部 Ref 存在、48 个迁移字段的必填性与原设计一致。

## 新增的七个非空备用标识符

| 实体 | 唯一字段（逻辑模型字段编码） |
|---|---|
| student_profile | user_account_user_id |
| teacher_profile | user_account_user_id |
| project_budget | research_project_project_id |
| project_proposal | research_project_project_id, project_proposal_version_no |
| research_phase | research_project_project_id, research_phase_sequence_no |
| budget_item | project_budget_budget_id, budget_item_category_name |
| activity_attendance | academic_activity_activity_id, project_member_member_id |

## 规范化与后续约束

初步函数依赖分析：各实体主标识符决定本实体非键属性；账号登录名、学号、工号、课题业务编号等非空候选键也决定所在实体的属性。上述复合候选键避免同一业务对象重复记录。此结论基于设计假设，不代表已证明全模型 BCNF。

明确的受控冗余：reimbursement、research_output、academic_activity 同时保存课题外键与成员外键，而成员决定其所属课题；在同一课题约束成立时存在非候选键决定课题编号的函数依赖，严格意义上不满足 BCNF，且相应非主属性传递依赖不满足 3NF。后续 PDM 需决定移除冗余课题字段并通过成员关联查询，或保留用于查询及复合外键完整性保护并明确记载该例外。不能宣称全模型已达 BCNF。

可空的申请和邀请来源外键需分别设置 UNIQUE，不能当作非空候选键；两来源互斥、身份和课题一致性、在组成员唯一性、预算额度及状态流转需在 PDM/SQL 中进一步约束并运行测试。成员可退出后重新加入，不能简单对课题+账号作永久唯一限制。

## 验证限制

本次修改的是原生 XML 文件的副本，并非在 PowerDesigner 软件内执行编辑。原文件未修改。静态结构检查通过，但 PowerDesigner 重新加载、Check Model 和 LDM→PDM 生成尚需在 Windows 中验证。新增 LDM 备用标识符属于逻辑层精化，不会自动同步回 CDM。若从修订 CDM 重新生成 LDM，需重新应用这些逻辑层约束。两份修订模型保留原始模型 ID 与历史关联，因此打开前关闭同 ID 旧模型。
