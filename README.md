# 师生合作科研课题管理系统

面向本科科研培养的轻量化管理工具：将课题立项、招募申请、成果认领、科研过程和结题审核组织为可追踪的记录，不替代师生日常交流。

**复杂性留给数据库，便利性留给用户。**

- 教师：创建和提交课题、招募学生、确认申请与成果、提交中期和结题报告。
- 学生：发现科研机会、申请加入、查看自己的科研经历及已确认的贡献。
- 科研管理部门：必要审批、科研统计可视化、经费与期限分析、CSV 导出。
- 统一风格：楷体、本地离线资源、原创淡粉花枝、响应式单页工作台。

## 快速部署（推荐 Docker）

适用于已经安装并启动 Docker Desktop 或 Docker Engine + Compose v2 的 Windows、macOS、Linux 机器。首次构建需网络以拉取镜像、安装依赖；之后可以复用镜像与数据卷。

1. 克隆本仓库，并在仓库根目录打开终端。
2. 生成当前安装独有的本地数据库密码（Python 3.10+）：

   ```bash
   python deploy/prepare.py
   ```

   某些 macOS/Linux 机器命令为 `python3 deploy/prepare.py`。此命令只在首次创建被 Git 忽略的 `.env`，不会覆盖或打印密码。请保留它，不要发给他人。

3. 启动并等待 MySQL 自动初始化、Web 服务健康检查：

   ```bash
   docker compose up -d --build --wait
   ```

4. 打开浏览器 **http://127.0.0.1:8765/**。如果端口冲突，修改本地 `.env` 中的 `IEEE_PORT` 后再次启动（无需改数据库）。

   | 角色 | 账号 | 演示密码 |
   | --- | --- | --- |
   | 管理员 | admin | Demo2026! |
   | 教师 | teacher / teacher_b | Demo2026! |
   | 学生 | student_a / student_b / student_c | Demo2026! |

所有账号、课题、学生与统计均为合成演示数据。默认仅监听本机回环地址，不映射数据库端口。**这是课程评阅部署方案；请勿使用公开演示账号、个人真实数据或直接暴露到公网。**

常用命令：

```bash
docker compose ps
docker compose logs --tail 100
docker compose stop
docker compose start
docker compose down
```

停止或移除容器不会删除命名数据卷。不要执行 `docker compose down -v`，除非明确想销毁整个演示数据库。首次初始化失败时先检查 `docker compose logs db`，不要盲目删除卷。不得把不同安装的 `.env` 与旧数据卷混用。

**部署结构：**

```mermaid
flowchart LR
  B[本机浏览器] -->|HTTP 127.0.0.1:8765| W[FastAPI + Jinja2]
  W -->|低权限 MySQL 客户端| D[(MySQL 8.0.46)]
  D --> V[(持久化数据卷)]
```

初始化阶段按 `database/01_schema.sql`、`02*.sql`、`03_demo.sql`、`04_showcase.sql` 顺序执行。应用容器不拥有 root 数据库密码，数据库应用账号仅获 SELECT 和指定业务存储过程的 EXECUTE 权限。SQL 文件是物理实现依据，包含基础实体、主外键、约束、触发器、视图与事务过程。

## 不使用 Docker：本机 MySQL + Python

若电脑已安装 MySQL 8.0 和 Python 3.10+，使用原本的 Windows 启动方式也可以。请先将 MySQL 的 bin 加入 PATH，并创建本地管理员登录路径：

```powershell
mysql_config_editor set --login-path=lab_admin --host=localhost --user=root --password
```

然后双击 `start_windows.cmd`。或者手动执行：

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe setup_demo.py --showcase
.\.venv\Scripts\python.exe run_demo.py
```

macOS/Linux 使用 `source .venv/bin/activate` 后执行 Python 命令。初始化会创建独立演示库 `ieee_web_v08` 和随机密码的应用账号；发现已有同名数据库或配置会中止，不会覆盖旧数据。成功后再次启动只执行 `run_demo.py`，不必重复初始化。若旧版本已有演示数据，请先备份；本版不执行旧库自动迁移。

## 数据库设计资料

- [概念模型总览](docs/CDM_overview.svg) / [全图](docs/CDM_full.svg)
- [CDM 设计说明](docs/02_CDM_spec.md)
- [LDM 评审](docs/03_LDM_review.md)
- [物理数据字典](docs/physical_data_dictionary.md)
- [模型与实际 SQL 差异](models/IMPLEMENTATION_DELTA.md)
- [需求分析](docs/requirements_v0.1.md)

已有课程设计原始文件中包含原电脑的身份元数据，公开候选包仅保留设计导出、文档与部署所需 SQL；原生 PowerDesigner 文件和正式报告单独交付。

## 测试与验证

```bash
python -m pip install -r requirements-test.txt
python tests/test_v08_mock.py
python tests/test_v09_dashboard.py
python tests/test_live_visuals.py
```

上面是模板、角色范围、业务分发及查询逻辑的本地回归检查，模拟写入并不代表真实数据库测试。服务启动后，运行 `python tests/smoke_deployment.py` 检查三角色真实 HTTP 登录和健康端点。使用另一端口时设置 `IEEE_BASE_URL`。

`tests/test_v08_mysql.py` 会写入课题、申请及成果，**只能用于全新可丢弃演示库**。GitHub Actions 的部署工作流将尝试在独立数据卷上构建、启动并进行真实 HTTP 检查；工作流运行结果应作为发布后的独立验收证据。

当前发布候选在本次环境已通过本地模板/模拟回归检查。MySQL 8.0.46 解包并初始化成功，但服务器启动时环境禁止建立 UNIX socket；本环境也没有 Docker，因此尚未验证 Compose 容器的端到端运行。详见 [本次验证](docs/VALIDATION_V011.md)。

## 资源与安全边界

- 图标来自 Lucide，许可证见 [static/icons/LICENSE.txt](static/icons/LICENSE.txt)；花枝为本项目原有 CSS 绘制素材，无外部服务。
- 自带 [霞鹜文楷](static/fonts/README.md) 开放字体（SIL OFL 1.1），无需 CDN。
- 不提交 `.env`、数据库配置、虚拟环境、真实数据、录制素材或个人报告。
- 本应用采用单进程内存会话、演示角色及密码，适用于本机课程展示。正式校园环境必须另行实现真实身份管理、认证与权限审计、HTTPS、备份、部署监控、密码重置和数据保护等。
- 项目代码的公开许可待作者决定；第三方资源各自遵循其原有授权。

