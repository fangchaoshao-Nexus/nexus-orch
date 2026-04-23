#/bin/bash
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

# 版本更新：V2.0 (2025-07-03 01:45) - 创建
# 版本更新：V2.0 (2025-11-21 01:51) - 修复

cd ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/
rm -rf *.sql
cd  ${NexusOrchPwd}/tongji/$(date +%Y-%m-%d)/
rm -rf *.csv
rm -rf *.enc

#echo "SELECT * FROM licence_seal.APPLICREL;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-licence_seal-APPLICREL.sql
#echo "SELECT * FROM licence_seal.APPLICATIONINFO;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-licence_seal-APPLICATIONINFO.sql

#echo "SELECT * FROM ENCRYPTDBWZZ.app_system_config;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-ENCRYPTDBWZZ-app_system_config.sql

#0查询达梦数据库信息
#0_1查看数据库版本
echo "select  id_code;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_1.sql
#0_2数据库名称、创建时间等
echo "SELECT NAME AS "数据库名称", CREATE_TIME AS "创建时间", ARCH_MODE AS "归档模式 -- Y（开启）/N（关闭）" FROM V$DATABASE;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_2.sql
#0_3实例名、状态、启动时间等
echo "SELECT INSTANCE_NAME,STATUS$,START_TIME FROM V$INSTANCE;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_3.sql
#0_4查看用户表空间的关系
echo "SELECT USERNAME "用户名", USER_ID "用户ID", DEFAULT_TABLESPACE "默认表空间", TEMPORARY_TABLESPACE "临时表空间", ACCOUNT_STATUS "账户状态"， CREATED "创建时间" FROM DBA_USERS;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_4.sql
#0_5查询所有数据库用户的数量（需DBA权限）
echo "SELECT COUNT(*) AS "用户总数" FROM DBA_USERS;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_5.sql
#0_6查看所有用户名称并统计总数
echo "SELECT USERNAME FROM DBA_USERS;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_6.sql
#0_7查看所有表空间的基本信息（名称、类型、状态等）
echo "SELECT TABLESPACE_NAME AS "表空间名称",FILE_NAME AS "数据文件路径", BYTES/1024/1024 AS "大小MB" FROM DBA_DATA_FILES;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_7.sql
#0_8普通用户可查询自己能访问的表空间
echo "SELECT TABLESPACE_NAME, STATUS FROM USER_TABLESPACES;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-0_8.sql

#1统计-身份认证
#2024-08-09至今，企业身份认证统计：
#1_0系统代码SYS_CODE有几个：
echo "select SYS_CODE from LICENCE_AUTH.INTERFACE_LOG group by SYS_CODE;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_0.sql
#1_1总业务量：
echo "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_1.sql
#1_2企业数：
echo "SELECT COUNT(distinct(access_card_num)) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_2.sql
#七日内企业身份认证统计（不包括今天）：
#1_3总业务量：
echo "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= 'date -d \"7 days ago\" +%Y%m%d' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g" |sed "s/date -d \"7 days ago\" +%Y%m%d/$(date -d "7 days ago" +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_3.sql
#1_4企业数：
echo "SELECT COUNT(distinct(access_card_num)) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= 'date -d \"7 days ago\" +%Y%m%d' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g" |sed "s/date -d \"7 days ago\" +%Y%m%d/$(date -d "7 days ago" +%Y%m%d)/g" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_4.sql

#山东省公共资源交易市场主体通识系统 SAIC_YWXT_370002 SAIC_DZQZ_370003 SAIC_YWXT_370005 SAIC_DZTB_370004
#1_5总业务量：
echo "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE in('SAIC_YWXT_370002','SAIC_YWXT_370005','SAIC_DZQZ_370003');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_5.sql
#1_6企业数：
echo "SELECT COUNT(distinct(access_card_num)) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE in('SAIC_YWXT_370002','SAIC_YWXT_370005','SAIC_DZQZ_370003');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_6.sql

#山东省公共资源交易平台 SAIC_YWXT_370084
#1_7总业务量：
echo "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE in('SAIC_YWXT_370084');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_7.sql
#1_8企业数：
echo "SELECT COUNT(distinct(access_card_num)) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE in('SAIC_YWXT_370084');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_8.sql

#山东省公共资源交易通用平台系统 SAIC_TYPT_370084 SAIC_TYPTQC_370084  SAIC_TYPTJJM_370084 
#1_9总业务量：
echo "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE in ('SAIC_TYPT_370084','SAIC_TYPTQC_370084','SAIC_TYPTJJM_370084');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_9.sql
#1_10企业数：
echo "SELECT COUNT(distinct(access_card_num)) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE in('SAIC_TYPT_370084','SAIC_TYPTQC_370084','SAIC_TYPTJJM_370084');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_10.sql
#1_11日期-业务数
echo "SELECT SUBSTRING(ID,1,8), COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000') GROUP BY SUBSTRING(ID,1,8) order by SUBSTRING(ID,1,8) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-1_11.sql

#2身份认证
#2_1日期-统一社会信用代码-公司名-系统名称
echo "SELECT distinct SUBSTRING(id,1,8), access_card_num, access_name,case SYS_CODE when 'SAIC_YWXT_370002' then '山东省公共资源交易市场主体通识系统' when 'SAIC_YWXT_370005' then '山东省公共资源交易市场主体通识系统' when 'SAIC_DZQZ_370003' then '山东省公共资源交易市场主体通识系统' when 'SAIC_TYPTJJM_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPTQC_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPT_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_YWXT_370084' then '山东省公共资源交易平台' when 'SAIC_DZTB_370004' then '山东主体通识-电子招投标印章服务' end FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='loginAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000') group by SUBSTRING(id,1,8), access_card_num, access_name,SYS_CODE order by SUBSTRING(id,1,8) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-2_1.sql

