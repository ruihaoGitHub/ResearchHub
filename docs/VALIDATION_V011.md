# V0.11 GitHub 发布候选验证
- 按旧版工程复用数据库脚本，未修改原业务 SQL。
- 30/30 本地 ASGI 模拟回归和 SQLite 查询表达式检查通过；角色统计与空状态检查通过。使用 requirements.txt 与 requirements-test.txt 中的指定依赖重新安装后通过。
- 登录页及三角色模板验证：花枝标记、装饰语义和移动端 CSS 本地检查；真实浏览器屏幕渲染不在此次执行环境中完成。
- MySQL 8.0.46 的二进制与依赖成功恢复，独立测试数据目录初始化成功。实际启动错误为 `Can't start server: UNIX Socket : Operation not permitted`，因此本轮没有声称通过真实 DB 端到端测试。
- Docker Compose YAML 结构、SQL 初始化顺序和授权过程白名单进行了静态验证；部署镜像 mysql:8.0.46 的仓库标签已核验存在。当前无 Docker 客户端/daemon，未完成 compose 实际运行。GitHub Actions 负责下一阶段部署检验。
- 原生模型文件及个人课程报告未公开打包；不包含真实密码、个人数据、AI/古典配乐、录制环境。所有数据库演示账号和记录为合成测试数据。
