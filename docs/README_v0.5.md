# IEEE 科研课题管理系统 — Web V0.5

面向数据库课程设计的可运行原型。真实 MySQL 8.0.46 + FastAPI + Jinja2 + HTML/CSS。25 张业务表、23 个存储过程（含辅助过程）、3 个视图、4 个触发器。三类角色、十项基本功能均有主要交互路径。此版为候选交付版本，尚未完成最终实机验收，不适用于生产或真实个人数据。

## 快速部署（Windows / Linux）

1. 安装并启动 MySQL Community Server 8.0（8.0.21+，本版在 8.0.46 测试）。确保 `mysql` 和 `mysql_config_editor` 命令可在终端使用，Python 3.10+ 已安装。进入本工程目录。
2. `python -m venv .venv`，Windows 执行 `.venv\Scripts\activate`（PowerShell 可使用 `.venv\Scripts\Activate.ps1`），Linux 执行 `source .venv/bin/activate`。执行 `pip install -r requirements.txt`。
3. `mysql_config_editor set --login-path=lab_admin --host=localhost --user=root --password`，输入本地 MySQL 管理员密码。此凭据仅用于初始化；也可由管理员设置 `IEEE_ADMIN_COMMAND` 指定其他经过认证的 MySQL CLI 命令。
4. `python setup_demo.py`。仅创建全新专用数据库 `ieee_web_v05`，如果已存在会拒绝。安装基础 schema、六个业务脚本及演示数据；建立仅 SELECT + 指定过程 EXECUTE 的应用账号，生成本地 `app-db.cnf`（不得提交 Git）。安装失败时不会自动删除数据库。默认假定 MySQL 在本地，使用非默认端口需配置管理员连接及 `--port`。
5. `python run_demo.py`，访问 `http://127.0.0.1:8765/`。不要使用 root 账号运行应用。默认仅本地演示。

演示用户名：`admin`（科研管理办公室）、`teacher`（教师）、`student_a` / `student_b` / `student_c`（学生）。演示密码均为 `Demo2026!`，这些是公开的虚构账户，不可用于生产。种子中的项目日期和招募期限相对于初始化当天生成（招募开放30天）；招募过期后应创建新招募。数据库服务端、Python 依赖不包含在压缩包中。部署脚本尚未在用户 Windows 上验证。

## 验收证据

- `tests/http_full_results.txt`：完整 ASGI HTTP 测试 50 条 PASS，在真实 MySQL 8.0.46 中使用低权限应用账号执行。`tests/test_portal.py` 可复现（需新建演示数据库，测试会写入业务数据）。`pip install httpx` 后运行；非默认数据库需设置 `IEEE_DB`，并配置 `IEEE_MYSQL_COMMAND` 或本地 `app-db.cnf`。
- `tests/mysql_web_verification.txt`：实际数据库查询、结题状态历史与对象数量。
- `tests/screenshots/`：由真实服务器响应 HTML + 项目 CSS 通过 Chromium 渲染的截图，非静态设计稿；但是不代表完成实时浏览器交互测试。环境对 localhost 浏览器导航有策略限制，`browser_results.txt` 保留失败证据。`render_pages.py` 复现截图；`browser_smoke.py` 可在本地允许浏览器访问时进行真实浏览器测试（需安装 playwright 和 Chromium，并设置 CHROMIUM 环境变量）。
- `tests/06_lifecycle_results.txt` 等为 V0.2 历史实验记录，不计入本轮 50 条。本轮已完成重复并发与索引实验，见下方 V0.4 记录。

## 设计与安全边界

