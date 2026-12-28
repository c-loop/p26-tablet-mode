# P26 平板模式（KernelSU 模块 · 内存级 384dpi + 平板身份伪装）

为 **Zinwa P26**（LineageOS 24 / Android 17，1440×1440 方屏，原厂 416dpi）做的 KernelSU 模块，用**纯内存属性**触发 Android 17 大屏 / 平板模式，并把设备身份伪装成 **Xiaomi Pad 5 Pro**（`Xiaomi / elish / M2105K81AC / tablet`）。

不写 `wm density`、不写 `Settings`、不在 `/data` 留下任何配置：**禁用或卸载模块后重启，自动回到原厂状态**（416dpi / sw554dp / Zinwa P26 / Xelex 身份）。

> **English summary**: A KernelSU module for the Zinwa P26 (LineageOS 24 / Android 17, 1440×1440 square display, stock 416dpi). At the `post-fs-data` stage it uses `resetprop` to (1) override `ro.sf.lcd_density` to 384 → `1440 / 384 × 160 = 600dp`, which crosses the hard-coded `sw600dp` threshold of Android 17 large-screen mode (`ignoreOrientationRequest` becomes `true` automatically, so apps cannot force-rotate), and (2) spoof the global product props to Xiaomi Pad 5 Pro (`Xiaomi/elish/M2105K81AC`, `characteristics=tablet`, unified fingerprint) so apps such as WeChat see a tablet-class device. Everything is a memory-only `resetprop -n` override — no `wm density`, no `Settings` writes, no files under `/data`. Disabling or uninstalling the module and rebooting restores the stock 416dpi / Xelex state with **zero residue**.

## 功能

| 能力 | 实现 | 结果 |
|---|---|---|
| 触发 Android 17 大屏 / 平板模式 | `ro.sf.lcd_density=384`（内存覆盖） | `Physical density: 384`、`sw600dp w600dp h600dp`，`ignoreOrientationRequest=true`（应用无法强制横屏，如 B 站全屏不再转屏） |
| 设备身份伪装 | 全分区 `ro.product.*` → `Xiaomi / elish / M2105K81AC`，`ro.build.characteristics=tablet`，5 处指纹统一为小米平板 5 Pro | 微信等 App 识别为平板 / 大屏设备，方屏布局铺满 |
| 零残留 | 全部 `resetprop -n`（内存级，重启失效） | 禁用 / 卸载 + 重启自动回到原厂 416dpi / sw554dp / Xelex / `ignoreOrientationRequest=false` |
| 不干预旋转设置 | 不写 `accelerometer_rotation`、`user-rotation` | 自动旋转由系统用户偏好控制；需要完全不转时在快捷设置关闭「自动旋转」即可 |

## 为什么不用 `wm density`

`wm density 384` 会把覆盖值写进 `Settings.Secure.display_density_forced=384`（持久化），模块被禁用后不会自动还原，必须额外加守护脚本或手动 `wm density reset`。

本模块改为在开机最早的 `post-fs-data` 阶段用 `resetprop -n ro.sf.lcd_density 384` 覆盖密度属性，系统直接以 384dpi 启动（实测 `wm density` 显示 `Physical density: 384`、无 Override、`display_density_forced` 为空）。属性覆盖只在内存，**没有任何持久化写入**，所以模块被禁用 / 卸载后重启即完全恢复原厂。

| 方案 | 是否写持久设置 | 禁用模块后重启 |
|---|---|---|
| `wm density 384` + 旋转锁（旧方案） | 是（`display_density_forced`、`accelerometer_rotation` 等） | ❌ 设置残留，需守护脚本 / 手动还原 |
| **本模块：`resetprop ro.sf.lcd_density=384`** | **否** | ✅ 自动还原原厂 416dpi / sw554dp / Xelex |
| 原厂（416dpi） | — | sw554dp，不触发大屏逻辑 |

## 环境要求

