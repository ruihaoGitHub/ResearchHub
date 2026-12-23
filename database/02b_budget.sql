-- All approvals must use this routine. Budget maintenance and reimbursement editing
-- must use the same project lock protocol in the application layer.
DELIMITER $$
CREATE PROCEDURE sp_approve_reimbursement(IN p_id INT, IN p_actor INT)
BEGIN
 DECLARE v_project,v_locked,v_member INT DEFAULT NULL;
 DECLARE v_status VARCHAR(20);
 DECLARE v_count,v_invalid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM user_account WHERE user_account_user_id=p_actor AND user_account_system_role='admin' AND user_account_account_status='active') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Only admin can approve reimbursement'; END IF;
 SELECT research_project_project_id INTO v_project FROM reimbursement WHERE reimbursement_reimbursement_id=p_id;
 SELECT research_project_project_id INTO v_locked FROM research_project WHERE research_project_project_id=v_project AND research_project_project_status IN ('recruiting','executing') FOR UPDATE;
 SELECT reimbursement_reimbursement_status,project_member_member_id INTO v_status,v_member FROM reimbursement WHERE reimbursement_reimbursement_id=p_id AND research_project_project_id=v_project FOR UPDATE;
 IF v_locked IS NULL OR v_status IS NULL OR v_status<>'pending' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reimbursement not pending or project not active'; END IF;
 IF NOT EXISTS(SELECT 1 FROM project_member WHERE project_member_member_id=v_member AND research_project_project_id=v_project) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Applicant belongs to another project'; END IF;
 SELECT COUNT(*) INTO v_count FROM reimbursement_item WHERE reimbursement_reimbursement_id=p_id FOR UPDATE;
 IF v_count=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Reimbursement has no items'; END IF;
 SELECT COUNT(*) INTO v_invalid FROM reimbursement_item i JOIN budget_item b USING(budget_item_budget_item_id) JOIN project_budget pb USING(project_budget_budget_id) WHERE i.reimbursement_reimbursement_id=p_id AND (pb.research_project_project_id<>v_project OR pb.project_budget_budget_status<>'approved') FOR UPDATE;
 IF v_invalid>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Wrong project or unapproved budget'; END IF;
 -- Current locking reads, not a stale repeatable-read snapshot. Project lock serializes approval for all categories.
 SELECT COUNT(*) INTO v_invalid FROM budget_item b JOIN project_budget pb USING(project_budget_budget_id)
 WHERE pb.research_project_project_id=v_project AND EXISTS(SELECT 1 FROM reimbursement_item ri WHERE ri.reimbursement_reimbursement_id=p_id AND ri.budget_item_budget_item_id=b.budget_item_budget_item_id)
 AND b.budget_item_approved_amount < (
 SELECT COALESCE(SUM(i.reimbursement_item_amount),0) FROM reimbursement_item i JOIN reimbursement r USING(reimbursement_reimbursement_id)
 WHERE i.budget_item_budget_item_id=b.budget_item_budget_item_id AND (r.reimbursement_reimbursement_status IN ('approved','paid') OR r.reimbursement_reimbursement_id=p_id) FOR UPDATE
 ) FOR UPDATE;
 IF v_invalid>0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Budget exceeded'; END IF;
 UPDATE reimbursement SET reimbursement_reimbursement_status='approved',user_account_user_id=p_actor,reimbursement_reviewed_at=CURRENT_TIMESTAMP WHERE reimbursement_reimbursement_id=p_id;
 COMMIT;
END$$
DELIMITER ;
