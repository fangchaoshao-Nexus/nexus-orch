#!/bin/sh
# Copyright © 2025 Jinan Nexus InfoTech Co., Ltd. 济南圈子信息技术有限公司
# All Rights Reserved. 保留所有权利，未经授权禁止转载、修改、商用
#
# 软件名称: Nexus Orchestration 软件 V2.0
# 核心声明：本软件所有代码/逻辑/设计均为纯自研开发，未引用任何第三方开源/商业代码
# 软件著作权完整归属：济南圈子信息技术有限公司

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

# 版本更新：V2.0 (2025-08-29 03:55) - 创建
# 版本更新：V2.0 (2025-11-15 02:47) - 修复
# 版本更新：V2.0 (2025-11-21 11:51) - 修复
# 版本更新：V2.0 (2026-01-03 02:11) - 修复

# 远程执行命令脚本（整合版）
# 功能：兼容基础sh，支持自动填写密码、重试机制、完善错误处理
# 优势：整合A版的POSIX兼容性与B版的增强错误处理，优化临时文件管理

# 打印参数信息（便于调试）
echo "参数个数: $#"
echo "REMOTE_USER: $1"
echo "REMOTE_IP: $2"
echo "REMOTE_PORT: $3"
echo "PASSWORD: $4"
echo "REMOTE_COMMAND: $5"

# 校验参数完整性（至少5个参数）
if [ $# -lt 5 ]; then
    echo "用法: $0 <目标服务器用户> <目标服务器IP> <目标服务器端口> <目标服务器密码> <远程执行命令>"
    echo "示例: $0 user 192.168.1.100 22 password \"ls -l\""
    exit 1
fi

# 参数赋值（POSIX标准写法，兼容基础sh）
REMOTE_USER="$1"
REMOTE_IP="$2"
REMOTE_PORT="$3"
PASSWORD="$4"
REMOTE_COMMAND="$5"

# 核心配置参数
RETRY_TIMES=3                  # 保留B版的3次重试，增强网络适应性
SSH_TIMEOUT=60                 # 保留A版的60秒超时，适配中等耗时命令
RETRY_INTERVAL=5               # 重试间隔，平衡效率与稳定性

# 检查环境变量（A版优势：确保临时目录路径正确）
if [ -z "$NexusOrchPwd" ]; then
    echo "错误：环境变量 NexusOrchPwd 未定义，请先设置该变量指向NexusOrch根目录"
    exit 1
fi

# 临时文件管理（A版优势：时间戳+随机数避免重名）
TMP_DIR="$NexusOrchPwd/NexusOrch/tmp"
mkdir -p "$TMP_DIR" || {
    echo "错误：创建临时目录 $TMP_DIR 失败，请检查权限"
    exit 1
}
TIMESTAMP=$(date +%s)
RANDOM_NUM=$(( (RANDOM % 10000) + 1000 ))  # 1000-9999随机数
EXPECT_SCRIPT="$TMP_DIR/execute_${TIMESTAMP}_${RANDOM_NUM}.exp"

# 生成Expect脚本（整合双方错误处理优势）
cat > "$EXPECT_SCRIPT" << 'EOF'
#!/usr/bin/expect -f

# 参数定义（与sh脚本传递顺序一致）
set remote_user [lindex $argv 0]
set remote_ip [lindex $argv 1]
set remote_port [lindex $argv 2]
set password [lindex $argv 3]
set remote_command [lindex $argv 4]
set max_retry [lindex $argv 5]
set timeout [lindex $argv 6]
set retry_interval [lindex $argv 7]

# 初始化变量
set exitcode 1
set retry 0

# 重试循环（B版优势：多场景重试机制）
while {$retry < $max_retry} {
    incr retry
    puts "第 $retry/$max_retry 次尝试连接 $remote_user@$remote_ip:$remote_port"

    # SSH命令（A版优势：StrictHostKeyChecking=no避免交互卡住）
    spawn /usr/bin/ssh -o ConnectTimeout=$timeout \
                       -o StrictHostKeyChecking=no \
                       -p $remote_port $remote_user@$remote_ip "$remote_command"

    expect {
        # 密码提示（兼容大小写）
        -nocase "password:" {
            send "$password\r"
            exp_continue
        }
        # 首次连接主机密钥确认（B版优势：处理yes/no场景）
        "yes/no" {
            send "yes\r"
            expect -nocase "password:"
            send "$password\r"
            exp_continue
        }
        # 权限被拒绝（A版优势：详细错误提示）
        "Permission denied" {
            puts "错误：权限被拒绝（密码错误或用户无执行权限）"
            close
            exit 2
        }
        # 连接被拒绝（B版优势：明确场景提示）
        "Connection refused" {
            puts "错误：连接被拒绝，请检查SSH服务和端口"
            close
            sleep $retry_interval
            continue
        }
        # 文件不存在（B版新增错误场景）
        "No such file or directory" {
            puts "错误：远程命令引用的文件或目录不存在"
            exit 3
        }
        # 主机名未知（B版新增错误场景）
        "Name or service not known" {
            puts "错误：主机名或服务未知，请检查IP地址"
            exit 5
        }
        # 超时处理（整合版：明确超时类型）
        timeout {
            puts "错误：连接超时（超时时间：$timeout 秒）"
            close
            sleep $retry_interval
            continue
        }
        # 命令执行完成（A版优势：精准捕获退出码）
        eof {
            set status [lindex [wait] 3]
            if {$status == 0} {
                puts "命令执行成功，退出码：$status"
                set exitcode 0
            } else {
                puts "命令执行失败，退出码：$status"
                set exitcode $status
            }
            break
        }
    }

    if {$exitcode == 0} {
        break
    }
}

exit $exitcode
EOF

# 赋予执行权限（A版优势：失败处理+清理）
chmod +x "$EXPECT_SCRIPT" || {
    echo "错误：赋予临时脚本执行权限失败"
    rm -f "$EXPECT_SCRIPT"
    exit 1
}

# 执行远程命令
echo "开始在 $REMOTE_USER@$REMOTE_IP:$REMOTE_PORT 上执行命令：$REMOTE_COMMAND"
"$EXPECT_SCRIPT" "$REMOTE_USER" "$REMOTE_IP" "$REMOTE_PORT" "$PASSWORD" "$REMOTE_COMMAND" "$RETRY_TIMES" "$SSH_TIMEOUT" "$RETRY_INTERVAL"

# 捕获执行状态
EXEC_STATUS=$?

# 清理临时文件（A版优势：清理失败警告）
rm -f "$EXPECT_SCRIPT" || {
    echo "警告：清理临时脚本 $EXPECT_SCRIPT 失败，请手动删除"
}

# 输出最终结果
if [ $EXEC_STATUS -eq 0 ]; then
    echo "$0 命令执行成功"
    exit 0
else
    echo "$0 命令执行失败，状态码：$EXEC_STATUS"
    exit $EXEC_STATUS
fi
