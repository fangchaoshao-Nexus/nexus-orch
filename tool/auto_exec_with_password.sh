#!/usr/bin/expect -f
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

# 版本更新：V2.0 (2025-11-21 01:51) - 创建

# 设置超时时间
set timeout 60
# 开启调试模式
exp_internal 1

# 禁用Gate keeper，避免干扰匹配
set expect_gatekeeper 0

# 定义自动输入函数：强制变量替换并简化匹配
proc auto_input {command keyword password} {
    # 执行命令
    spawn {*}$command
    
    # 循环等待包含关键字的提示（直接使用字符串拼接构建匹配模式）
    set count 0
    while {1} {
        expect {
            # 直接拼接关键字，使用通配符忽略前后内容和控制字符
            -nocase "*${keyword}*" {
                incr count
                send -- "$password\r"
                exp_continue
            }
            # 命令执行完成
            eof {
                break
            }
            # 超时处理
            timeout {
                puts "超时等待包含'$keyword'的提示（已匹配$count次）"
                exit 1
            }
        }
    }
    puts "共匹配到$count次'$keyword'提示并输入密码"
}

# 检查参数数量
if {$argc != 3} {
    puts "用法: $argv0 \"命令\" \"匹配关键字\" \"输入值\""
    puts "示例: $argv0 \"sh asadmin create-domain domain3\" \"password\" \"CNtrust@123$\""
    exit 1
}

# 解析参数
lassign $argv cmd keyword pwd

# 执行自动输入操作
auto_input $cmd $keyword $pwd
    
