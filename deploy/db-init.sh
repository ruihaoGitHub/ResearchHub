#!/bin/sh
# Invoked only during initialization of a new MySQL data volume.
(
set -eu
case "${IEEE_APP_PASSWORD:-}" in
  ""|*[!0-9a-f]*) echo "Invalid application password configuration" >&2; exit 1;;
esac
[ "${#IEEE_APP_PASSWORD}" -ge 32 ] || exit 1
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"
admin() { mysql --protocol=socket -uroot --default-character-set=utf8mb4 "$@"; }
case "${IEEE_MODE:-production}" in production|demo) ;; *) exit 1;; esac
for sql in /course-sql/01_schema.sql /course-sql/02*.sql; do
  echo "Installing $(basename "$sql")"
  admin ieee_web_v08 < "$sql"
done
admin ieee_web_v08 -e "INSERT INTO deployment_state VALUES(1,'${IEEE_MODE:-production}')"
if [ "${IEEE_MODE:-production}" = demo ]; then
  for sql in /course-sql/03_demo.sql /course-sql/04_showcase.sql; do
    admin ieee_web_v08 < "$sql"
  done
fi
# The shared service credential gets read-only access and explicit EXECUTE only.
admin <<SQL
CREATE USER 'ieee_demo_app'@'%' IDENTIFIED BY '$IEEE_APP_PASSWORD';
GRANT SELECT ON ieee_web_v08.* TO 'ieee_demo_app'@'%';
SQL
for proc in sp_accept_member sp_approve_reimbursement sp_create_project sp_submit_proposal sp_decide_proposal sp_advance_project sp_submit_review sp_decide_review sp_submit_change sp_decide_change sp_log_progress sp_complete_work sp_register_output sp_claim_output sp_decide_claim sp_create_activity sp_confirm_attendance sp_portal_write sp_create_project_quick sp_publish_recruitment sp_register_and_claim sp_manage_account sp_change_account_password; do
  admin -e "GRANT EXECUTE ON PROCEDURE ieee_web_v08.\`$proc\` TO 'ieee_demo_app'@'%';"
done
unset MYSQL_PWD
echo "Database schema initialized."
)