#3统计-电子签名
echo "SELECT SYS_CODE,COUNT(1) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='signAuth' and access_name NOT LIKE '%测试%' group by SYS_CODE;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-3_0.sql
#2024-08-09至今，电子签名统计：
#3_1总业务量：
echo "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='signAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-3_1.sql
#3_2企业数：
echo "SELECT COUNT(distinct(access_card_num)) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='signAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000');" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-3_2.sql
#3_3日期-业务数
echo "SELECT SUBSTRING(ID,1,8), COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='signAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000') GROUP BY SUBSTRING(ID,1,8) order by SUBSTRING(ID,1,8) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-3_3.sql

#4电子签名
#4_1日期-统一社会信用代码-公司名-系统名称
echo "SELECT SUBSTRING(id,1,8), access_card_num, access_name,case SYS_CODE when 'SAIC_YWXT_370002' then '山东省公共资源交易市场主体通识系统' when 'SAIC_YWXT_370005' then '山东省公共资源交易市场主体通识系统' when 'SAIC_DZQZ_370003' then '山东省公共资源交易市场主体通识系统' when 'SAIC_TYPTJJM_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPTQC_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPT_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_YWXT_370084' then '山东省公共资源交易平台' when 'SAIC_DZTB_370004' then '山东主体通识-电子招投标印章服务' end FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='signAuth' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000') group by SUBSTRING(id,1,8), access_card_num, access_name,SYS_CODE order by SUBSTRING(id,1,8) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-4_1.sql

#5统计-签名验签
#2024-08-09至今，签名验签统计：
#5_1总业务量：
echo "SELECT COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='businessLicenceVerifySign' and access_name NOT LIKE '%测试%';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-5_1.sql
#5_2企业数：
echo "SELECT COUNT(distinct(access_card_num)) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='businessLicenceVerifySign' and access_name NOT LIKE '%测试%';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-5_2.sql
#5_3日期-业务数
echo "SELECT SUBSTRING(ID,1,8), COUNT(*) FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='businessLicenceVerifySign' and access_name NOT LIKE '%测试%' GROUP BY SUBSTRING(ID,1,8) order by SUBSTRING(ID,1,8) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-5_3.sql

#6签名验签
#6_1日期-统一社会信用代码-公司名-系统名称
echo "SELECT SUBSTRING(id,1,8), access_card_num, access_name,case SYS_CODE when 'SAIC_YWXT_370002' then '山东省公共资源交易市场主体通识系统' when 'SAIC_YWXT_370005' then '山东省公共资源交易市场主体通识系统' when 'SAIC_DZQZ_370003' then '山东省公共资源交易市场主体通识系统' when 'SAIC_TYPTJJM_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPTQC_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPT_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_YWXT_370084' then '山东省公共资源交易平台' when 'SAIC_DZTB_370004' then '山东主体通识-电子招投标印章服务' end FROM LICENCE_AUTH.INTERFACE_LOG WHERE id >= '2024-08-09' and id < 'date +%Y%m%d' and interface_name='businessLicenceVerifySign' and access_name NOT LIKE '%测试%' and SYS_CODE not in('SAIC_AUTHEN_370000') group by SUBSTRING(id,1,8), access_card_num, access_name,SYS_CODE order by SUBSTRING(id,1,8) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-6_1.sql

#7统计-印章客户端扫码登录
#7_0系统代码syscode有几个：
echo "select syscode from licence_seal.SEAL_CLIENT_ENTINFO group by syscode;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_0.sql
#2024-08-09至今，客户端扫码登录统计：
#7_1总业务量：
echo "select count(uniscid) from licence_seal.SEAL_LOGIN_REC where substring(crltime,1,10)>=date_format('2024-08-09','%Y-%m-%d') and substring(crltime,1,10)<date_format('date +%Y%m%d','%Y-%m-%d') and entname not like '%测试%' order by substring(crltime,1,10) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_1.sql
#7_2企业数：
echo "select count(distinct uniscid) from licence_seal.SEAL_LOGIN_REC where substring(crltime,1,10)>=date_format('2024-08-09','%Y-%m-%d') and substring(crltime,1,10)<date_format('date +%Y%m%d','%Y-%m-%d') and entname not like '%测试%' order by substring(crltime,1,10) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_2.sql

#山东省公共资源交易市场主体通识系统  SAIC_YWXT_370002 SAIC_DZQZ_370003 SAIC_YWXT_370005 SAIC_DZTB_370004
#7_3总业务量：
echo "select count(uniscid) from licence_seal.SEAL_CLIENT_ENTINFO where businesstype='A01' and entname not like '%测试%' and date_format(sealtime, '%Y%m%d')>='2024-08-09' and sealtime<'date +%Y%m%d' and uniscid not like 'ZZ%' and syscode='SAIC_YWXT_370002';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_3.sql
#7_4企业数：
echo "select count(distinct uniscid) from licence_seal.SEAL_CLIENT_ENTINFO where businesstype='A01' and entname not like '%测试%' and date_format(sealtime, '%Y%m%d')>='2024-08-09' and sealtime<'date +%Y%m%d' and uniscid not like 'ZZ%' and syscode='SAIC_YWXT_370002';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_4.sql

