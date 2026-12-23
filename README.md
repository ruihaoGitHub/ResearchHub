# 师生合作科研课题管理系统 · ResearchHub

ResearchHub 面向高校科研培养与课题管理，为教师、学生和科研管理部门提供统一的科研工作台。系统记录需要留存、审批和统计的科研信息，不替代日常师生交流，不要求重复填写科研进展。

## 功能

| 用户 | 主要功能 |
| --- | --- |
| 教师 | 课题创建与提交、招募与学生选择、研究任务、经费、成果确认、中期及结题申请 |
| 学生 | 查找科研机会、申请与接受邀请、个人科研经历、任务进度、成果登记与认领 |
| 科研管理部门 | 立项与变更审批、经费审核、中期及结题验收、可视化统计、CSV 导出、师生账号管理 |

采用 FastAPI、Jinja2、MySQL 8.0，提供简洁的分角色工作台、响应式界面、本地字体与图标；业务状态约束、事务及统计视图在数据库中实现。

## 服务器部署

推荐由学校服务器运维人员安装 Docker Engine + Docker Compose v2、Git 和 Python 3.10+。应用面向 Linux 服务器部署，也支持 Windows/macOS Docker 环境。首次构建需网络访问容器镜像及 Python 软件源。

### 1. 安装服务

克隆本仓库，进入仓库根目录：

```bash
python3 deploy/prepare.py
docker compose up -d --build --wait
```

默认是正式使用模式，创建空业务数据库，**不导入演示账号、课题、成果或经费数据**。脚本生成本次安装独有的数据库密码，保存在本地 `.env`；请勿提交到 Git。应用采用专用低权限数据库账号，数据库不对外映射端口。MySQL 数据保存在 Docker 命名数据卷中。

### 2. 创建首个管理员

```bash
python3 deploy/bootstrap_admin.py --username admin --name 科研管理管理员
```

按提示设置不少于 12 个字符的初始密码。密码不会打印或进入命令行参数。管理员首次登录必须修改密码。管理员账号只能在服务器端初始化；随后可通过「账号管理」开通教师和学生账号，分配初始密码、停用或恢复账号、重置密码，并查看账号操作审计。新用户首次登录及重置密码后必须设置自己的密码。

### 3. 配置学校访问地址及 HTTPS

Web 服务默认仅监听服务器回环地址 `127.0.0.1:8765`，请通过学校已有的 HTTPS 网关或 Nginx 反向代理对外提供访问，例如 `https://research.example.edu/`（替换为学校实际分配的域名）。参考 [Nginx 配置示例](deploy/nginx.conf.example)，替换域名及证书路径，并由服务器管理员检查配置、DNS、访问控制和防火墙。

正式模式默认使用 Secure、HttpOnly、SameSite 会话 Cookie。不要将应用端口或数据库端口直接暴露到互联网，也不要关闭 HTTPS。HTTPS 证书、域名或校内统一认证由学校运维部门提供。

```mermaid
flowchart LR
  B[教师 / 学生 / 管理人员] -->|HTTPS| P[学校网关 / Nginx]
  P -->|本机回环| W[FastAPI 工作台]
  W -->|最小权限 SQL| D[(MySQL 8.0)]
  D --> V[(持久化数据卷)]
```

## 日常运维

```bash
docker compose ps
docker compose logs --tail 100
docker compose stop
docker compose start
```

- 停止、重建容器不会清除数据卷。不要在正式环境执行 `docker compose down -v`。
- 保存并妥善备份 `.env` 与数据库数据；禁止将数据库备份放进公开仓库。
- 升级前先备份和在独立测试环境验证。已有早期演示版本的数据卷不会自动迁移；本版采用独立数据卷，不会覆盖旧演示库。未来数据库变更须有经过验证的迁移方案。
- 管理员忘记密码时，服务器运维人员可运行 `python3 deploy/bootstrap_admin.py --username admin --recover`，重设后需再次改密。
- 单实例部署：当前会话保存在应用进程内，服务重启后用户需重新登录；不要直接配置多个应用副本。大规模并发使用前应验证负载并引入共享会话、数据库连接池等基础设施。

备份示例（在服务器根目录运行，限制备份文件权限）：

```bash
umask 077
docker compose exec -T db sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysqldump -uroot --single-transaction --routines --triggers --set-gtid-purged=OFF ieee_web_v08' > research-backup.sql
```

定期在独立数据库上演练恢复，并按学校数据安全、留存与备份制度管理备份。首次部署宜从院系小范围试点开始，确认角色权限、数据范围、学校身份与隐私制度、备份恢复、并发性能及安全评审后，再扩大使用范围。当前提供本地账号认证；对接学校 CAS/OIDC/统一身份认证需依据学校接口另行配置与开发。

## 独立体验环境（可选）

如需试用功能，可以启动不含真实信息的独立实例，使用另一组密码、端口、容器和数据卷。**不得将体验模式用于实际科研数据。**

```bash
python3 deploy/prepare.py --demo
docker compose -p researchhub-demo --env-file .env.demo up -d --build --wait
```

访问 http://127.0.0.1:8766/。演示账号为 `admin`、`teacher`、`student_a`，初始密码均为 `Demo2026!`。正式安装不会建立这些固定密码的账号。体验环境默认仅供本机访问。

## 数据库设计与维护

- [概念模型总览](docs/CDM_overview.svg) / [完整模型](docs/CDM_full.svg)
- [概念设计](docs/02_CDM_spec.md) / [逻辑设计](docs/03_LDM_review.md)
- [物理数据字典](docs/physical_data_dictionary.md)
- [模型与 SQL 实现差异](models/IMPLEMENTATION_DELTA.md)
- [科研业务流程设计](docs/V0.8_轻量业务流程.md)
- `database/01_schema.sql`、`02*.sql`：业务表、约束、触发器、视图、事务存储过程和账号管理扩展。
- `database/03_demo.sql`、`04_showcase.sql`：仅用于独立体验/测试的数据。

自动化测试位于 [GitHub Actions](../../actions)；分别验证体验模式下的业务生命周期和正式模式的空库初始化、密码管理、账号权限边界及停用流程。写入测试只可在可丢弃的独立数据卷中使用。

## 第三方资源

图标使用 Lucide（[许可证](static/icons/LICENSE.txt)），字体使用 [霞鹜文楷](static/fonts/README.md)（SIL OFL 1.1），花枝装饰为本项目 CSS 绘制。第三方资源遵循各自的许可证。项目代码的使用授权由项目所有者确定。
