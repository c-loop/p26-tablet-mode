# Changelog

## v3.4 (2026-12-31)

- 新增**桌面模式**（仍为纯内存、零残留）：`post-fs-data.sh` 用 `resetprop-rs -st` 内存覆盖 `persist.wm.debug.desktop_mode_enforce_device_restrictions=false`，绕过 framework 的 `config_isDesktopModeSupported=false` 设备资格限制（不加 `-p`，不写 persist 文件）
- 实机验证：仅此一条属性即可使 `isDefaultDisplayDesktopEligible` 从 `false` 变为 `true`、`numOfDeskRoots` 从 `0` 变为 `1`（freeform 桌面根任务创建）；不需要写 `Settings.Global` 的 `override_desktop_mode_features` / `override_desktop_experience_features`（AOSP 对应 flag 默认已为 true）
- 进入方式：`adb shell am start --windowingMode 5 -n <包名>/<Activity>` 以自由窗口启动应用，即可出现窗口标题栏与底部桌面任务栏；也可用 `dumpsys activity service SystemUIService WMShell desktopmode <createDesk|moveTaskToDesk|removeAllDesks|moveTaskOutOfDesk>` 管理桌面
- 桌面模式默认无 UI 开关；启用/禁用 KernelSU 模块并重启即为本模块的显式总开关，禁用后重启自动恢复原厂（无桌面模式、416dpi、原身份）
- 打包产物 `dist/p26-tablet-mode-v3.4.zip`；已实机安装并验证桌面资格、桌面根任务与零磁盘残留

## v3.3 (2026-12-30)

- 基于 GitHub v3.2 的纯内存全局属性方案，仅替换属性写入工具与伪装身份；其余功能（384dpi 内存覆盖、`boot-completed.sh` 的 `wm set-letterbox-style` 宽高比开关、零持久化残留）保持不变
- 属性写入改为模块自带的 **resetprop-rs v0.6.0（MIT）**：`module/bin/resetprop-rs`，统一用 `-st`（stealth）写入，抑制 serial 递增 / futex 唤醒 / 属性计数变化等运行期修改痕迹
- 伪装身份改为 **Lenovo TB-9707F**（开源微信平板模块常用型号）：`brand=Lenovo`、`manufacturer=LENOVO`、`model=Lenovo TB-9707F`、`device/product/name=TB-9707F`、`characteristics=tablet`；指纹与 build 字段按本机 Android 17 对齐（`Lenovo/TB-9707F/TB-9707F:17/CP2A.260605.016/TB-9707F_17.0.1.0:user/release-keys`）
- 模块包新增 `bin/resetprop-rs` 与 `bin/LICENSE-resetprop-rs.txt`；`build.sh` 打包时包含二者并保留可执行权限
- 仅本地修改与打包，未提交 git、未推送 GitHub


## v3.2 (2026-12-28)

- 伪装身份从 Xiaomi Pad 5 Pro（Android 16）换成 **Xiaomi Pad 7 国行（`uke` / `2410CRP4CC`），HyperOS 4 / Android 17** 真实指纹：
  `Xiaomi/uke/uke:17/CP2A.260605.016/17OS4.0.261106.200255240.QCPDCN.S:user/release-keys`
- 指纹中的 Android 17 与系统 `Build.VERSION.RELEASE=17 / SDK=37` 一致，且 `build.id` 与 LineageOS 24 同为 `CP2A.260605.016`
- 同步对齐 `ro.build.id`、`ro.build.display.id`、`ro.build.version.incremental`、`ro.build.description`、`ro.build.flavor`，消除「指纹是平板、build 信息还是 LineageOS」的交叉矛盾
- 仍为纯内存属性（resetprop），禁用/卸载后重启自动恢复原厂
- 新增 `boot-completed.sh`：开机完成后执行 `wm set-letterbox-style --isUserAppAspectRatioSettingsEnabled true --isUserAppAspectRatioFullscreenEnabled true`，开启「应用宽高比」设置（设置 → 应用 → 宽高比，或 `am start -a android.settings.MANAGE_USER_ASPECT_RATIO_SETTINGS -d package:<包名>`）；`wm` override 仅存于 system_server 内存，重启即失效，禁用/卸载模块重启后不会重新执行 → 纯内存、零残留
- 不写 `wm set-ignore-orientation-request`（该命令会把 override 持久化到 `display_settings.xml`）；大屏（sw600dp）下系统默认 `ignoreOrientationRequest=true`，已满足应用宽高比覆盖生效的前提
- 本版本只实现「用户宽高比生效」；"默认强制铺满（`UNIVERSAL_RESIZABLE_BY_DEFAULT`）"未包含（其 compat 覆写会落盘到 `/data/system/platform_compat_config.xml`，不符合纯内存/零残留要求）
- `build.sh` 打包列表加入 `boot-completed.sh`（重新生成 `dist/p26-tablet-mode-v3.2.zip`）
- 已实测：开机后 `wm get-letterbox-style` 两项宽高比开关为 `true`，应用宽高比设置生效；KernelSU 禁用模块 + 重启后完全还原（416dpi / sw554dp / Zinwa P26 / P26 / Xelex / `ignoreOrientationRequest=false` / 两开关 `false` / `display_density_forced` 为空）

## v3.1 (2026-12-28)

- 精简为纯内存属性方案，模块只保留 `module.prop` + `post-fs-data.sh` 两个文件
- 移除 v2.x 的 `service.sh` / `action.sh` / `uninstall.sh` / `customize.sh` 及 `/data/adb/service.d` 守护脚本（不再需要清理旧版持久设置）
- 密度改用 `resetprop -n ro.sf.lcd_density 384`（不再调用 `wm density`），完全无持久化残留
- 已实测：启用时 `sw600dp / 384dpi / ignoreOrientationRequest=true / Xiaomi Pad 5 Pro`；禁用后重启自动回到 `416dpi / sw554dp / Zinwa P26 / Xelex / ignoreOrientationRequest=false`

## v3.0 (2026-12-28)

- 首个纯内存属性方案：`post-fs-data` 阶段伪装 Xiaomi Pad 5 Pro 属性 + 覆盖 `ro.sf.lcd_density=384`
- 去除 `wm density`、`wm user-rotation`、`accelerometer_rotation` 等持久化写入，禁用 / 卸载后重启自动恢复原厂
- 附带一次性的旧版清理逻辑（v3.1 已移除）

## v2.1 (2026-12-28)

- 单模块内嵌守护脚本（安装到 `/data/adb/service.d`），在 KernelSU 禁用 / 卸载模块后重启自动还原显示与旋转
- 新增 `action.sh`，模块卡片「执行」按钮可一键即时切换 384dpi 平板模式 / 原厂显示
- `service.sh` 支持 `off` 状态标记

## v2.0 (2026-12-28)

- 合并密度 / 旋转锁与机型伪装到同一模块
- `post-fs-data.sh`：全分区 `ro.product.*` → `Xiaomi / elish / M2105K81AC`，`ro.build.characteristics=tablet`，5 个指纹统一为小米平板 5 Pro
- `service.sh`：`wm density 384`（sw600dp）、关闭自动旋转并锁 0°、`ignoreOrientationRequest=true`、`fixed-to-user-rotation=enabled`
- 与 Play Integrity Fix / PIFork（进程内注入）兼容

## v1.0 (2026-12-28)

- 首个版本：`wm density 384` 触发 600dp 大屏模式 + 旋转锁 + `fixed-to-user-rotation`
- 已知问题：依赖持久化设置，禁用模块后密度 / 旋转残留