##山东省公共资源交易平台 SAIC_YWXT_370084
#7_5总业务量：
echo "select count(uniscid) from licence_seal.SEAL_CLIENT_ENTINFO where businesstype='A01' and entname not like '%测试%' and date_format(sealtime, '%Y%m%d')>='2024-08-09' and sealtime<'date +%Y%m%d' and uniscid not like 'ZZ%' and syscode='SAIC_YWXT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_5.sql
#7_6企业数：
echo "select count(distinct uniscid) from licence_seal.SEAL_CLIENT_ENTINFO where businesstype='A01' and entname not like '%测试%' and date_format(sealtime, '%Y%m%d')>='2024-08-09' and sealtime<'date +%Y%m%d' and uniscid not like 'ZZ%' and syscode='SAIC_YWXT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_6.sql

##山东省公共资源交易通用平台系统 SAIC_TYPT_370084 SAIC_TYPTQC_370084  SAIC_TYPTJJM_370084
#7_7总业务量：
echo "select count(uniscid) from licence_seal.SEAL_CLIENT_ENTINFO where businesstype='A01' and entname not like '%测试%' and date_format(sealtime, '%Y%m%d')>='2024-08-09' and sealtime<'date +%Y%m%d' and uniscid not like 'ZZ%' and syscode='SAIC_TYPT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_7.sql
#7_8企业数：
echo "select count(distinct uniscid) from licence_seal.SEAL_CLIENT_ENTINFO where businesstype='A01' and entname not like '%测试%' and date_format(sealtime, '%Y%m%d')>='2024-08-09' and sealtime<'date +%Y%m%d' and uniscid not like 'ZZ%' and syscode='SAIC_TYPT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_8.sql

#7_9日期-业务数
echo "select substring(crltime,1,10),count(uniscid) from licence_seal.SEAL_LOGIN_REC where substring(crltime,1,10)>=date_format('2024-08-09','%Y-%m-%d') and substring(crltime,1,10)<date_format('date +%Y%m%d','%Y-%m-%d') and entname not like '%测试%' group by substring(crltime,1,10) order by substring(crltime,1,10) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-7_9.sql

#8扫码登录列表
#8_1日期-统一社会信用代码-公司名
echo "select distinct substring(crltime,1,10),uniscid,entname from licence_seal.SEAL_LOGIN_REC where substring(crltime,1,10)>=date_format('2024-08-09','%Y-%m-%d') and substring(crltime,1,10)<date_format('date +%Y%m%d','%Y-%m-%d') and entname not like '%测试%' order by substring(crltime,1,10) desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-8_1.sql

#9统计-客户端签章（投标人签章）
#2024-08-09至今，客户端签章统计：//以下查询结果已去重
#9_1总业务量：
echo "select count(distinct a.token)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%'  and a.signvalue is not null;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_1.sql
#9_2企业数：
echo "select count(distinct a.uniscid)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%' and a.signvalue is not null;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/dggzydzzz-_2.sql
#9_3异地企业客户端签章统计：
echo "select count(distinct a.uniscid)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%' and substring(a.token,14,2)='12' and a.signvalue is not null;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_3.sql
#9_4本地企业客户端签章统计：
echo "select count(distinct a.uniscid)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%' and substring(a.token,14,2)='32' and a.signvalue is not null;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_4.sql
#9_5非市场主体客户端签章统计：
echo "select count(distinct a.uniscid)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%' and substring(a.token,14,2)='33' and a.signvalue is not null;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_5.sql

#山东省公共资源交易市场主体通识系统  SAIC_YWXT_370002 SAIC_DZQZ_370003 SAIC_YWXT_370005 SAIC_DZTB_370004
#9_6总业务量：
echo "select count(distinct a.token)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%'  and a.signvalue is not null  and b.syscode='SAIC_YWXT_370002';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_6.sql
#9_7企业数：
echo "select count(distinct a.uniscid)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%'  and a.signvalue is not null  and b.syscode='SAIC_YWXT_370002';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_7.sql

#山东省公共资源交易平台 SAIC_YWXT_370084
#9_8总业务量：
echo "select count(distinct a.token)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%'  and a.signvalue is not null  and b.syscode='SAIC_YWXT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_8.sql
#9_9企业数：
echo "select count(distinct a.uniscid)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%'  and a.signvalue is not null  and b.syscode='SAIC_YWXT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_9.sql

#山东省公共资源交易通用平台系统 SAIC_TYPT_370084 SAIC_TYPTQC_370084  SAIC_TYPTJJM_370084
#9_10总业务量：
echo "select count(distinct a.token)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%'  and a.signvalue is not null  and b.syscode='SAIC_TYPT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_10.sql
#9_11企业数：
echo "select count(distinct a.uniscid)  from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b ON a.uniscid=b.uniscid where b.entname not like '%测试%' and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%'  and a.signvalue is not null  and b.syscode='SAIC_TYPT_370084';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_11.sql


#9_12日期-业务数
echo "select date_format(a.sealtime, '%Y%m%d'),count(distinct a.token) from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b on a.uniscid=b.uniscid where date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and b.businesstype='A01' and b.entname not like '%测试%' and a.signvalue is not null group by date_format(a.sealtime, '%Y%m%d') order by date_format(a.sealtime, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-9_12.sql

