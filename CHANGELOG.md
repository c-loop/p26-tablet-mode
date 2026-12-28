# Changelog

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
