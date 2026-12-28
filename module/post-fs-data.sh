#!/system/bin/sh
# P26 平板模式 v3.0 - 纯内存属性方案（post-fs-data，早于 zygote / system_server）
# 1) 全局机型伪装：Xiaomi Pad 5 Pro (elish / M2105K81AC)，统一指纹与 tablet 特征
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

# 目标身份：Xiaomi Pad 5 Pro (elish / M2105K81AC)，与 P26 微信平板 ROM 一致
FP="Xiaomi/elish/elish:16/BP2A.250605.031.A3/OS3.0.303.0.WNXCNXM:user/release-keys"

# 1. 统一覆盖所有分区的产品属性（legacy + system/vendor/product/odm）
for suffix in "" "system." "vendor." "product." "odm."; do
    p="ro.product.${suffix}"
    set_prop "${p}brand"        "Xiaomi"
    set_prop "${p}manufacturer" "Xiaomi"
    set_prop "${p}model"        "M2105K81AC"
    set_prop "${p}device"       "elish"
    set_prop "${p}name"         "elish"
done

# 2. 平板特征（许多 App 通过它判断设备类型）
set_prop "ro.build.characteristics" "tablet"

# 3. 指纹统一为真实的小米平板5 Pro 指纹（所有分区）
set_prop "ro.build.fingerprint"         "$FP"
set_prop "ro.system.build.fingerprint"  "$FP"
set_prop "ro.vendor.build.fingerprint"  "$FP"
set_prop "ro.product.build.fingerprint" "$FP"
set_prop "ro.odm.build.fingerprint"     "$FP"

# 4. 显示密度：内存级覆盖（不写 Settings，重启即失效）
set_prop "ro.sf.lcd_density" "384"

exit 0
