#!/system/bin/sh
# P26 平板模式 v3.2 - 纯内存补充：开启「应用宽高比」设置（用户宽高比生效）
# boot-completed 阶段执行（系统服务已就绪）。wm set-letterbox-style 的两个开关只保存在
# system_server 内存中，重启即失效；模块被禁用/卸载后重启不会再执行本脚本，
# 自动恢复为系统默认 false，零残留（不写 Settings / display_settings.xml）。
# 注意：不调用 `wm set-ignore-orientation-request`（会持久化到 display_settings.xml）；
#      大屏（sw600dp）下系统默认 ignoreOrientationRequest=true，已满足宽高比覆盖的前提。
# 用法：系统设置 → 应用 → 宽高比；或 adb：am start -a android.settings.MANAGE_USER_ASPECT_RATIO_SETTINGS -d package:<包名>

# 兜底等待系统启动完成（boot-completed 阶段通常已为 1，直接跳过）
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 120 ]; do
    sleep 1
    i=$((i + 1))
done

wm set-letterbox-style --isUserAppAspectRatioSettingsEnabled true --isUserAppAspectRatioFullscreenEnabled true

exit 0
