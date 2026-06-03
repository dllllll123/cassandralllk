#!/bin/bash
# 自检脚本：验证 JDK 17 与 dtest-upgrade 的组合限制分支判断逻辑

# 提取被测试的核心逻辑作为一个函数
check_jdk_target() {
    local java_version=$1
    local DTEST_TARGET=$2

    if [ "${java_version}" -eq 17 ] && [[ "${DTEST_TARGET}" == *"upgrade"* ]] ; then
        return 1 # 代表触发了失败分支
    fi
    return 0 # 代表未触发失败分支
}

echo "=== 运行自检 ==="

# 测试路径 1: JDK 17 + dtest-upgrade 应失败
check_jdk_target 17 "dtest-upgrade"
if [ $? -eq 1 ]; then
    echo "✅ [通过] 测试路径 1: JDK 17 + dtest-upgrade 成功触发拦截"
else
    echo "❌ [失败] 测试路径 1: JDK 17 + dtest-upgrade 未能触发拦截"
    exit 1
fi

# 测试路径 2: JDK 17 + 普通 dtest 不应失败
check_jdk_target 17 "dtest"
if [ $? -eq 0 ]; then
    echo "✅ [通过] 测试路径 2: JDK 17 + dtest 未触发拦截，符合预期"
else
    echo "❌ [失败] 测试路径 2: JDK 17 + dtest 意外触发拦截"
    exit 1
fi

# 测试路径 3: JDK 11 + dtest-upgrade 不应失败
check_jdk_target 11 "dtest-upgrade"
if [ $? -eq 0 ]; then
    echo "✅ [通过] 测试路径 3: JDK 11 + dtest-upgrade 未触发拦截，符合预期"
else
    echo "❌ [失败] 测试路径 3: JDK 11 + dtest-upgrade 意外触发拦截"
    exit 1
fi

# 测试路径 4: JDK 17 + dtest-upgrade-large 应失败
check_jdk_target 17 "dtest-upgrade-large"
if [ $? -eq 1 ]; then
    echo "✅ [通过] 测试路径 4: JDK 17 + dtest-upgrade-large 成功触发拦截"
else
    echo "❌ [失败] 测试路径 4: JDK 17 + dtest-upgrade-large 未能触发拦截"
    exit 1
fi

echo "所有自检用例通过！"
