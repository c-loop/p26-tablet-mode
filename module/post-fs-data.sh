#!/system/bin/sh
# P26 平板模式 v3.2 - 纯内存属性方案（post-fs-data，早于 zygote / system_server）
# 1) 全局机型伪装：Xiaomi Pad 7 国行 (uke / 2410CRP4CC)，HyperOS 4 / Android 17
#    统一全分区产品属性、指纹与 build 字段（build.id 与 LineageOS 24 的 CP2A.260605.016 一致）
# 2) 显示密度：resetprop 覆盖 ro.sf.lcd_density=384（1440/384*160=600dp）
#    不调用 wm density，不写 Settings，所以没有任何持久化残留；禁用/卸载后重启自动还原。
# 3) sw600dp 下系统自动把 ignoreOrientationRequest 设为 true，应用无法强制转向。
# 仅修改全局属性，不触碰 GMS/DroidGuard 进程，可与 PIF/PIFork 共存。

MODDIR=${0%/*}

# 定位 resetprop（KernelSU / Magisk 兼容路径）
RP=""
if command -v resetprop >/dev/null 2>&1; then
    RP="resetprop"
else
    for p in /data/adb/ksu/bin/resetprop /data/adb/magisk/resetprop /system/bin/resetprop; do
        if [ -x "$p" ]; then
            RP="$p"
            break
        fi
    done
fi

# 找不到 resetprop 就放弃，避免写入半套属性
[ -z "$RP" ] && exit 0

set_prop() {
    "$RP" -n "$1" "$2" 2>/dev/null
}

# 目标身份：Xiaomi Pad 7 国行 (uke / 2410CRP4CC)，HyperOS 4 / Android 17
FP="Xiaomi/uke/uke:17/CP2A.260605.016/17OS4.0.261106.200255240.QCPDCN.S:user/release-keys"
BUILD_ID="CP2A.260605.016"
INCREMENTAL="17OS4.0.261106.200255240.QCPDCN.S"

# 1. 统一覆盖所有分区的产品属性（legacy + system/vendor/product/odm）
for suffix in "" "system." "vendor." "product." "odm."; do
    p="ro.product.${suffix}"
    set_prop "${p}brand"        "Xiaomi"
    set_prop "${p}manufacturer" "Xiaomi"
    set_prop "${p}model"        "2410CRP4CC"
    set_prop "${p}device"       "uke"
    set_prop "${p}name"         "uke"
done

# 2. 平板特征（许多 App 通过它判断设备类型）
set_prop "ro.build.characteristics" "tablet"

# 3. 指纹统一为真实的 Xiaomi Pad 7 国行指纹（所有分区）
set_prop "ro.build.fingerprint"         "$FP"
set_prop "ro.system.build.fingerprint"  "$FP"
set_prop "ro.vendor.build.fingerprint"  "$FP"
set_prop "ro.product.build.fingerprint" "$FP"
set_prop "ro.odm.build.fingerprint"     "$FP"

# 4. 对齐 build 字段，避免「指纹是 Pad 7、build 信息还是 LineageOS」的交叉矛盾
set_prop "ro.build.id"                  "$BUILD_ID"
set_prop "ro.build.display.id"          "$INCREMENTAL"
set_prop "ro.build.version.incremental" "$INCREMENTAL"
set_prop "ro.build.description"         "uke-user 17 ${BUILD_ID} ${INCREMENTAL} release-keys"
set_prop "ro.build.flavor"              "uke-user"

# 5. 显示密度：内存级覆盖（不写 Settings，重启即失效）
set_prop "ro.sf.lcd_density" "384"

exit 0
