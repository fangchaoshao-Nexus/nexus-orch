#!/bin/bash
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

# 版本更新：V2.0 (2025-10-08 00:43) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复
# 版本更新：V2.0 (2026-01-03 02:35) - 修复

# 单个文件传输脚本
# 使用scp命令将A服务器上的文件传输到B服务器上

# 检查参数
if [ $# -lt 5 ]; then
    echo "用法: $0 <源文件> <目标服务器用户> <目标服务器IP> <目标服务器端口> <目标服务器密码> [目标路径]"
    echo "示例: $0 /path/to/file.txt user 192.168.1.100 22 password /path/to/destination"
    exit 1
fi

# 参数设置
SOURCE_FILE="$1"          # 源文件路径
REMOTE_USER="$2"         # 远程服务器用户名
REMOTE_IP="$3"           # 远程服务器IP
REMOTE_PORT="$4"         # 远程服务器SSH端口
PASSWORD="$5"            # 远程服务器密码
DESTINATION_DIR="${6:-$(dirname $SOURCE_FILE)}"  # 目标路径，默认为源文件所在目录

# 检查源文件是否存在
if [ ! -f "$SOURCE_FILE" ]; then
    echo "错误: 源文件不存在 - $SOURCE_FILE"
    exit 1
fi

# 确保目标路径以/结尾
if [[ "$DESTINATION_DIR" != */ ]]; then
    DESTINATION_DIR="$DESTINATION_DIR/"
fi

# 创建临时Expect脚本
EXPECT_SCRIPT="$NexusOrchPwd/NexusOrch/tmp/transfer_$(date +%s).exp"

cat > "$EXPECT_SCRIPT" << EOF
#!/usr/bin/expect -f

# 超时设置（秒）
set timeout 300

# 获取参数
set source_file [lindex \$argv 0]
set remote_user [lindex \$argv 1]
set remote_ip [lindex \$argv 2]
set remote_port [lindex \$argv 3]
set password [lindex \$argv 4]
set destination_dir [lindex \$argv 5]

# 初始化退出状态变量
set exitcode 1

# 执行SCP命令
spawn /usr/bin/scp -P \${remote_port} \${source_file} \${remote_user}@\${remote_ip}:\${destination_dir}

# 处理各种可能的情况
expect {
    "yes/no" {
        send "yes\r"
        expect "password:"
        send "\${password}\r"
        exp_continue
    }
    "password:" {
        send "\${password}\r"
        exp_continue
    }
    "Permission denied" {
        puts "错误: 权限被拒绝"
        exit 2
    }
    "No such file or directory" {
        puts "错误: 文件或目录不存在"
        exit 3
    }
    "Connection refused" {
        puts "错误: 连接被拒绝"
        exit 4
    }
    "Name or service not known" {
        puts "错误: 主机名或服务未知"
        exit 5
    }
    timeout {
        puts "错误: 连接超时"
        exit 1
    }
    eof {
        # 到这一步先说明进程正常结束了，但还要看退出码
        set status [lindex [wait] 3]
        if { \$status == 0 } {
            puts "scp 命令执行成功"
            exit 0
        } else {
            puts "scp 命令执行失败，退出码: \$status"
            exit \$status
        }
    }
    exit \$exitcode
}
EOF

# 赋予执行权限
chmod +x "$EXPECT_SCRIPT"

# 执行传输
echo "开始传输文件: $SOURCE_FILE 到 $REMOTE_USER@$REMOTE_IP:$DESTINATION_DIR"
"$EXPECT_SCRIPT" ${SOURCE_FILE} ${REMOTE_USER} ${REMOTE_IP} ${REMOTE_PORT} ${PASSWORD} ${DESTINATION_DIR} > /dev/null 2>&1

# 检查传输结果
if [ $? -eq 0 ]; then
    echo "传输成功!"
    # 清理临时文件
    rm -f "$EXPECT_SCRIPT"
    exit 0
else
    echo "传输失败!"
    # 清理临时文件
    rm -f "$EXPECT_SCRIPT"
    exit 1
fi

