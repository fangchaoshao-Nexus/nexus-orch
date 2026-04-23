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

# 版本更新：V2.0 (2025-07-06 15:29) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

# 检查文件是否正在被写入及修改时间是否为昨天及以前
# 参数: 文件路径 [检查间隔(秒)]

# 显示使用帮助
show_usage() {
    echo "用法: $0 <源文件路径> <目标文件路径>"
    echo "示例: $0 /home/app/tongweb-ra/logs /home/app/Applicatio_Log/RA-8081"
}

# 检查命令行参数
check_arguments() {
    if [ $# -ne 2 ]; then
        show_usage
        exit 1
    fi
}

# 验证源文件路径
validate_input_file() {
    local input_file=$1
    if [ ! -e "$input_file" ]; then
        echo "错误: 输入文件 '$input_file' 不存在"
        exit 1
    fi
}

# 验证目标文件路径
prepare_output_dir() {
    local output_file=$1
    local output_dir=$(dirname "$output_file")
    
    if [ ! -d "$output_dir" ]; then
        mkdir -p "$output_dir"
        echo "已创建目标文件目录: $output_dir"
    fi
}

INTERVAL=5  # 默认检查间隔为5秒

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # 无颜色


# 获取当前日期和时间
CURRENT_DATE=$(date "+%Y-%m-%d")
CURRENT_TIMESTAMP=$(date +%s)
YESTERDAY_TIMESTAMP=$((CURRENT_TIMESTAMP - 86400))  # 24小时前
YESTERDAY_DATE=$(date -d "@$YESTERDAY_TIMESTAMP" "+%Y-%m-%d")

# 函数: 检查文件是否以写入模式打开
is_file_writable() {
    # 检查文件是否存在且可写
    if [ ! -w "$1" ]; then
        echo -e "${YELLOW}警告: 文件 '$1' 不可写${NC}"
        return 1
    else 
        # 检查是否有进程以写入模式打开文件
        if lsof -p $(fuser "$1" 2>/dev/null) 2>/dev/null | grep -q 'w '; then
            echo -e "${RED}文件正在被写入!${NC}"
            echo -e "${YELLOW}进程信息:${NC}"
            lsof -p $(fuser "$1" 2>/dev/null) 2>/dev/null | grep 'w '
            return 1
        else
            return 0
        fi
        return 0
    fi   
}

# 函数: 检查文件大小变化
check_file_size_change() {
    echo -e "\n${YELLOW}检查文件大小变化(间隔 ${INTERVAL} 秒)...${NC}"
    
    SIZE1=$(stat -c%s "$1")
    echo "初始大小: ${SIZE1} 字节"
    
    echo -ne "等待 ${INTERVAL} 秒..."
    for i in $(seq 1 $INTERVAL); do
        sleep 1
        echo -ne "."
    done
    echo
    
    SIZE2=$(stat -c%s "$1")
    echo "当前大小: ${SIZE2} 字节"
    
    if [ "$SIZE1" -ne "$SIZE2" ]; then
        echo -e "${RED}文件大小已变化，确定正在被写入!${NC}"
        DIFF=$((SIZE2 - SIZE1))
        if [ "$DIFF" -gt 0 ]; then
            echo -e "${YELLOW}增加了 ${DIFF} 字节${NC}"
        else
            echo -e "${YELLOW}减少了 $((DIFF * -1)) 字节${NC}"
        fi
        return 1
    else
        echo -e "${GREEN}文件大小未变化${NC}"
        return 0
    fi
}

# 函数: 检查文件修改时间变化
check_mtime_change() {
    echo -e "\n${YELLOW}检查文件修改时间变化...${NC}"
    
    MTIME1=$(stat -c %Y "$1")
    DATE1=$(date -d "@$MTIME1" "+%Y-%m-%d %H:%M:%S")
    echo "文件"$1"初始修改时间: ${DATE1}"
    
    echo -ne "等待 ${INTERVAL} 秒..."
    for i in $(seq 1 $INTERVAL); do
        sleep 1
        echo -ne "."
    done
    echo
    
    MTIME2=$(stat -c %Y "$1")
    DATE2=$(date -d "@$MTIME2" "+%Y-%m-%d %H:%M:%S")
    echo "文件"$1"当前修改时间: ${DATE2}"
    
    if [ "$MTIME1" -ne "$MTIME2" ]; then
        echo -e "${RED}文件修改时间已变化，确定正在被写入!${NC}"
        DIFF=$((MTIME2 - MTIME1))
        echo -e "${YELLOW}时间差: ${DIFF} 秒${NC}"
        return 1
    else
        echo -e "${GREEN}文件修改时间未变化${NC}"
        return 0
    fi
}

# 函数: 检查文件最后修改时间是否为昨天及以前
check_mtime_history() {
    echo -e "\n${YELLOW}方法4: 检查文件最后修改时间历史...${NC}"
    
    # 获取文件最后修改时间戳
    FILE_MTIME=$(stat -c %Y "$1")
    FILE_DATE=$(date -d "@$FILE_MTIME" "+%Y-%m-%d")
    FILE_TIME=$(date -d "@$FILE_MTIME" "+%H:%M:%S")
    
    echo "当前日期: ${CURRENT_DATE}"
    echo "昨天日期: ${YESTERDAY_DATE}"
    echo "文件"$1"最后修改日期: ${FILE_DATE} ${FILE_TIME}"
    
    # 转换日期为时间戳进行比较
    FILE_DATE_TIMESTAMP=$(date -d "$FILE_DATE" +%s)
    YESTERDAY_DATE_TIMESTAMP=$(date -d "$YESTERDAY_DATE" +%s)
    
    if [ "$FILE_DATE_TIMESTAMP" -lt "$YESTERDAY_DATE_TIMESTAMP" ]; then
        echo -e "${BLUE}文件最后修改时间早于昨天${NC}"
        return 0  # 修改时间早于昨天
    elif [ "$FILE_DATE_TIMESTAMP" -eq "$YESTERDAY_DATE_TIMESTAMP" ]; then
        echo -e "${BLUE}文件最后修改时间为昨天${NC}"
        return 0  # 修改时间为昨天
    else
        echo -e "${GREEN}文件最后修改时间为今天${NC}"
        return 1  # 修改时间为今天
    fi
}

can_move_file()
{
if [ -f $1 ]; then
    # 主检查流程
    echo -e "${YELLOW}=== 检查文件 '$1' 状态 ===${NC}"

    # 方法1: 检查是否有进程以写入模式打开文件
    echo -e "\n${YELLOW}方法1: 检查文件是否以写入模式打开...${NC}"
    if is_file_writable $1; then
        WRITE_STATUS=0
    else
        WRITE_STATUS=1
    fi

# 方法2: 检查文件大小变化
    echo -e "\n${YELLOW}方法2: 检查文件大小变化...${NC}"
    if check_file_size_change $1; then
        WRITE_STATUS=0
    fi

    # 方法3: 检查文件修改时间变化
    echo -e "\n${YELLOW}方法3: 检查文件修改时间变化...${NC}"
    if check_mtime_change $1; then
        WRITE_STATUS=0
    fi

    # 方法4: 检查文件最后修改时间是否为昨天及以前
    echo -e "\n${YELLOW}方法4: 检查文件最后修改时间是否为昨天及以前...${NC}"
    if check_mtime_history $1; then
        HISTORY_STATUS=0
    else
        HISTORY_STATUS=1
    fi

    # 综合判断结果
    echo -e "\n${YELLOW}=== 综合判断结果 ===${NC}"
    if [ "$WRITE_STATUS" -eq 0 ]; then
        if [ "$HISTORY_STATUS" -eq 0 ]; then            
            #可以移动此文件
            echo -e "\n${YELLOW}=== 可以移动文件$1 ===${NC}"
            mv $1 $2
            return 0
        else
            #此文件不可移动
            echo -e "\n${YELLOW}=== 不可以移动文件$1 ===${NC}"
            return 1
        fi
    else
        #此文件不可移动
        echo -e "\n${YELLOW}=== 不可以移动文件$1 ===${NC}"
        return 2
    fi
fi
}

can_move_pwd() 
{
#if [ -d $2 ];then
#    if [ -d $1 ];then
#        for i in $(ls $1)
#        do
#            if [ -d $1/$i ]
#            then
#                mkdir $2/$i;
#                can_move_pwd $1/$i $2/$i;
#            else
#                can_move_pwd $1/$i $2;
#            fi
#        done
#    else
#        can_move_file $1 $2;
#    fi
#    return 0
#else
#    mkdir $2
#fi

# 检查目标路径是否存在，不存在则创建
if [ -d $2 ];then
    # 如果源路径是目录
    if [ -d $1 ];then
        # 遍历源目录中的所有内容
        for i in $(ls $1)
        do  
            # 如果当前项是子目录
            if [ -d $1/$i ];then
                # 在目标路径创建对应的子目录
                mkdir $2/$i;
                # 递归处理子目录
                can_move_pwd $1/$i $2/$i;
            else
                # 如果当前项是文件，则移动到目标目录
                can_move_file $1/$i $2;
            fi
        done
    else
        # 如果源路径是文件，直接移动到目标目录
        can_move_file $1 $2;
    fi  
    return 0
else
    # 如果目标目录不存在，则创建它
    mkdir $2
fi
}
# 检查命令行参数
check_arguments "$@"
# 验证源文件
validate_input_file "$1"
# 验证目标文件目录
prepare_output_dir "$2"
# 执行主函数
can_move_pwd "$@"

# 检查传输结果
if [ $? -eq 0 ]; then
    echo "执行成功!"
    exit 0
else
    echo "执行失败!"
    exit 1
fi

#sh can_move_pwd.sh /home/app/tongweb-ra/logs /home/app/Applicatio_Log/RA-8081
