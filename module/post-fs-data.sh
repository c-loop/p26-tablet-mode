#!/system/bin/sh
# P26 平板模式 v3.4 - 纯内存属性方案（post-fs-data，早于 zygote / system_server）
# 1) 全局机型伪装：Lenovo TB-9707F（联想拯救者 Y700 2022，开源微信平板模块常用型号）
#    统一全分区产品属性、指纹与 build 字段（build.id 与 LineageOS 24 的 CP2A.260605.016 一致）
# 2) 显示密度：覆盖 ro.sf.lcd_density=384（1440/384*160=600dp）
#    不调用 wm density，不写 Settings，所以没有任何持久化残留；禁用/卸载后重启自动还原。
# 3) sw600dp 下系统自动把 ignoreOrientationRequest 设为 true，应用无法强制转向。
# 4) 桌面模式：内存覆盖 persist.wm.debug.desktop_mode_enforce_device_restrictions=false，
#    绕过 framework 的 config_isDesktopModeSupported=false 设备资格限制（不写 -p / 不落盘）。
# 写入工具：模块自带 resetprop-rs v0.6.0（MIT），使用 --stealth 抑制 serial / futex 痕迹。

MODDIR=${0%/*}

RP="$MODDIR/bin/resetprop-rs"
[ -f "$RP" ] || exit 0
# KernelSU 安装模块时会把文件解成 0644，丢失可执行位；在 post-fs-data 里补上。
[ -x "$RP" ] || chmod 755 "$RP" 2>/dev/null
[ -x "$RP" ] || exit 0

set_prop() {
    "$RP" -st "$1" "$2" >/dev/null 2>&1
}

# 目标身份：Lenovo TB-9707F
FP="Lenovo/TB-9707F/TB-9707F:17/CP2A.260605.016/TB-9707F_17.0.1.0:user/release-keys"
BUILD_ID="CP2A.260605.016"
INCREMENTAL="TB-9707F_17.0.1.0"

# 1. 统一覆盖所有分区的产品属性（legacy + system/vendor/product/odm）
for suffix in "" "system." "vendor." "product." "odm."; do
    p="ro.product.${suffix}"
    set_prop "${p}brand"        "Lenovo"
    set_prop "${p}manufacturer" "LENOVO"
    set_prop "${p}model"        "Lenovo TB-9707F"
    set_prop "${p}device"       "TB-9707F"
    set_prop "${p}name"         "TB-9707F"
done

# 2. 平板特征（许多 App 通过它判断设备类型）
set_prop "ro.build.characteristics" "tablet"
set_prop "ro.build.product"         "TB-9707F"

# 3. 指纹统一为 Lenovo/TB-9707F（所有分区）
set_prop "ro.build.fingerprint"         "$FP"
set_prop "ro.system.build.fingerprint"  "$FP"
set_prop "ro.vendor.build.fingerprint"  "$FP"
set_prop "ro.product.build.fingerprint" "$FP"
set_prop "ro.odm.build.fingerprint"     "$FP"

# 4. 对齐 build 字段，避免「指纹是 TB-9707F、build 信息还是 LineageOS」的交叉矛盾
set_prop "ro.build.id"                  "$BUILD_ID"
set_prop "ro.build.display.id"          "$INCREMENTAL"
set_prop "ro.build.version.incremental" "$INCREMENTAL"
set_prop "ro.build.description"         "TB-9707F-user 17 ${BUILD_ID} ${INCREMENTAL} release-keys"
set_prop "ro.build.flavor"              "TB-9707F-user"

# 5. 显示密度：内存级覆盖（不写 Settings，重启即失效）
set_prop "ro.sf.lcd_density" "384"

# 6. 桌面模式：绕过设备资格限制（config_isDesktopModeSupported=false）
#    DesktopStateImpl / DesktopModeStatus 读取 persist.wm.debug.desktop_mode_enforce_device_restrictions；
#    设为 false 后 isDefaultDisplayDesktopEligible=true、桌面根任务建立，可用自由窗口 + 桌面任务栏。
#    resetprop-rs -st 仅写内存（不加 -p 不写 persist 文件），在 system_server 启动前执行即可生效，
#    禁用/卸载模块重启后自动恢复原厂，零残留。
set_prop "persist.wm.debug.desktop_mode_enforce_device_restrictions" "false"

exit 0