- 设备：Zinwa P26（MT6789 / Q25，1440×1440，原厂 416dpi）
- 系统：LineageOS 24 / Android 17（`CP2A.260605.016`，SDK 37）
- Root：KernelSU（需要 `post-fs-data` 阶段可用的 `resetprop`）
- 其他机型 / ROM 可参考修改 `module/post-fs-data.sh` 里的密度与伪装属性（见[自定义](#自定义)）

## 安装

1. 下载 [`dist/p26-tablet-mode-v3.1.zip`](dist/p26-tablet-mode-v3.1.zip)（或 Releases 附件）
2. KernelSU 管理器 → 模块 → 从存储安装 → **完整重启**（不是软重启）
3. 验证：

```bash
adb shell getprop ro.sf.lcd_density        # 384
adb shell wm density                        # Physical density: 384（无 Override）
adb shell settings get secure display_density_forced   # 空
adb shell dumpsys window | grep -m1 -o 'sw[0-9]*dp w[0-9]*dp h[0-9]*dp [0-9]*dpi'
#   -> sw600dp w600dp h600dp 384dpi
adb shell wm get-ignore-orientation-request # ignoreOrientationRequest true for displayId=0
adb shell getprop ro.product.model          # M2105K81AC
adb shell getprop ro.build.characteristics  # tablet
adb shell getprop ro.build.fingerprint      # Xiaomi/elish/elish:16/BP2A.250605.031.A3/OS3.0.303.0.WNXCNXM:user/release-keys
```

## 停用 / 卸载

- 在 KernelSU 里**禁用**或**卸载**本模块 → **重启**
- 重启后自动恢复：`ro.sf.lcd_density=416`、`sw554dp`、`ro.product.model=Zinwa P26`、`ro.build.characteristics=default`、`Xelex` 指纹、`ignoreOrientationRequest=false`、`display_density_forced` 为空
- 无需运行任何清理命令，也不依赖 `uninstall.sh`

> 旋转说明：模块不修改旋转设置。`sw600dp` 会让系统自动 `ignoreOrientationRequest=true`，应用（如 B 站全屏）无法强制横屏；若还想禁止传感器随物理转动自动旋转，在系统快捷设置里关闭「自动旋转」即可。

## 兼容性

- 只改内存中的全局 `ro.product.*`、`ro.build.characteristics`、指纹与 `ro.sf.lcd_density`，**不触碰 GMS / DroidGuard 进程内的注入**
- 可与 Play Integrity 相关模块（如 `PlayIntegrityFix` / `PlayIntegrityFork` / `OhMyKeymint` 等）并存；OMK 的设备身份与 keybox/补丁日期由其自身 config 管理，与本模块无关
- 与微信平板识别：全局属性为小米平板 5 Pro，微信等普通 App 看到的是平板身份、方屏铺满布局；是否出现「平板同时登录」仍取决于微信云端设备白名单，不属于本模块能力范围

## 已知限制

- 仅针对 `1440×1440` 屏 + Android 17 / LineageOS 24 验证；600dp 阈值写死在 framework，密度需 `≤ 384dpi` 才够 `sw600dp`
- `ro.sf.lcd_density` 的 resetprop 生效依赖 ROM 在 `post-fs-data` 之后才初始化显示密度；本机实测有效，其他 ROM 需自测
- 不含内核改动
- 需要 KernelSU / Magisk 提供的 `resetprop`（脚本会依次尝试 `resetprop` 命令、`/data/adb/ksu/bin/resetprop`、`/data/adb/magisk/resetprop`、`/system/bin/resetprop`）

## 项目结构

```
p26-tablet-mode/
├── module/
│   ├── module.prop        # KernelSU 模块信息（id=p26_tablet_mode, v3.1）
│   └── post-fs-data.sh    # 开机早期 resetprop：机型伪装 + ro.sf.lcd_density=384
├── dist/
│   └── p26-tablet-mode-v3.1.zip   # 打包好的可安装模块
├── build.sh               # 重新打包 dist/*.zip
├── CHANGELOG.md
├── LICENSE
└── README.md
```

## 自定义

编辑 `module/post-fs-data.sh`：

- **密度**：改 `set_prop "ro.sf.lcd_density" "384"`（`1440 / density × 160 ≥ 600`，即 `density ≤ 384`）
- **伪装机型**：改 `FP` 指纹与 `set_prop ... brand/manufacturer/model/device/name`
- **不需要机型伪装**：删掉第 1–3 段，只保留 `ro.sf.lcd_density` 即可获得纯大屏模式

改完执行 `sh build.sh` 重新打包。

## 构建

```bash
sh build.sh
```

脚本会把 `module/` 下的文件放到 zip 根目录（`module.prop`、`post-fs-data.sh`），输出到 `dist/p26-tablet-mode-v3.1.zip`。注意保持脚本为 LF 换行并带可执行权限。

## 变更日志

见 [CHANGELOG.md](CHANGELOG.md)。

## 许可证

[MIT](LICENSE)