#10客户端签章（投标人签章）
#10_1日期-统一社会信用代码-公司名-系统名称
echo "select distinct date_format(a.sealtime, '%Y%m%d'),b.uniscid,b.entname,case b.syscode when 'SAIC_YWXT_370002' then '山东省公共资源交易市场主体通识系统' when 'SAIC_YWXT_370005' then '山东省公共资源交易市场主体通识系统' when 'SAIC_DZQZ_370003' then '山东省公共资源交易市场主体通识系统' when 'SAIC_TYPTJJM_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPTQC_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_TYPT_370084' then '山东省公共资源交易通用平台系统' when 'SAIC_YWXT_370084' then '山东省公共资源交易平台' when 'SAIC_DZTB_370004' then '山东主体通识-电子招投标印章服务' end from licence_seal.SEAL_CLIENT_SIGNINFO a left join licence_seal.SEAL_CLIENT_ENTINFO b on a.uniscid=b.uniscid where  date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and a.uniscid not like 'ZZ%' and b.entname not like '%测试%'  AND a.signvalue IS NOT NULL  order by date_format(a.sealtime, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-10_1.sql

#11统计-服务端签章（采购人签章） (2)
#2022-04-29至今，服务端签章统计：//以下查询结果已去重
#11_1总业务量：
echo "select count(distinct b.busscode) from licence_seal.SEAL_TYPE_INFO a,licence_seal.SEAL_ENT_INFO b  where a.sealentinfo_id=b.id and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and a.sealState='1' and b.entname not like '%测试%' ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-11_1.sql
#11_2企业数：
echo "select count(distinct b.uniscid) from licence_seal.SEAL_TYPE_INFO a,licence_seal.SEAL_ENT_INFO b  where a.sealentinfo_id=b.id and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and a.sealState='1' and b.entname not like '%测试%';" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-11_2.sql
#11_3异地企业服务端签章统计：
echo "select count(distinct b.uniscid) from licence_seal.SEAL_TYPE_INFO a,licence_seal.SEAL_ENT_INFO b  where a.sealentinfo_id=b.id and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and a.sealState='1' and b.entname not like '%测试%'  and substring(a.qrtoken,14,2)='12' ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-11_3.sql
#11_4本地企业服务端签章统计：
echo "select count(distinct b.uniscid) as busscode from licence_seal.SEAL_TYPE_INFO a,licence_seal.SEAL_ENT_INFO b  where a.sealentinfo_id=b.id and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and a.sealState='1' and b.entname not like '%测试%'  and substring(a.qrtoken,14,2)='32' ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-11_4.sql
#11_5非市场主体服务端签章统计：
echo "select count(distinct b.uniscid) as busscode from licence_seal.SEAL_TYPE_INFO a,licence_seal.SEAL_ENT_INFO b  where a.sealentinfo_id=b.id and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and a.sealState='1' and b.entname not like '%测试%'  and substring(a.qrtoken,14,2)='33' ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-11_5.sql
#11_6日期-业务数
echo "select date_format(a.sealtime, '%Y%m%d'),count(distinct b.busscode) from licence_seal.SEAL_TYPE_INFO a,licence_seal.SEAL_ENT_INFO b  where a.sealentinfo_id=b.id and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and a.sealState='1' and b.entname not like '%测试%' group by date_format(a.sealtime, '%Y%m%d') order by date_format(a.sealtime, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-11_6.sql

#12服务端签章（采购人签章） (2)
#12_1日期-统一社会信用代码-公司名
echo "select date_format(a.sealtime, '%Y%m%d'),b.uniscid,b.entname from licence_seal.SEAL_TYPE_INFO a,licence_seal.SEAL_ENT_INFO b  where a.sealentinfo_id=b.id and date_format(a.sealtime, '%Y%m%d')>='2024-08-09' and a.sealtime<'date +%Y%m%d' and b.uniscid not like 'ZZ%' and a.sealState='1' and b.entname not like '%测试%' order by date_format(a.sealtime, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-12_1.sql

#13统计-加密业务
#13_0系统名称systemname有几个：
echo "select c.systemname,d.systemname from encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d group by c.systemname,d.systemname;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_0.sql

#2024-08-09至今，加密统计：
#13_1企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0')  ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_1.sql
#13_2已加密成功数：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0')  group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_2.sql

#山东省公共资源交易市场主体通识系统 SAIC_YWXT_370002 SAIC_DZQZ_370003 SAIC_YWXT_370005 SAIC_DZTB_370004
#13_3企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0') and c.systemname in('山东省公共资源交易市场主体通识系统') ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_3.sql
#13_4总业务量：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0') and c.systemname in('山东省公共资源交易市场主体通识系统') group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_4.sql

#山东省公共资源交易平台 SAIC_YWXT_370084
#13_5企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0') and c.systemname in('山东省公共资源交易平台') ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_5.sql
#13_6总业务量：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0') and c.systemname in('山东省公共资源交易平台') group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_6.sql

#山东省公共资源交易通用平台系统 SAIC_TYPT_370084 SAIC_TYPTQC_370084  SAIC_TYPTJJM_370084
#13_7企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0') and c.systemname in('山东省公共资源交易通用平台系统') ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_7.sql
#13_8总业务量：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0') and c.systemname in('山东省公共资源交易通用平台系统') group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_8.sql

#13_9日期-业务数 
echo "SELECT left(d.APPOPERTIME,8),count(c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.APPOPERTIME<'date +%Y%m%d' AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('0') group by left(d.APPOPERTIME,8) ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-13_9.sql

#14加密业务
#14_1日期-统一社会信用代码-公司名 
echo "SELECT distinct left(d.APPOPERTIME,8),c.COMPANYCODE,c.COMPANYNAME,c.systemname FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09'  and d.APPOPERTIME<'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100') and d.result='0' ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-14_1.sql

#15统计-解密业务
#2024-08-09至今，解密统计：
#15_1企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02')  ORDER BY left(d.APPOPERTIME,8)  DESC;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_1.sql
#15_2已扫码解密成功：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) as code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09'  and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02')  group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_2.sql