- 服务端固定操作白名单、服务器生成会话和 CSRF token，密码使用 scrypt；通过会话识别 actor，不相信前端提交的用户 ID；所有数据库修改经存储过程。实际测试已确认应用数据库账号直接 UPDATE 被拒绝。字符串以 UTF-8 十六进制 SQL 字面量传递，无 shell 拼接；固定 SQL 模板中只插入验证后的 ID、固定标识符和编码值。
- 当前使用 MySQL CLI 每次查询单独建立连接，适合小规模课程演示，尚需驱动/连接池优化。内存会话只适用于单进程服务。生产级 TLS、分布式登录限速、账号管理、数据库凭据隔离与只读权限细化未完成。数据库服务账号必须视为可信后端，因为其 EXECUTE 权限不能阻止掌握该账号的人伪造 actor 参数。
- UI 提供单笔报销单科目提交；数据库允许多明细，UI 尚未扩展。本轮已覆盖草稿编辑、申请撤回与成员退出；仍未覆盖所有编辑、删除等异常流程；成果与项目关闭规则为自主课程业务规则。报告包含范式分析及明确的受控冗余例外；最终 PDM 的 MySQL 8.0 扩展同步、Gitee 发布与演示视频仍待确认。
- `models/` 是先前已验证的 PowerDesigner 模型版本；运行数据库在其基础上增加了生成字段、唯一索引和 CHECK、触发器、过程，尚未将 MySQL 8.0 扩展同步到原生 PDM；本轮已完成业务字段一致性审查。`00_powerdesigner_export.sql` 仅作为原始证据，切勿直接执行其中的 DROP 语句。

## V0.4 验收与复现

- `tests/v04_setup_results.txt`：从零安装到独立 MySQL 8.0.46 数据库。
- `tests/v04_http_regression.txt`：旧版 50 项 HTTP 检查全部通过。
- `tests/v04_new_results.txt`：18 项新增检查全部通过。
- `tests/v04_concurrency_repeat.txt`：5 轮双录取事务及 5 轮双报销审批事务，均仅有一项成功。
- `tests/v04_index_repeat.txt`：预热后交替执行 10 轮，100000 条模拟数据，33.8 ms 与 0.168 ms 中位耗时。
- `tests/v04_model_audit.txt`：25 张表、195 个原始字段全部匹配；实际多一生成字段。
- `tests/v04_render_results.txt`：新版真实 HTML 响应的 Chromium 渲染，不是实时浏览器 E2E。

测试依赖 `pip install -r requirements-test.txt`。请只在独立、可丢弃的测试库运行 `python tests/test_portal.py`、`python tests/test_v04.py`、`python tests/repeat_concurrency.py`；这些测试会写入数据库。`python tests/audit_schema.py` 仅查询元数据。测试中日期基于 2026 年课程演示周期；将来执行时应按实际日期调整日期常量。使用另一个数据库名时设置 `IEEE_DB`，并将 `IEEE_MYSQL_COMMAND` 指向对应低权限账号。性能实验须先在独立基准库执行 schema 和 `tests/09_index_experiment.sql`，再运行 `tests/repeat_index.py`。

### 退出规则及限制
退出保留原成员与完成的任务记录；不释放历史招募名额。学生存在未完成分工、未处理报销或待审核成果认领时，不能退出。退出后可访问公开招募信息，但不再访问私有执行数据。重新加入必须通过合法双选。上述规则为课程原型自主设定。登录失败限制按客户端地址在单进程内计数，八次失败后限制五分钟；不适用于生产分布式服务。

### 模型与 SQL 的交付边界
保留经本地验证的 CDM/LDM/PDM；`database/01_schema.sql` 和 `02*.sql` 是部署事实来源，`00_powerdesigner_export.sql` 仅为原始证据。`models/IMPLEMENTATION_DELTA.md` 记录实际物理扩展。最终原生 PDM 的 MySQL 8.0 专有属性兼容性、完整浏览器 E2E、用户 Windows 部署、Gitee 发布和视频仍待确认。

## V0.5 交付补充

本版明确指定 CLI UTF-8 编解码以改善 Windows 兼容性、演示数据相对日期；新增 `run_demo.py`、精确主外键/唯一键审计、实际数据字典、课程报告与演示稿。V0.5 全新安装后 50 项主流程及 18 项异常检查通过；Linux 启动器真实本地 HTTP GET /login 返回 200，中文登录表单正常。`tests/v05_keys.txt` 记录主外键具体列、约束端点和唯一性匹配，`tests/v05_semantics.txt` 是当前数据一致性检查，不是所有可能写入的形式化证明。

**正式交付入口**：`docs/交付与演示.md`、`docs/课程设计报告.docx`、`docs/physical_data_dictionary.md`、`models/mysql8_live_table_definitions.sql`（实时结构快照，非部署脚本）。原生 PDM 仍使用 MySQL 5.0 建模模板，MySQL 8 扩展以 SQL 与元数据快照为准。未重新运行 Windows/PowerDesigner；未上传 Gitee、未录制真实操作视频。
