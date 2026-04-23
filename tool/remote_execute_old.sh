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

# 版本更新：V2.0 (2025-12) - 修复

# 远程执行命令脚本（兼容基础sh）
# 功能：适配同步/异步命令，校验命令实际执行结果，避免误判启动成功
# 兼容说明：仅使用POSIX标准语法，不依赖Bash扩展

# 检查参数个数
echo "参数个数 $#"
echo "REMOTE_USER: $1"
echo "REMOTE_IP: $2"
echo "REMOTE_PORT: $3"
echo "PASSWORD: $4"
echo "REMOTE_COMMAND: $5"

# 校验参数是否完整（至少5个参数）
if [ $# -lt 5 ]; then
    echo "用法: $0 <目标服务器用户> <目标服务器IP> <目标服务器端口> <目标服务器密码> <远程执行命令>"
    exit 1
fi

# 参数赋值（POSIX标准写法，避免Bash扩展）
REMOTE_USER="$1"
REMOTE_IP="$2"
REMOTE_PORT="$3"
PASSWORD="$4"
REMOTE_COMMAND="$5"

# 配置核心参数
# 最大重试次数：1次（避免重复启动导致端口占用）
# SSH超时时间：60秒（适配中等耗时的同步启动命令）
# 重试间隔：5秒（连接失败后的等待时间）
RETRY_TIMES=1
SSH_TIMEOUT=60
RETRY_INTERVAL=5

# 检查环境变量NexusOrchPwd是否定义
# 该变量需指向NexusOrch根目录，用于存放临时脚本
if [ -z "$NexusOrchPwd" ]; then
    echo "错误：环境变量 NexusOrchPwd 未定义，请先设置该变量指向NexusOrch根目录"
    exit 1
fi

# 定义临时目录路径
# 用于存放自动生成的Expect脚本
TMP_DIR="$NexusOrchPwd/NexusOrch/tmp"

# 创建临时目录
# -p 参数：确保父目录不存在时自动创建，基础sh兼容
mkdir -p "$TMP_DIR" || {
    echo "错误：创建临时目录 $TMP_DIR 失败，请检查权限"
    exit 1
}

# 生成临时Expect脚本文件名
# 时间戳（秒级）+ 随机数（1000-9999）：避免文件名重复
TIMESTAMP=$(date +%s)
RANDOM_NUM=$(( (RANDOM % 10000) + 1000 ))
EXPECT_SCRIPT="$TMP_DIR/execute_${TIMESTAMP}_${RANDOM_NUM}.exp"

# 生成Expect脚本内容
# Expect脚本功能：处理SSH登录交互、执行远程命令、捕获执行结果
cat > "$EXPECT_SCRIPT" << 'EOF'
#!/usr/bin/expect -f

# 导入外部参数（顺序与sh脚本传递一致）
# 参数0：远程服务器用户名
# 参数1：远程服务器IP
# 参数2：远程服务器SSH端口
# 参数3：远程服务器密码
# 参数4：待执行的远程命令
# 参数5：最大重试次数
# 参数6：SSH连接超时时间（秒）
# 参数7：重试间隔时间（秒）
set remote_user [lindex $argv 0]
set remote_ip [lindex $argv 1]
set remote_port [lindex $argv 2]
set password [lindex $argv 3]
set remote_command [lindex $argv 4]
set max_retry [lindex $argv 5]
set timeout [lindex $argv 6]
set retry_interval [lindex $argv 7]

# 初始化变量
# exitcode：脚本最终退出码（0=成功，1=失败）
# retry：当前重试次数（从0开始计数）
set exitcode 1
set retry 0

# 重试循环：未达到最大重试次数则继续尝试
while {$retry < $max_retry} {
    # 重试次数自增
    incr retry
    
    # 打印当前重试信息
    puts "第 $retry/$max_retry 次尝试连接 $remote_user@$remote_ip:$remote_port"

    # 启动SSH进程，执行远程命令
    # -o ConnectTimeout：SSH连接超时时间
    # -o StrictHostKeyChecking=no：自动接受新主机密钥，避免交互卡住
    # -p：指定SSH端口
    spawn /usr/bin/ssh -o ConnectTimeout=$timeout -o StrictHostKeyChecking=no -p $remote_port $remote_user@$remote_ip "$remote_command"

    # 处理SSH交互场景
    expect {
        # 场景1：密码提示（兼容大小写，如Password:、password:）
        -nocase "password:" {
            # 发送密码并回车
            send "$password\r"
            # 继续等待后续交互（如登录成功、密码错误等）
            exp_continue
        }

        # 场景2：命令执行完成（eof表示SSH连接自然关闭）
        eof {
            # 获取命令退出状态码（wait返回的列表中第4个元素是状态码）
            set status [lindex [wait] 3]
            
            # 根据状态码判断执行结果
            if {$status == 0} {
                puts "命令执行成功，退出码：$status"
                set exitcode 0
            } else {
                puts "命令执行失败，退出码：$status"
                set exitcode 1
            }
            
            # 无需close（eof已表示连接关闭），退出expect循环
            break
        }

        # 场景3：权限被拒绝（密码错误或用户无执行权限）
        "Permission denied" {
            puts "错误：权限被拒绝（密码错误或用户无执行权限）"
            # 关闭SSH连接
            close
            # 直接退出，返回状态码2
            exit 2
        }

        # 场景4：连接被拒绝（SSH服务未启动或端口错误）
        "Connection refused" {
            puts "错误：连接被拒绝，请检查SSH服务和端口"
            # 关闭SSH连接
            close
            # 等待重试间隔后继续循环
            sleep $retry_interval
            continue
        }

        # 场景5：连接超时（SSH连接未在指定时间内建立）
        timeout {
            puts "错误：命令执行超时（超时时间：$timeout 秒）"
            # 关闭SSH连接
            close
            # 等待重试间隔后继续循环
            sleep $retry_interval
            continue
        }
    }

    # 若命令执行成功，退出重试循环
    if {$exitcode == 0} {
        break
    }
}

# 输出最终退出码（0=成功，非0=失败）
exit $exitcode
EOF

# 赋予临时Expect脚本执行权限
# 基础sh兼容写法，失败时清理脚本并退出
chmod +x "$EXPECT_SCRIPT" || {
    echo "错误：赋予临时脚本执行权限失败"
    rm -f "$EXPECT_SCRIPT"
    exit 1
}

# 执行Expect脚本，传递所有参数
echo "开始在 $REMOTE_USER@$REMOTE_IP:$REMOTE_PORT 上执行命令：$REMOTE_COMMAND"
"$EXPECT_SCRIPT" "$REMOTE_USER" "$REMOTE_IP" "$REMOTE_PORT" "$PASSWORD" "$REMOTE_COMMAND" "$RETRY_TIMES" "$SSH_TIMEOUT" "$RETRY_INTERVAL"

# 捕获Expect脚本的执行结果（退出码）
EXEC_STATUS=$?

# 清理临时文件（基础sh兼容）
# 失败时给出警告，不影响主流程
rm -f "$EXPECT_SCRIPT" || {
    echo "警告：清理临时脚本 $EXPECT_SCRIPT 失败，请手动删除"
}

# 输出最终执行状态
if [ $EXEC_STATUS -eq 0 ]; then
    echo "$0 命令执行成功"
    exit 0
else
    echo "$0 命令执行失败，状态码：$EXEC_STATUS"
    exit $EXEC_STATUS
fi