#15_3山东省公共资源交易市场主体通识系统 SAIC_YWXT_370002 SAIC_DZQZ_370003 SAIC_YWXT_370005 SAIC_DZTB_370004 解密企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02') and c.systemname in('山东省公共资源交易市场主体通识系统') ORDER BY left(d.APPOPERTIME,8)  DESC;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_3.sql
#15_4山东省公共资源交易市场主体通识系统 SAIC_YWXT_370002 SAIC_DZQZ_370003 SAIC_YWXT_370005 SAIC_DZTB_370004 解密总数：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) as code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09'  and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02') and c.systemname in('山东省公共资源交易市场主体通识系统') group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_4.sql

#15_5山东省公共资源交易平台 SAIC_YWXT_370084 企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02') and c.systemname in('山东省公共资源交易平台') ORDER BY left(d.APPOPERTIME,8)  DESC;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_5.sql
#15_6山东省公共资源交易平台 SAIC_YWXT_370084 解密总数：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) as code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09'  and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02') and c.systemname in('山东省公共资源交易平台') group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_6.sql

#15_7山东省公共资源交易通用平台系统 SAIC_TYPT_370084 SAIC_TYPTQC_370084  SAIC_TYPTJJM_370084 企业数：
echo "SELECT count(distinct c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02') and c.systemname in('山东省公共资源交易通用平台系统') ORDER BY left(d.APPOPERTIME,8)  DESC;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_7.sql
#15_8山东省公共资源交易通用平台系统 SAIC_TYPT_370084 SAIC_TYPTQC_370084  SAIC_TYPTJJM_370084 解密总数：
echo "select sum(code) from (SELECT count(c.COMPANYCODE) as code FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09'  and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02') and c.systemname in('山东省公共资源交易通用平台系统') group by left(d.APPOPERTIME,8)) t;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_8.sql

#15_9日期-业务数
echo "SELECT left(d.APPOPERTIME,8),count(c.COMPANYCODE) FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100')  and d.result in ('02') group by left(d.APPOPERTIME,8) ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-15_9.sql

#16解密业务
#16_1日期-统一社会信用代码-公司名-系统名称
echo "SELECT distinct left(d.APPOPERTIME,8),c.COMPANYCODE,c.COMPANYNAME,c.systemname FROM encryptdbwzz.enc_tender_info c,encryptdbwzz.enc_tender_info_child d WHERE d.ENCTENDERID = c.id AND d.BUSSTYPE IN ('3301','3302','33A2') and c.COMPANYNAME not like '%测试%' AND d.APPOPERTIME >= '2024-08-09' and d.appopertime < 'date +%Y%m%d'  AND d.APPTYPE IN ('ZSDK_100','ZSERVER_100') and d.result='02' ORDER BY left(d.APPOPERTIME,8)  DESC ;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-16_1.sql

#17统计-非市场主体身份认证 
#2024-08-09至今，非市场主体身份认证统计：
#17_1总业务量：
#17_2身份认证：
echo "SELECT count(companycode) FROM authenticationztb.business_info WHERE COMPANYNAME !='' AND COMPANYNAME NOT LIKE '%测试%'  AND OPERTIME>='2024-08-09' and OPERTIME<'date +%Y%m%d' order by date_format(OPERTIME, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-17_2.sql
#17_3企业数：
echo "SELECT count(distinct companycode) FROM authenticationztb.business_info WHERE COMPANYNAME !='' AND COMPANYNAME NOT LIKE '%测试%'  AND OPERTIME>='2024-08-09' and OPERTIME<'date +%Y%m%d' order by date_format(OPERTIME, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-17_3.sql
#17_4日期-业务数
echo "SELECT date_format(OPERTIME, '%Y%m%d'),count(*) FROM authenticationztb.business_info WHERE COMPANYNAME !='' AND COMPANYNAME NOT LIKE '%测试%'  AND OPERTIME>'2024-08-09' and opertime<'date +%Y%m%d' group BY date_format(OPERTIME, '%Y%m%d') order by date_format(OPERTIME, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-17_4.sql

#18非市场主体身份认证 
#18_1日期-#-#
echo "SELECT  date_format(OPERTIME, '%Y%m%d'),COMPANYCODE,COMPANYNAME FROM authenticationztb.business_info WHERE COMPANYNAME !='' AND COMPANYNAME NOT LIKE '%测试%'  AND OPERTIME>='2024-08-09' and opertime<'date +%Y%m%d' group BY COMPANYNAME,COMPANYCODE,date_format(OPERTIME, '%Y%m%d') order by date_format(OPERTIME, '%Y%m%d') desc;" | sed "s/date +%Y%m%d/$(date +%Y%m%d)/g"  > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdggzydzzz-18_1.sql

#省市场监督管局
#21. 清空并重新插入省级登记机关信息
echo "TRUNCATE TABLE DISHI_STATS.mid_djjg;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_21_1.sql
echo "INSERT INTO DISHI_STATS.mid_djjg SELECT licence_42, county_name, dishi FROM LICENCE_APP.TEMP_SHANDONG_DJJG_1;COMMIT;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_21_2.sql

#22. 清空并重新插入登录日志
echo "TRUNCATE TABLE DISHI_STATS.mid_login_log;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_22_1.sql
echo "INSERT INTO DISHI_STATS.mid_login_log SELECT licence_13, licence_17, log_date, syscode, sys_auth_code FROM licence_auth.licence_login_log WHERE licence_13 IS NOT NULL AND log_date < TRUNC(SYSDATE, 'dd');COMMIT;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_22_2.sql

