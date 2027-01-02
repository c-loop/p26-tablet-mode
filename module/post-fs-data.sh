#!/system/bin/sh
# P26 平板模式 v3.5 - 纯内存属性方案（post-fs-data，早于 zygote / system_server）
# v3.5: 支持 WebUI 选择 DPI（dpi.conf，缺省 384）、身份预设（identity.conf，缺省 off）与桌面模式开关（desktop.conf，缺省 1）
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

# 身份伪装预设：WebUI 保存的 identity.conf（v31 / v32 / yunluo / v33 / off，首次安装缺省 off）
#   v31    = Xiaomi Pad 5 Pro (elish, Android 16)
#   v32    = Xiaomi Pad 7 国行 (uke, Android 17)
#   yunluo = Xiaomi Redmi Pad (yunluo, Helio G99/MT8781V/CA 与 P26 同源平台，检测一致性最优；
#            LineageOS 24 UNOFFICIAL 指纹 Android 17；微信白名单不含它，平板登录需配 hook 模块)
#   v33    = Lenovo TB-9707F / Y700 2022 (Android 17，微信客户端白名单型号)
IDENTITY_CONF="$MODDIR/identity.conf"
IDENTITY="off"
if [ -f "$IDENTITY_CONF" ]; then
    CONF_ID=$(tr -d ' \r\n' < "$IDENTITY_CONF" 2>/dev/null)
    case "$CONF_ID" in
        v31|v32|yunluo|v33|off) IDENTITY="$CONF_ID" ;;
    esac
fi

case "$IDENTITY" in
    v31)
        BRAND="Xiaomi"; MANUFACTURER="Xiaomi"
        MODEL="M2105K81AC"; DEVICE="elish"; NAME="elish"
        FP="Xiaomi/elish/elish:16/BP2A.250605.031.A3/OS3.0.303.0.WNXCNXM:user/release-keys"
        INCREMENTAL="OS3.0.303.0.WNXCNXM"
        DISPLAY_ID="$INCREMENTAL"
        ;;
    v32)
        BRAND="Xiaomi"; MANUFACTURER="Xiaomi"
        MODEL="2410CRP4CC"; DEVICE="uke"; NAME="uke"
        FP="Xiaomi/uke/uke:17/CP2A.260605.016/17OS4.0.261106.200255240.QCPDCN.S:user/release-keys"
        BUILD_ID="CP2A.260605.016"
        INCREMENTAL="17OS4.0.261106.200255240.QCPDCN.S"
        DISPLAY_ID="$INCREMENTAL"
        BUILD_DESC="uke-user 17 ${BUILD_ID} ${INCREMENTAL} release-keys"
        BUILD_FLAVOR="uke-user"
        ;;
    yunluo)
        # 与 P26 同为 MT8781V/CA (Helio G99)：ro.board.platform=mt6789 等硬件属性天然一致
        # 与 OMK keybox 的 RKP 厂商（Xiaomi）一致
        # 注意：display.id/flavor 不得含 lineage 字样（Specter rom_fingerprint 会删含 lineage 的属性）
        BRAND="Xiaomi"; MANUFACTURER="Xiaomi"
        MODEL="Redmi Pad"; DEVICE="yunluo"; NAME="yunluo"
        BUILD_PRODUCT="yunluo"
        FP="Xiaomi/yunluo/yunluo:17/CP2A.260605.016/20261209-UNOFFICIAL-yunluo:user/release-keys"
        BUILD_ID="CP2A.260605.016"
        INCREMENTAL="20261209"
        DISPLAY_ID="24.0-20261209-UNOFFICIAL-yunluo"
        BUILD_DESC="yunluo-user 17 ${BUILD_ID} ${INCREMENTAL} release-keys"
        BUILD_FLAVOR="yunluo-user"
        BUILD_EXTRA="1"
        ;;
    v33)
        BRAND="Lenovo"; MANUFACTURER="LENOVO"
        MODEL="Lenovo TB-9707F"; DEVICE="TB-9707F"; NAME="TB-9707F"
        BUILD_PRODUCT="TB-9707F"
        FP="Lenovo/TB-9707F/TB-9707F:17/CP2A.260605.016/TB-9707F_17.0.1.0:user/release-keys"
        BUILD_ID="CP2A.260605.016"
        INCREMENTAL="TB-9707F_17.0.1.0"
        BUILD_DESC="TB-9707F-user 17 ${BUILD_ID} ${INCREMENTAL} release-keys"
        BUILD_FLAVOR="TB-9707F-user"
        ;;
esac

