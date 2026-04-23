# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#         http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Copyright © 2025-2026 Jinan Nexus InfoTech Co., Ltd. 济南圈子信息技术有限公司
# All Rights Reserved. 保留所有权利，未经授权禁止转载、修改、商用
#
# 软件名称: Nexus Orchestration 软件 V2.0
# 核心声明：本软件所有代码/逻辑/设计均为纯自研开发，未引用任何第三方开源/商业代码
# 软件著作权完整归属：济南圈子信息技术有限公司

# NexusOrch 声明式CLI工作流编排执行引擎 完整技能手册
## 基础信息
- 技能ID：NexusOrch_CLI_Workflow_001
- 版本：V2.0（与软件版本对齐）
- 协议：Apache License 2.0
- 著作权归属：济南圈子信息技术有限公司
- 适用场景：Linux/Unix 运维自动化、AI任务流水线、批量任务编排、数据库操作、文件传输
- 核心定位：声明式配置驱动、DAG拓扑排序、断点续跑、安全可控的Shell级工作流引擎
- AI适配：天然契合AI领域CLI演进方向，支持大模型微调/推理/数据预处理流水线、AI Agent任务调度

================================================================================
# 一、前置条件
## 1.1 环境要求
- 操作系统：CentOS 7+/Ubuntu 18.0+/Kylin Server 10
- Shell环境：Bash 4.0+ / POSIX Shell
- 必装依赖：yum install -y expect openssl lvm2 util-linux
- 数据库依赖（按需）：mysql-client、PostgreSQL-client、达梦dmdbms

## 1.2 必配环境变量
# 永久配置环境变量（全局生效）
echo 'export NexusOrchPwd=/home/app/NexusOrch' >> /etc/profile
source /etc/profile

# 临时配置（仅当前会话生效）
export NexusOrchPwd=/home/app/NexusOrch