#23. 清空并重新插入认证日志
echo "TRUNCATE TABLE DISHI_STATS.mid_auth_log;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_23_1.sql
echo "INSERT INTO DISHI_STATS.mid_auth_log SELECT licence_13,licence_17,qr_id,log_date,syscode,sys_auth_code FROM licence_auth.licence_auth_log WHERE licence_13 IS NOT NULL AND log_date < TRUNC(SYSDATE, 'dd');COMMIT;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_23_2.sql

#24. 清空并重新插入签名日志
echo "TRUNCATE TABLE DISHI_STATS.mid_sign_log;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_24_1.sql
echo "INSERT INTO DISHI_STATS.mid_sign_log SELECT licence_13,licence_17,log_date,syscode, sys_auth_code FROM licence_auth.licence_sign_log WHERE licence_13 IS NOT NULL AND log_date < TRUNC(SYSDATE, 'dd');COMMIT;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_24_2.sql

#25. 清空并重新插入total表
echo "TRUNCATE TABLE DISHI_STATS.mid_total;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_25_1.sql
echo "INSERT INTO DISHI_STATS.mid_total SELECT licence_13 FROM dishi_stats.total;COMMIT;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_25_2.sql

#26. 清空并重新插入手机信息
echo "TRUNCATE TABLE DISHI_STATS.mid_phone_info;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_26_1.sql
echo "INSERT INTO DISHI_STATS.mid_phone_info SELECT djjg, licence_13, licence_17, licence_18, clrq, HZRQ, state, licence_type FROM licence_app.phone_info WHERE state = '0' AND TO_DATE(HZRQ, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg);COMMIT;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_26_2.sql

#27. 清空并重新插入有效认证信息
echo "TRUNCATE TABLE DISHI_STATS.mid_effective_all;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_27_1.sql
echo "INSERT INTO DISHI_STATS.mid_effective_all SELECT licence_13, licence_17, sign_time FROM licence_auth.effective_all WHERE (sign_time < TRUNC(SYSDATE, 'dd') OR sign_time IS NULL);COMMIT;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_27_2.sql

#31.按登记机关分组统计新设立企业电子营业执照生成户数
echo "SELECT djjg,COUNT(DISTINCT licence_13) FROM DISHI_STATS.mid_phone_info WHERE licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND TO_DATE(clrq, 'yyyymmdd') >= TRUNC(SYSDATE, 'YEAR') AND TO_DATE(clrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg WHERE dishi = '烟台市') GROUP BY djjg ORDER BY djjg;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_31_1.sql

#32.按登记机关分组统计新设立企业电子营业执照下载户数
echo "SELECT a.djjg,COUNT(DISTINCT a.licence_13) FROM DISHI_STATS.mid_phone_info a INNER JOIN DISHI_STATS.mid_effective_all b ON a.licence_13 = b.licence_13 WHERE a.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND TO_DATE(a.clrq, 'yyyymmdd') >= TRUNC(SYSDATE, 'YEAR') AND TO_DATE(a.clrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND a.djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg WHERE dishi = '烟台市') GROUP BY a.djjg ORDER BY a.djjg;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_32_1.sql

#33.某地市新设立企业电子营业执照下载名单（根据licence_13去重，同一个licence_13，取sign_time最大值的放>入max_sign_time）
echo "SELECT a.licence_13,a.licence_18,a.djjg,MAX(b.sign_time) AS max_sign_time,a.clrq FROM DISHI_STATS.mid_phone_info a INNER JOIN DISHI_STATS.mid_effective_all b ON a.licence_13 = b.licence_13 WHERE a.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND TO_DATE(a.clrq, 'yyyymmdd') >= TRUNC(SYSDATE, 'YEAR') AND TO_DATE(a.clrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND a.djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg WHERE dishi = '烟台市') GROUP BY a.licence_13, a.licence_18, a.djjg, a.clrq ORDER BY a.djjg, a.licence_13;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_33_1.sql

#34.某地市新设立企业电子营业执照未下载名单
echo "SELECT a.licence_13,a.licence_18,a.djjg,a.clrq FROM DISHI_STATS.mid_phone_info a INNER JOIN DISHI_STATS.mid_djjg d ON a.djjg = d.licence_42 AND d.dishi = '烟台市' WHERE a.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND a.clrq >= TO_CHAR(TRUNC(SYSDATE, 'YEAR'), 'YYYYMMDD') AND a.clrq < TO_CHAR(SYSDATE, 'YYYYMMDD') AND NOT EXISTS (SELECT 1 FROM DISHI_STATS.mid_effective_all b WHERE b.licence_13 = a.licence_13) ORDER BY a.djjg, a.licence_13;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_34_1.sql

#35.某地市新设立企业电子营业执照未启用名单
echo "SELECT a.licence_13,a.licence_18,a.djjg,a.clrq FROM DISHI_STATS.mid_phone_info a INNER JOIN DISHI_STATS.mid_djjg b ON a.djjg = b.licence_42 AND b.dishi = '滨州市' WHERE AND a.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND NOT EXISTS (SELECT 1 FROM DISHI_STATS.valid_credit_code_over1 c WHERE c.licence_13 = a.licence_13) ORDER BY a.djjg, a.licence_13;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_35_1.sql

#41.按登记机关分组统计存续企业电子营业执照生成户数
echo "SELECT djjg,COUNT(DISTINCT licence_13) FROM DISHI_STATS.mid_phone_info WHERE licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND TO_DATE(hzrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg WHERE dishi = '烟台市') GROUP BY djjg ORDER BY djjg;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_41_1.sql

