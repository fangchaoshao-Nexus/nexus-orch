# NexusOrch 声明式CLI工作流编排执行引擎 完整技能手册
技能ID：NexusOrch_CLI_Workflow_001
版本：V1.0
适用场景：Linux/Unix 运维自动化、AI任务流水线、批量任务编排、数据库操作、文件传输
核心定位：声明式配置驱动、DAG拓扑排序、断点续跑、安全可控的Shell级工作流引擎
AI适配：天然契合AI领域CLI演进方向，支持大模型微调/推理/数据预处理流水线、AI Agent任务调度

================================================================================
# 一、前置条件
## 1.1 环境要求
- 操作系统：CentOS 7+/Ubuntu 18.0+/Kylin Server 10
- Shell环境：Bash 4.0+ / POSIX Shell
- 必装依赖：yum install -y expect openssl lvm2 util-linux
- 数据库依赖（按需）：mysql-client、PostgreSQL-client、达梦dmdbms

## 1.2 必配环境变量
# 永久配置环境变量
echo 'export NexusOrchPwd=/home/app/NexusOrch' >> /etc/profile
source /etc/profile

## 1.3 权限要求
- 普通任务：目录读写权限 + 脚本执行权限
- 系统级操作（LVM/磁盘/配置修改）：必须使用root权限

================================================================================
# 二、核心使用指令（可直接复制执行）
## 2.1 环境初始化与校验
# 校验工具环境（任意脚本执行-h查看帮助）
sh $NexusOrchPwd/NexusOrch/bin/com/任意脚本.sh -h

## 2.2 原子任务批量执行（CLI直接调用）
# 1. 批量远程命令执行
sh $NexusOrchPwd/NexusOrch/bin/com/batch_auto_exec_with_password.sh -c 配置文件.conf

# 2. MySQL数据库批量备份
sh $NexusOrchPwd/NexusOrch/bin/com/batch_mysql_backup.sh -c 备份配置.conf

# 3. 跨服务器批量文件传输
sh $NexusOrchPwd/NexusOrch/bin/com/batch_transfer_file.sh -c 传输配置.conf

# 4. 配置文件批量参数修改
sh $NexusOrchPwd/NexusOrch/bin/com/batch_modify_file_parameter.sh -c 配置.conf

## 2.3 声明式工作流编排（核心能力）
# 1. 创建工作流项目（交互式声明配置、依赖关系）
sh $NexusOrchPwd/NexusOrch/bin/com/create_project.sh

# 2. 执行工作流项目（自动DAG拓扑排序+断点续跑）
sh $NexusOrchPwd/NexusOrch/bin/com/execute_project.sh

## 2.4 企业级安全与进程守护
# 1. 日志AES-256加密+自动清理
sh $NexusOrchPwd/NexusOrch/bin/com/cron_log_encrypt_purge.sh 自定义配置.conf

# 2. 后台进程守护（异常自动重启）
nohup sh $NexusOrchPwd/NexusOrch/bin/com/process_monitor.sh &

================================================================================
# 三、配置规范
## 3.1 通用规则
- 配置文件路径：$NexusOrchPwd/NexusOrch/etc/
- 支持格式：.conf / .txt
- 注释符号：#
- 特殊字符：必须用英文双引号包裹

## 3.2 执行模式
- A模式：命令行直接传参，适用于简单单任务
- B模式：配置文件传参，适用于AI流水线/复杂运维场景

## 3.3 项目进度文件固定格式（11列）
活动名|脚本路径|参数|时历|紧前活动|ES|EF|LF|LS|紧后活动|嵌套项目

================================================================================
# 四、核心特性
1. 断点续跑：任务中断后，重新执行execute_project.sh自动从失败节点恢复
2. 密码脱敏：所有敏感密码在日志中自动替换为[FILTERED]，无信息泄露
3. 错误控制：支持EXIT_ON_ERROR=true（遇错退出）/false（跳过继续）
4. DAG编排：自动解析任务依赖，拓扑排序无死锁执行
5. 状态追溯：执行状态存储在var/status/，日志存储在var/log/
6. 日志加密：支持AES-256-CBC加密，加密后生成.enc文件，原始文件自动清理

================================================================================
# 五、故障排查
1. 执行失败：查看var/log/对应脚本日志，定位参数/权限/依赖问题
2. 任务中断：修复异常后直接执行execute_project.sh，无需重新开始
3. 依赖缺失：重新执行yum安装命令补装expect/openssl/lvm2等工具
4. 权限报错：切换root用户，重新赋予工具目录读写执行权限
5. 环境变量失效：重新执行source /etc/profile，校验NexusOrchPwd变量

================================================================================
# 六、输出标准
1. 退出码：0=执行成功，非0=执行失败
2. 日志文件：按脚本名称生成，包含时间戳、日志级别、脱敏信息
3. 状态文件：记录任务执行节点，支撑断点续跑能力
4. 加密文件：日志加密后生成.enc后缀，原始日志自动清理

================================================================================
# 七、AI场景适配说明
本引擎与AI领域CLI发展方向高度契合，可直接作为：
1. 大模型数据预处理、微调、推理的自动化工作流底层引擎
2. AI Agent智能体的CLI任务执行载体
3. AI流水线声明式编排、断点恢复、状态管理的标准化工具