## 1.3 权限要求
- 普通任务：工具目录读写权限 + 脚本执行权限（chmod +x $NexusOrchPwd/NexusOrch/bin/com/*.sh）
- 系统级操作（LVM/磁盘/系统配置修改）：必须使用root用户或sudo权限

================================================================================
# 二、核心使用指令（可直接复制执行）
## 2.1 环境初始化与校验
# 校验工具完整性（任意核心脚本执行-h查看帮助）
sh $NexusOrchPwd/NexusOrch/bin/com/batch_auto_exec_with_password.sh -h

# 检查环境变量是否生效
echo $NexusOrchPwd

## 2.2 原子任务批量执行（CLI直接调用）
# 1. 批量远程命令执行（支持密码/密钥登录）
sh $NexusOrchPwd/NexusOrch/bin/com/batch_auto_exec_with_password.sh -c $NexusOrchPwd/NexusOrch/etc/remote_exec.conf

# 2. MySQL数据库批量备份（支持全量/增量备份）
sh $NexusOrchPwd/NexusOrch/bin/com/batch_mysql_backup.sh -c $NexusOrchPwd/NexusOrch/etc/mysql_backup.conf

# 3. 跨服务器批量文件传输（scp/rsync适配）
sh $NexusOrchPwd/NexusOrch/bin/com/batch_transfer_file.sh -c $NexusOrchPwd/NexusOrch/etc/file_transfer.conf

# 4. 配置文件批量参数修改（支持正则匹配替换）
sh $NexusOrchPwd/NexusOrch/bin/com/batch_modify_file_parameter.sh -c $NexusOrchPwd/NexusOrch/etc/file_modify.conf

## 2.3 声明式工作流编排（核心能力）
# 1. 创建工作流项目（交互式配置任务依赖、执行顺序）
sh $NexusOrchPwd/NexusOrch/bin/com/create_project.sh

# 2. 执行工作流项目（自动DAG拓扑排序 + 断点续跑）
sh $NexusOrchPwd/NexusOrch/bin/com/execute_project.sh

# 3. 强制重新执行项目（忽略断点，从头执行）
EXIT_ON_ERROR=false sh $NexusOrchPwd/NexusOrch/bin/com/execute_project.sh

## 2.4 企业级安全与进程守护
# 1. 日志AES-256加密+定时清理（默认保留7天日志）
sh $NexusOrchPwd/NexusOrch/bin/com/cron_log_encrypt_purge.sh $NexusOrchPwd/NexusOrch/etc/log_encrypt.conf

# 2. 后台进程守护（异常自动重启，输出守护日志）
nohup sh $NexusOrchPwd/NexusOrch/bin/com/process_monitor.sh > $NexusOrchPwd/NexusOrch/var/log/process_monitor.log 2>&1 &

================================================================================
# 三、配置规范
## 3.1 通用规则
- 配置文件根路径：$NexusOrchPwd/NexusOrch/etc/
- 支持格式：.conf / .txt（编码为UTF-8）
- 注释符号：#（行首注释，不支持行内注释）
- 特殊字符处理：空格/特殊符号（如$、&、|）需用英文双引号包裹
- 通用参数：
  - -h：查看帮助
  - -v：输出调试日志
  - -q：静默执行（仅输出错误信息）
  - -c：指定配置文件路径（必传）

## 3.2 执行模式
- A模式：命令行直接传参（适用于简单单任务）
  示例：sh batch_modify_file_parameter.sh -c config.conf -v
- B模式：配置文件传参（适用于AI流水线/复杂运维场景）
  示例：sh execute_project.sh -c ai_finetune_project.conf

## 3.3 项目进度文件固定格式（11列，竖线分隔）
活动名|脚本绝对路径|执行参数|预估耗时(秒)|紧前活动(多个用逗号分隔)|ES(最早开始时间)|EF(最早结束时间)|LF(最晚结束时间)|LS(最晚开始时间)|紧后活动(多个用逗号分隔)|嵌套项目(无则填空)

# 示例进度文件内容
# AI微调流水线示例
data_preprocess|$NexusOrchPwd/NexusOrch/bin/com/batch_transfer_file.sh|-c data_prep.conf|300||0|300|300|0|model_train|
model_train|$NexusOrchPwd/NexusOrch/bin/com/batch_auto_exec_with_password.sh|-c train.conf|1800|data_preprocess|300|2100|2100|300|model_eval|
model_eval|$NexusOrchPwd/NexusOrch/bin/com/batch_auto_exec_with_password.sh|-c eval.conf|600|model_train|2100|2700|2700|2100||

================================================================================
# 四、核心特性
1. 断点续跑：任务异常中断后，重新执行execute_project.sh自动读取var/status/下的状态文件，从失败节点恢复
2. 密码脱敏：所有明文密码在日志/控制台输出中自动替换为[FILTERED]，无敏感信息泄露
3. 错误控制：通过环境变量EXIT_ON_ERROR控制执行策略（true=遇错退出，false=跳过错误继续执行）
4. DAG编排：自动解析任务依赖关系，拓扑排序避免死锁，支持串行/并行任务调度
5. 状态追溯：执行状态全量存储在var/status/（按项目名分类），日志存储在var/log/（按脚本名+时间戳命名）
6. 日志加密：采用AES-256-CBC算法加密日志文件，加密后生成.enc后缀文件，原始日志自动删除
7. 原子化复用：脚本/活动/项目均可独立复用，新增AI流水线无需重复编写基础逻辑

================================================================================
# 五、故障排查
## 5.1 常见问题与解决方案
1. 执行脚本提示"找不到文件"
   - 排查：echo $NexusOrchPwd 确认环境变量正确；检查脚本路径是否存在
   - 修复：重新配置环境变量，或使用脚本绝对路径执行

2. 任务执行中断/失败
   - 排查：查看日志文件 $NexusOrchPwd/NexusOrch/var/log/[脚本名].log
   - 修复：解决日志中报错的权限/参数/依赖问题后，重新执行execute_project.sh自动续跑

3. 依赖缺失报错
   - 排查：执行 which expect / which openssl 确认工具是否安装
   - 修复：yum install -y expect openssl lvm2 util-linux

4. 权限拒绝报错
   - 修复：chmod -R 755 $NexusOrchPwd/NexusOrch/；切换root用户执行系统级操作

5. 环境变量失效
   - 修复：source /etc/profile；或在执行脚本前手动export NexusOrchPwd

## 5.2 日志与状态文件说明
- 日志路径：$NexusOrchPwd/NexusOrch/var/log/（含执行日志、加密日志、守护进程日志）
- 状态路径：$NexusOrchPwd/NexusOrch/var/status/（项目执行状态、断点信息）
- 临时文件：$NexusOrchPwd/NexusOrch/tmp/（执行过程中临时生成，可定期清理）

================================================================================
# 六、输出标准
1. 退出码规范：
   - 0：执行成功
   - 1：脚本参数错误
   - 2：配置文件不存在/格式错误
   - 3：权限不足