#42.按登记机关分组统计存续企业电子营业执照下载户数
echo "SELECT a.djjg,COUNT(DISTINCT a.licence_13) FROM DISHI_STATS.mid_phone_info a INNER JOIN DISHI_STATS.mid_effective_all b ON a.licence_13 = b.licence_13 WHERE a.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND TO_DATE(a.hzrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND a.djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg WHERE dishi = '烟台市') GROUP BY a.djjg ORDER BY a.djjg;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_42_1.sql

#43.某地市存续企业电子营业执照下载名单（根据licence_13去重，同一个licence_13，取sign_time最大值的放入max_sign_time）
echo "SELECT a.licence_13,a.licence_18,a.djjg,MAX(b.sign_time) AS max_sign_time, a.clrq FROM DISHI_STATS.mid_phone_info a INNER JOIN DISHI_STATS.mid_effective_all b ON a.licence_13 = b.licence_13 WHERE a.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND TO_DATE(a.hzrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND a.djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg WHERE dishi = '烟台市') GROUP BY a.licence_13, a.licence_18, a.djjg, a.clrq ORDER BY a.djjg, a.licence_13;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_43_1.sql

#44.某地市存续企业电子营业执照未下载名单
echo "SELECT a.licence_13,a.licence_18,a.djjg,a.clrq FROM DISHI_STATS.mid_phone_info a LEFT JOIN DISHI_STATS.mid_effective_all b ON a.licence_13 = b.licence_13 WHERE a.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22') AND TO_DATE(a.hzrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND a.djjg IN (SELECT licence_42 FROM DISHI_STATS.mid_djjg WHERE dishi = '烟台市') AND b.licence_13 IS NULL ORDER BY a.djjg, a.licence_13;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_44_1.sql

#51.某地市各系统扫码登陆户数
echo "select a.sys_auth_code,a.sysname,b.count from (select sys_auth_code, sysname, syscode from QUERYSTATS.APPLY_SYSTEM_CONFIG where syscity = '枣庄市') a left join (select syscode,sys_auth_code,count(distinct licence_13) as count from DISHI_STATS.mid_login_log group by syscode, sys_auth_code) b on b.syscode like concat('%', a.syscode) and a.sys_auth_code = b.sys_auth_code order by a.sys_auth_code, a.sysname;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_51_1.sql

#52.某地市各系统出示执照户数
echo "select a.sys_auth_code,a.sysname,b.count from (select sys_auth_code, sysname, syscode from QUERYSTATS.APPLY_SYSTEM_CONFIG where syscity = '枣庄市') a left join (select syscode,sys_auth_code,count(distinct licence_13) as count from DISHI_STATS.mid_auth_log group by syscode, sys_auth_code) b on b.syscode like concat('%', a.syscode) and a.sys_auth_code = b.sys_auth_code order by a.sys_auth_code, a.sysname;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_52_1.sql

#53.某地市各系统电子签名户数
echo "select a.sys_auth_code,a.sysname,b.count from (select sys_auth_code, sysname, syscode from QUERYSTATS.APPLY_SYSTEM_CONFIG where syscity = '枣庄市') a left join (select syscode,sys_auth_code,count(distinct licence_13) as count from DISHI_STATS.mid_sign_log group by syscode, sys_auth_code) b on b.syscode like concat('%', a.syscode) and a.sys_auth_code = b.sys_auth_code order by a.sys_auth_code, a.sysname;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_53_1.sql

#54.某地市各系统扫码登陆次数
echo "select a.sys_auth_code,a.sysname,b.count from (select sys_auth_code, sysname, syscode, id from QUERYSTATS.APPLY_SYSTEM_CONFIG where syscity = '枣庄市' order by id asc) a left join (select syscode,sys_auth_code,count(1) as count from DISHI_STATS.mid_login_log where log_date < TRUNC(SYSDATE, 'dd') and syscode is not null and sys_auth_code is not null group by syscode, sys_auth_code) b on b.syscode like concat('%', a.syscode) and a.sys_auth_code = b.sys_auth_code order by a.sys_auth_code, a.sysname;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_54_1.sql

#55.某地市各系统出示执照次数
echo "select a.sys_auth_code,a.sysname,b.count from (select sys_auth_code, sysname, syscode, id from QUERYSTATS.APPLY_SYSTEM_CONFIG where syscity = '枣庄市' order by id asc) a left join (select syscode,sys_auth_code,count(1) as count from (select distinct licence_13 || licence_17 || qr_id,syscode,sys_auth_code from DISHI_STATS.mid_auth_log where log_date < TRUNC(SYSDATE, 'dd') and syscode is not null and sys_auth_code is not null) group by syscode, sys_auth_code) b on b.syscode like concat('%', a.syscode) and a.sys_auth_code = b.sys_auth_code order by a.sys_auth_code, a.sysname;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_55_1.sql

#56.某地市各系统电子签名次数
echo "select a.sys_auth_code,a.sysname,b.count from (select sys_auth_code, sysname, syscode, id from QUERYSTATS.APPLY_SYSTEM_CONFIG where syscity = '枣庄市' order by id asc) a left join (select syscode,sys_auth_code,count(1) as count from DISHI_STATS.mid_sign_log where log_date < TRUNC(SYSDATE, 'dd') and syscode is not null and sys_auth_code is not null group by syscode, sys_auth_code) b on b.syscode like concat('%', a.syscode) and a.sys_auth_code = b.sys_auth_code order by a.sys_auth_code, a.sysname;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_56_1.sql

