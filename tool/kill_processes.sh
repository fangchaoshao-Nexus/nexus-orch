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

# 版本更新：V2.0 (2025-11-12 18:25) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 根据关键字搜索并终止进程的函数
kill_processes_by_keyword() {
    local keyword="$1"

    # 检查是否提供了关键字
    if [ -z "$keyword" ]; then
        echo "错误: 请提供搜索关键字"
        return 1
    fi

    echo "搜索包含关键字 '$keyword' 的进程..."

    # 搜索进程并获取进程ID
    local pids=$(ps aux | grep "$keyword" | grep -v grep | grep -v kill_processes.sh| awk '{print $2}')

    # 检查是否找到进程
    if [ -z "$pids" ]; then
        echo "未找到包含关键字 '$keyword' 的进程"
        return 0
    fi

    echo "找到以下进程:"
    ps aux | grep "$keyword" | grep -v grep

    # 尝试使用普通kill命令终止进程
    echo "正在尝试终止进程..."
    for pid in $pids; do
        echo "正在终止进程ID: $pid"
        kill "$pid"
    done

    # 等待1秒
    echo "等待1秒后检查进程状态..."
    sleep 1

    # 检查进程是否仍然存在
    for pid in $pids; do
        if ps -p "$pid" > /dev/null; then
            echo "进程ID $pid 仍然存在，正在强制终止..."
            ps auxf | grep "$pid" | grep -v grep | grep -v kill_processes.sh | awk '{print $2}' | xargs kill -9
            echo "进程ID $pid 已强制终止"
        else
            echo "进程ID $pid 已成功终止"
        fi
    done

    return 0
}

# 显示帮助信息
show_help() {
    echo "用法: $0 [选项] <搜索关键字>"
    echo "选项:"
    echo "  -h, --help    显示此帮助信息并退出"
}

# 解析命令行参数
parse_arguments() {
    local OPTIND opt long_opt
    while getopts "h-:" opt; do
        case "$opt" in
            h)
                show_help
                exit 0
                ;;
            -)
                long_opt="${OPTARG%%=*}"
                case "$long_opt" in
                    help)
                        show_help
                        exit 0
                        ;;
                    *)
                        echo "错误: 未知的长选项 --$long_opt"
                        show_help
                        exit 1
                        ;;
                esac
                ;;
            \?)
                echo "错误: 未知的选项 -$OPTARG"
                show_help
                exit 1
                ;;
        esac
    done
    shift $((OPTIND-1))

    # 检查是否提供了搜索关键字
    if [ $# -eq 0 ]; then
        echo "错误: 请提供搜索关键字"
        show_help
        exit 1
    fi

    keyword="$1"
}

# 主函数
main() {
    parse_arguments "$@"
    # 调用函数
    kill_processes_by_keyword "$keyword"

    # 检查函数返回值
    if [ $? -eq 0 ]; then
        echo "操作完成"
    else
        echo "操作失败"
        exit 1
    fi
}

# 执行主函数
main "$@"
