# logops
基于 Shell 与 Docker 的日志分析服务
> 《Unix与Linux系统》课程设计
> 单人实现，完成全部M1‑M5必做功能

## 项目简介
本项目实现一套一键交付的日志分析系统。对 Nginx 访问日志做统计分析，输出 Markdown 报告与 CSV 汇总文件；使用 Docker Compose 托管 Web 服务；提供巡检脚本做磁盘、内存、容器状态告警；支持 cron 定时执行分析任务。拿到仓库后执行少量命令即可完成整套环境部署。

## 运行环境
- Ubuntu 22.04
- Docker 24 + Docker Compose v2
- bash、grep、awk、sed、wget

## 仓库目录结构
```
logops/
├── init.sh                 # M1 初始化脚本：依赖检查、创建目录、生成.env
├── analyze.sh              # M2 日志分析脚本，输出 report.md summary.csv
├── check.sh                # M5 巡检脚本：磁盘、内存、容器状态检测告警
├── deploy.sh               # M5 一键部署：build → up → 等待健康 → 生成报告
├── Dockerfile              # M3 Web镜像构建（非root运行）
├── compose.yml             # M4 Compose编排配置，卷挂载、健康检查、日志限制
├── .env.example            # 环境变量模板，密码不提交git
├── conf/
│   └── cron-task           # crontab定时任务模板
├── data/logs/              # 存放原始Nginx访问日志，挂载进容器
├── out/                    # 输出报告、告警日志，不纳入git版本管理
├── .gitignore              # git忽略配置
└── README.md               # 本说明文档
```

## 快速部署使用
```bash
# 1.克隆仓库后，进入项目根目录，赋予脚本可执行权限
chmod +x init.sh analyze.sh check.sh deploy.sh

# 2.执行环境初始化（连续执行两次用于验证幂等性）
./init.sh

# 3.单独运行日志分析
./analyze.sh --help
./analyze.sh

# 4.一键构建镜像、启动容器、等待健康检查、自动生成报告
./deploy.sh

# 5.执行系统巡检
./check.sh
```

服务访问地址：`[http://127.0.0.1:8080](http://127.0.0.1:8080)`
报告访问路径：`[http://127.0.0.1:8080/out/report.md](http://127.0.0.1:8080/out/report.md)`

> 端口可修改 .env 文件中 WEB_PORT 变量。

## Cron 定时任务配置
`conf/cron-task` 为定时任务模板，**务必修改模板内为本机项目绝对路径**。
加载定时任务：
```bash
crontab conf/cron-task
```
> 注意：cron环境PATH与交互式shell不同，脚本全部使用绝对路径，避免命令找不到。

## 验收测试操作指引
### 1. init.sh 幂等测试
连续两次执行
```bash
./init.sh
```
第二次输出提示：`.env 已存在，跳过`，不会覆盖已有配置文件。

### 2. analyze.sh 参数测试
```bash
./analyze.sh --help
```
传入非法参数会打印帮助信息并以 exit 2 退出。

### 3. 故障告警测试
停止web容器，再执行巡检脚本
```bash
docker stop logops-web-1
./check.sh
```
- check.sh 返回非0退出码
- `out/alert.log` 写入告警记录

恢复容器：
```bash
docker compose start web
```

### 4. 数据持久化验证
```bash
docker compose down
docker compose up -d
```
容器销毁重建后，`data/logs`、`out`目录数据保留，通过
```bash
docker inspect logops-web-1
```
查看 Mounts 字段确认卷挂载生效。

## 脚本参数说明
### init.sh
无参数；检查系统依赖，创建目录，基于.env.example生成.env并填充随机密码。

### analyze.sh
```bash
--log FILE     指定待分析日志文件，默认 data/logs/access.log
--top N        TOP-N访问页面，默认10
--out DIR      报告输出目录，默认 out
--help         打印帮助信息
```
输出文件：`report.md`（markdown报告）、`summary.csv`（可使用Excel打开）
统计指标：总请求数、独立IP、TOP‑N页面、状态码分布、5xx错误明细、按小时访问趋势。

### check.sh
无参数；读取.env中内存、磁盘阈值；检测磁盘使用率、内存使用率、web容器健康状态；异常写入`out/alert.log`，异常时exit 1，正常exit 0。

### deploy.sh
无参数；执行镜像构建、后台启动服务、轮询等待healthy状态，超时120秒；成功后调用analyze.sh生成报告，打印访问地址；任意步骤失败脚本直接退出。

## 工程约束说明
1. 密码、端口全部存放于`.env`，不硬编码在脚本与镜像，`.env`加入gitignore，不提交版本库。
2. 所有脚本头部启用 `set -euo pipefail`，严格错误处理，禁止静默失败。
3. 脚本全部具备幂等性，支持cron定时调用。
4. Web容器使用普通非root用户运行，遵循最小权限原则。
5. 容器日志配置max-size、max-file，防止日志占满磁盘。

## 分工表
| 姓名 | 学号 | 角色 | 负责模块 |
|------|------|------|----------|
| 。。。  | XXXX | 单人全栈开发 | M1‑M5全部模块：脚本开发、Docker配置、测试、文档编写 |

## 注意事项
1. 演示环境请提前拉取镜像，保证网络断开也可以正常运行。
2. 将Nginx访问日志样例放入 `data/logs/access.log` 才可正常分析。
3. `compose down` 删除容器保留卷数据；`compose down -v` 会删除挂载卷，会丢失数据，验收测试不要执行该命令。
4. 修改脚本建议使用 shellcheck 工具做静态检查，消除告警。