if [ "$IDENTITY" != "off" ]; then
    # 1. 统一覆盖所有分区的产品属性（legacy + system/vendor/product/odm/system_ext/bootimage/vendor_dlkm/odm_dlkm）
    for suffix in "" "system." "vendor." "product." "odm." "system_ext." "bootimage." "vendor_dlkm." "odm_dlkm."; do
        p="ro.product.${suffix}"
        set_prop "${p}brand"        "$BRAND"
        set_prop "${p}manufacturer" "$MANUFACTURER"
        set_prop "${p}model"        "$MODEL"
        set_prop "${p}device"       "$DEVICE"
        set_prop "${p}name"         "$NAME"
    done

    # 2. 平板特征（许多 App 通过它判断设备类型）
    set_prop "ro.build.characteristics" "tablet"
    [ -n "${BUILD_PRODUCT:-}" ] && set_prop "ro.build.product" "$BUILD_PRODUCT"

    # 3. 指纹统一（所有分区）
    set_prop "ro.build.fingerprint"             "$FP"
    set_prop "ro.system.build.fingerprint"      "$FP"
    set_prop "ro.vendor.build.fingerprint"      "$FP"
    set_prop "ro.product.build.fingerprint"     "$FP"
    set_prop "ro.odm.build.fingerprint"         "$FP"
    set_prop "ro.system_ext.build.fingerprint"  "$FP"
    set_prop "ro.bootimage.build.fingerprint"   "$FP"
    set_prop "ro.vendor_dlkm.build.fingerprint" "$FP"
    set_prop "ro.odm_dlkm.build.fingerprint"    "$FP"

    # 4. 对齐 build 字段，避免指纹与 build 信息交叉矛盾
    if [ -n "${BUILD_ID:-}" ]; then
        set_prop "ro.build.id"                  "$BUILD_ID"
        set_prop "ro.build.display.id"          "${DISPLAY_ID:-$INCREMENTAL}"
        set_prop "ro.build.version.incremental" "$INCREMENTAL"
        set_prop "ro.build.description"         "$BUILD_DESC"
        set_prop "ro.build.flavor"              "$BUILD_FLAVOR"
    fi

    # 5. 构建元信息对齐（yunluo 预设：与 AOSP 官方构建机一致）
    if [ -n "${BUILD_EXTRA:-}" ]; then
        set_prop "ro.build.type" "user"
        set_prop "ro.build.tags" "release-keys"
        set_prop "ro.build.user" "android-build"
        set_prop "ro.build.host" "abfarm"
    fi
fi

# 5. 显示密度：内存级覆盖（不写 Settings，重启即失效）
#    可选从 WebUI 保存的 dpi.conf 读取；缺省 384（1440/384*160=600dp，sw600dp 上限）。
#    dpi.conf 位于模块目录内，禁用模块不执行、卸载模块随目录删除，无系统残留。
DPI_CONF="$MODDIR/dpi.conf"
DPI="384"
if [ -f "$DPI_CONF" ]; then
    CONF_DPI=$(tr -d ' \r\n' < "$DPI_CONF" 2>/dev/null)
    case "$CONF_DPI" in
        ''|*[!0-9]*) ;;
        # 仅接受 274-384dpi（对应 600-840dp，保证 sw600dp 大屏模式）
        *) [ "$CONF_DPI" -ge 274 ] && [ "$CONF_DPI" -le 384 ] && DPI="$CONF_DPI" ;;
    esac
fi
set_prop "ro.sf.lcd_density" "$DPI"

# 6. 桌面模式开关：WebUI 保存的 desktop.conf（1=开启，0=关闭，缺省 1）
#    绕过设备资格限制（config_isDesktopModeSupported=false）：
#    DesktopStateImpl / DesktopModeStatus 读取 persist.wm.debug.desktop_mode_enforce_device_restrictions；
#    设为 false 后 isDefaultDisplayDesktopEligible=true、桌面根任务建立，可用自由窗口 + 桌面任务栏。
#    resetprop-rs -st 仅写内存（不加 -p 不写 persist 文件），在 system_server 启动前执行即可生效，
#    禁用/卸载模块重启后自动恢复原厂，零残留。
DESKTOP_CONF="$MODDIR/desktop.conf"
DESKTOP="1"
if [ -f "$DESKTOP_CONF" ]; then
    CONF_DK=$(tr -d ' \r\n' < "$DESKTOP_CONF" 2>/dev/null)
    case "$CONF_DK" in
        0|1) DESKTOP="$CONF_DK" ;;
    esac
fi
if [ "$DESKTOP" = "1" ]; then
    set_prop "persist.wm.debug.desktop_mode_enforce_device_restrictions" "false"
fi

exit 0