#61.按地市统计今年新设立企业生成、下载户数、下载率和全省排名
echo "WITH new_enterprise_this_year AS (SELECT DISTINCT mp.licence_13,md.dishi FROM DISHI_STATS.mid_phone_info mp JOIN DISHI_STATS.mid_djjg md ON mp.djjg = md.licence_42 WHERE mp.state = '0' AND TO_DATE(mp.clrq, 'yyyymmdd') >=TRUNC(SYSDATE, 'YEAR') AND TO_DATE(mp.clrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND mp.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22')),generate_data AS (SELECT dishi,COUNT(DISTINCT licence_13) AS generate_households FROM new_enterprise_this_year GROUP BY dishi),download_data AS (SELECT net.dishi,COUNT(DISTINCT net.licence_13) AS download_households FROM new_enterprise_this_year net JOIN DISHI_STATS.mid_effective_all mea ON net.licence_13 = mea.licence_13 WHERE (mea.sign_time < TRUNC(SYSDATE, 'dd') OR mea.sign_time IS NULL) GROUP BY net.dishi) SELECT g.dishi,g.generate_households,NVL(d.download_households, 0) AS download_households,CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END AS download_rate,RANK() OVER (ORDER BY CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END DESC) AS province_rank FROM generate_data g LEFT JOIN download_data d ON g.dishi = d.dishi ORDER BY province_rank, g.dishi;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_61_1.sql

#62.按地市统计存续企业生成、下载户数、下载率省排名
echo "WITH existing_enterprise AS (SELECT DISTINCT mp.licence_13, md.dishi FROM DISHI_STATS.mid_phone_info mp JOIN DISHI_STATS.mid_djjg md ON mp.djjg = md.licence_42 WHERE mp.state = '0' AND TO_DATE(mp.clrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd') AND mp.licence_type IN ('1','2','3','4','5','7','9','10','11','12','13','14','19','20','21','22')),generate_data AS ( SELECT dishi,COUNT(DISTINCT licence_13) AS generate_households FROM existing_enterprise GROUP BY dishi),download_data AS (SELECT ee.dishi,COUNT(DISTINCT ee.licence_13) AS download_households FROM existing_enterprise ee JOIN DISHI_STATS.mid_effective_all mea ON ee.licence_13 = mea.licence_13 WHERE (mea.sign_time < TRUNC(SYSDATE, 'dd') OR mea.sign_time IS NULL) GROUP BY ee.dishi) SELECT g.dishi,g.generate_households, NVL(d.download_households, 0) AS download_households, CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END AS download_rate, RANK() OVER (ORDER BY CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END DESC) AS province_rank FROM generate_data g LEFT JOIN download_data d ON g.dishi = d.dishi ORDER BY province_rank, g.dishi;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_62_1.sql

#63.按地市统计今年新设立经营主体生成、下载户数、下载率全省排名
echo "WITH new_entity_this_year AS (SELECT DISTINCT mp.licence_13, md.dishi FROM DISHI_STATS.mid_phone_info mp JOIN DISHI_STATS.mid_djjg md ON mp.djjg = md.licence_42 WHERE mp.state = '0' AND TO_DATE(mp.clrq, 'yyyymmdd') >=TRUNC(SYSDATE, 'YEAR') AND TO_DATE(mp.clrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd')),generate_data AS (SELECT dishi, COUNT(DISTINCT licence_13) AS generate_households FROM new_entity_this_year GROUP BY dishi ),download_data AS (SELECT net.dishi, COUNT(DISTINCT net.licence_13) AS download_households FROM new_entity_this_year net JOIN DISHI_STATS.mid_effective_all mea ON net.licence_13 = mea.licence_13 WHERE (mea.sign_time < TRUNC(SYSDATE, 'dd') OR mea.sign_time IS NULL) GROUP BY net.dishi) SELECT g.dishi, g.generate_households, NVL(d.download_households, 0) AS download_households,CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END AS download_rate, RANK() OVER (ORDER BY CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END DESC) AS province_rank FROM generate_data g LEFT JOIN download_data d ON g.dishi = d.dishi ORDER BY province_rank, g.dishi;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_63_1.sql

#64.按地市统计存续经营主体生成、下载户数、下载率全省排名
echo "WITH existing_entity AS (SELECT DISTINCT mp.licence_13, md.dishi FROM DISHI_STATS.mid_phone_info mp JOIN DISHI_STATS.mid_djjg md ON mp.djjg = md.licence_42 WHERE mp.state = '0' AND TO_DATE(mp.clrq, 'yyyymmdd') < TRUNC(SYSDATE, 'dd')),generate_data AS ( SELECT dishi, COUNT(DISTINCT licence_13) AS generate_households FROM existing_entity GROUP BY dishi),download_data AS ( SELECT ee.dishi,COUNT(DISTINCT ee.licence_13) AS download_households FROM existing_entity ee JOIN DISHI_STATS.mid_effective_all mea ON ee.licence_13 = mea.licence_13 WHERE (mea.sign_time < TRUNC(SYSDATE, 'dd') OR mea.sign_time IS NULL) GROUP BY ee.dishi) SELECT g.dishi, g.generate_households, NVL(d.download_households, 0) AS download_households, CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END AS download_rate, RANK() OVER (ORDER BY CASE WHEN g.generate_households = 0 THEN 0.00 ELSE ROUND( (NVL(d.download_households, 0) * 1.0) / g.generate_households * 100, 2 ) END DESC ) AS province_rank FROM generate_data g LEFT JOIN download_data d ON g.dishi = d.dishi ORDER BY province_rank, g.dishi;" > ${NexusOrchPwd}/NexusOrch/etc/disql_query_executor_non_escaped/sdscjgdzzz_64_1.sql
