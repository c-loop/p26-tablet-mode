# P26 平板模式（KernelSU 模块 · 内存级 384dpi + 平板身份伪装 + 应用宽高比）

为 **Zinwa P26**（LineageOS 24 / Android 17，1440×1440 方屏，原厂 416dpi）做的 KernelSU 模块：用**纯内存属性**触发 Android 17 大屏 / 平板模式，把设备身份伪装成 **Xiaomi Pad 7 国行**（`Xiaomi / uke / 2410CRP4CC / tablet`，HyperOS 4 / Android 17），并在开机完成后用 `wm set-letterbox-style`（仅 system_server 内存 override）打开系统的「应用宽高比」设置。

不写 `wm density`、不写 `Settings`、不在 `/data` 留下任何配置：**禁用或卸载模块后重启，自动回到原厂状态**（416dpi / sw554dp / Zinwa P26 / Xelex 身份 / 宽高比开关关闭）。

> **English summary**: A KernelSU module for the Zinwa P26 (LineageOS 24 / Android 17, 1440×1440 square display, stock 416dpi). At the `post-fs-data` stage it uses `resetprop` to (1) override `ro.sf.lcd_density` to 384 → `1440 / 384 × 160 = 600dp`, which crosses the hard-coded `sw600dp` threshold of Android 17 large-screen mode (`ignoreOrientationRequest` becomes `true` automatically, so apps cannot force-rotate), and (2) spoof the global product/build props to a Xiaomi Pad 7 China model (`Xiaomi/uke/2410CRP4CC`, HyperOS 4 / Android 17, `characteristics=tablet`, unified fingerprint, aligned `build.id` / `display.id` / `incremental` / `description` / `flavor`) so apps such as WeChat see a tablet-class device. At `boot-completed` it additionally runs `wm set-letterbox-style --isUserAppAspectRatioSettingsEnabled true --isUserAppAspectRatioFullscreenEnabled true`, which only flips an in-memory override inside system_server (`AppCompatConfiguration`) to enable the system per-app **Aspect ratio** settings page — it writes nothing to Settings or `display_settings.xml`, vanishes on reboot, and is simply not re-applied once the module is disabled. Disabling or uninstalling the module and rebooting therefore restores the stock 416dpi / sw554dp / Xelex state with **zero residue** (verified on device).

## 功能

| 能力 | 实现 | 结果 |
|---|---|---|
| 触发 Android 17 大屏 / 平板模式 | `ro.sf.lcd_density=384`（内存覆盖） | `Physical density: 384`、`sw600dp w600dp h600dp`，`ignoreOrientationRequest=true`（应用无法强制横屏，如 B 站全屏不再转屏） |
| 用户宽高比设置可用 | `boot-completed.sh`：`wm set-letterbox-style --isUserAppAspectRatioSettingsEnabled true --isUserAppAspectRatioFullscreenEnabled true` | 可给单个应用设置 半屏/设备宽高比/16:9/4:3/3:2 等（修改后应用重启生效）；`wm` 开关是 system_server 内存 override，**重启失效**，不写任何持久设置 |
| 设备身份伪装 | 全分区 `ro.product.*` → `Xiaomi / uke / 2410CRP4CC`，`ro.build.characteristics=tablet`，5 处指纹统一为 Xiaomi Pad 7 国行 Android 17 指纹，并同步 `build.id/display/incremental/description/flavor` | 微信等 App 识别为平板 / 大屏设备，方屏布局铺满 |
| 版本自洽 | 指纹 `Xiaomi/uke/uke:17/CP2A.260605.016/17OS4.0.261106.200255240.QCPDCN.S:user/release-keys`，`build.id` 与系统同为 `CP2A.260605.016` | 全局 `Build.VERSION.RELEASE=17` / `SDK=37` 与指纹的 `:17` 一致，无版本矛盾 |
| 零残留 | 全部为内存级：`resetprop -n` 属性覆盖 + `wm set-letterbox-style` 内存 override | 禁用 / 卸载 + 重启自动回到原厂 416dpi / sw554dp / Xelex / `ignoreOrientationRequest=false` / 宽高比开关 `false`（已实测） |
| 不干预旋转设置 | 不写 `accelerometer_rotation`、`user-rotation` | 自动旋转由系统用户偏好控制；需要完全不转时在快捷设置关闭「自动旋转」即可 |

## 为什么不用 `wm density`

`wm density 384` 会把覆盖值写进 `Settings.Secure.display_density_forced=384`（持久化），模块被禁用后不会自动还原，必须额外加守护脚本或手动 `wm density reset`。

本模块改为在开机最早的 `post-fs-data` 阶段用 `resetprop -n ro.sf.lcd_density 384` 覆盖密度属性，系统直接以 384dpi 启动（实测 `wm density` 显示 `Physical density: 384`、无 Override、`display_density_forced` 为空）。属性覆盖只在内存，**没有任何持久化写入**，所以模块被禁用 / 卸载后重启即完全恢复原厂。

| 方案 | 是否写持久设置 | 禁用模块后重启 |
|---|---|---|
| `wm density 384` + 旋转锁（旧方案） | 是（`display_density_forced`、`accelerometer_rotation` 等） | ❌ 设置残留，需守护脚本 / 手动还原 |
| **本模块：`resetprop ro.sf.lcd_density=384`** | **否** | ✅ 自动还原原厂 416dpi / sw554dp / Xelex |
| 原厂（416dpi） | — | sw554dp，不触发大屏逻辑 |

### 为什么宽高比开关可以用 `wm`

`wm` 的不同子命令持久化行为不一样，本模块只用了内存级的那一个：

| 命令 | 写入位置 | 是否持久 |
|---|---|---|
| `wm density` | `Settings.Secure.display_density_forced` | 是（所以不用，改用 resetprop） |
| `wm set-ignore-orientation-request` | `display_settings.xml` | 是（所以不用；sw600dp 下系统自动为 true） |
| `wm set-letterbox-style --isUserAppAspectRatioSettingsEnabled / --isUserAppAspectRatioFullscreenEnabled` | system_server 内存（`AppCompatConfiguration` 字段） | **否，重启即失效**（本模块采用） |

宽高比这两个开关没有对应的 `ro.*` 属性可以 `resetprop`：它们来自构建期资源 `config_appCompatUserAppAspectRatioSettingsIsEnabled` / `...FullscreenIsEnabled`（本机均为 `false`），DeviceConfig 又被构建期值门控，所以 `wm set-letterbox-style` 是唯一的运行时内存入口，放在 `boot-completed.sh` 里调用。

## 环境要求

- 设备：Zinwa P26（MT6789 / Q25，1440×1440，原厂 416dpi）
- 系统：LineageOS 24 / Android 17（`CP2A.260605.016`，SDK 37）
- Root：KernelSU（需要 `post-fs-data` 阶段可用的 `resetprop`）
- 其他机型 / ROM 可参考修改 `module/post-fs-data.sh` 里的密度与伪装属性（见[自定义](#自定义)）

## 安装

1. 下载 [`dist/p26-tablet-mode-v3.2.zip`](dist/p26-tablet-mode-v3.2.zip)（或 Releases 附件）
2. KernelSU 管理器 → 模块 → 从存储安装 → **完整重启**（不是软重启）
3. 验证：

```bash
adb shell getprop ro.sf.lcd_density        # 384
adb shell wm density                        # Physical density: 384（无 Override）
adb shell settings get secure display_density_forced   # 空
adb shell dumpsys window | grep -m1 -o 'sw[0-9]*dp w[0-9]*dp h[0-9]*dp [0-9]*dpi'
#   -> sw600dp w600dp h600dp 384dpi
adb shell wm get-ignore-orientation-request # ignoreOrientationRequest true for displayId=0
adb shell getprop ro.product.model          # 2410CRP4CC
adb shell getprop ro.product.device         # uke
adb shell getprop ro.build.characteristics  # tablet
adb shell getprop ro.build.fingerprint      # Xiaomi/uke/uke:17/CP2A.260605.016/17OS4.0.261106.200255240.QCPDCN.S:user/release-keys
adb shell getprop ro.build.id               # CP2A.260605.016
adb shell getprop ro.build.display.id       # 17OS4.0.261106.200255240.QCPDCN.S
adb shell wm get-letterbox-style | grep -i 'user aspect ratio'
#   -> 两行均为 true（wm 内存 override，重启后由 boot-completed.sh 重新执行）
```

## 用户宽高比怎么用

- 系统设置里：设置 → 应用 → 宽高比（或应用详情 → 宽高比）
- 或直接打开某个应用的宽高比页：
  `adb shell am start -a android.settings.MANAGE_USER_ASPECT_RATIO_SETTINGS -d package:<包名>`
- 页面里的选项：应用默认设置 / 半屏 / 设备宽高比 / 16:9 / 4:3 / 3:2（修改后该应用会被重启以生效）
  - 「全屏」选项还受 ROM 构建期开关 `config_appCompatUserAppAspectRatioFullscreenIsEnabled` 控制（本机为 `false`，页面不显示；脚本里的 `--isUserAppAspectRatioFullscreenEnabled true` 只是补齐 WM 侧条件）
- 原理：`wm set-letterbox-style` 的两个开关只是 system_server 内存里的 override；大屏（sw600dp）下 `ignoreOrientationRequest` 由系统自动推导为 true，正好满足宽高比覆盖的前提，所以模块不需要也**不写** `wm set-ignore-orientation-request`（那条会持久化到 `display_settings.xml`）
- 默认不设宽高比的应用：仍按系统大屏默认行为显示（固定竖屏应用如抖音会有 fixed-orientation letterbox 窄黑边；targetSdk ≥ 36 的应用默认铺满）

## 停用 / 卸载

- 在 KernelSU 里**禁用**或**卸载**本模块 → **重启**
- 重启后自动恢复：`ro.sf.lcd_density=416`、`sw554dp`、`ro.product.model=Zinwa P26`、`ro.build.characteristics=default`、`Xelex` 指纹、`ignoreOrientationRequest=false`、`display_density_forced` 为空
- `wm set-letterbox-style` 的两个宽高比开关只在 system_server 内存中，重启即回到默认 `false`；模块被禁用/卸载后 `boot-completed.sh` 不再执行，不会重新打开——同样零残留
- 已实测（v3.2）：KernelSU 禁用模块 + 重启后 `ro.sf.lcd_density=416`、`Physical density: 416`、`Zinwa P26` / `P26` / `characteristics=default`、Xelex 指纹、`sw554dp`、`ignoreOrientationRequest=false`（且 `mHasSetIgnoreOrientationRequest=false`）、宽高比两开关均为 `false`、`display_density_forced` 为空、无强制 size/density override
- 无需运行任何清理命令，也不依赖 `uninstall.sh`

> 旋转说明：模块不修改旋转设置。`sw600dp` 会让系统自动 `ignoreOrientationRequest=true`，应用（如 B 站全屏）无法强制横屏；若还想禁止传感器随物理转动自动旋转，在系统快捷设置里关闭「自动旋转」即可。

## 兼容性

- 只改内存中的全局 `ro.product.*`、`ro.build.characteristics`、指纹、`ro.build.id/display/incremental/description/flavor`、`ro.sf.lcd_density`，以及 `boot-completed` 阶段的 `wm set-letterbox-style` 内存 override，**不触碰 GMS / DroidGuard 进程内的注入**
- 可与 Play Integrity 相关模块（如 `PlayIntegrityFix` / `PlayIntegrityFork` / `OhMyKeymint` 等）并存；OMK 的设备身份与 keybox/补丁日期由其自身 config 管理，与本模块无关
- 与微信平板识别：全局属性为 Xiaomi Pad 7 国行，微信等普通 App 看到的是平板身份、方屏铺满布局；是否出现「平板同时登录」仍取决于微信云端设备白名单，不属于本模块能力范围
- 如某个 App/服务端不认 Pad 7 型号（`2410CRP4CC`），可把 `FP` 与型号/设备名改回 Xiaomi Pad 5 Pro（`M2105K81AC` / `elish` / Android 16 指纹 `Xiaomi/elish/elish:16/BP2A.250605.031.A3/OS3.0.303.0.WNXCNXM:user/release-keys`），并删除 build 字段对齐那几行（即 v3.1 的取值）

## 已知限制

- 仅针对 `1440×1440` 屏 + Android 17 / LineageOS 24 验证；600dp 阈值写死在 framework，密度需 `≤ 384dpi` 才够 `sw600dp`
- `wm set-letterbox-style` 的宽高比开关只在本次开机有效（重启后需等 `boot-completed.sh` 重新执行，约开机完成时生效）；这是有意为之，以保证禁用/卸载模块后重启零残留。脚本内会等待 `sys.boot_completed=1`（最多 120s）后再调用 `wm`，避免系统服务未就绪时调用失败
- 「全屏」宽高比选项在部分 ROM（含本机）因构建期开关 `config_appCompatUserAppAspectRatioFullscreenIsEnabled=false` 不会显示，其余选项（半屏/设备宽高比/16:9/4:3/3:2）正常
- `ro.sf.lcd_density` 的 resetprop 生效依赖 ROM 在 `post-fs-data` 之后才初始化显示密度；本机实测有效，其他 ROM 需自测
- 不含内核改动
- 需要 KernelSU / Magisk 提供的 `resetprop`（脚本会依次尝试 `resetprop` 命令、`/data/adb/ksu/bin/resetprop`、`/data/adb/magisk/resetprop`、`/system/bin/resetprop`）

## 项目结构

```
p26-tablet-mode/
├── module/
│   ├── module.prop        # KernelSU 模块信息（id=p26_tablet_mode, v3.2）
│   ├── post-fs-data.sh    # 开机早期 resetprop：机型/build 字段伪装 + ro.sf.lcd_density=384
│   └── boot-completed.sh  # 开机完成后：wm set-letterbox-style 开启「应用宽高比」设置（纯内存 override）
├── dist/
│   ├── p26-tablet-mode-v3.2.zip   # 最新可安装模块
│   └── p26-tablet-mode-v3.1.zip   # 旧版（Pad 5 Pro / Android 16 指纹）
├── build.sh               # 重新打包 dist/*.zip
├── CHANGELOG.md
├── LICENSE
└── README.md
```

## 自定义

编辑 `module/post-fs-data.sh`：

- **密度**：改 `set_prop "ro.sf.lcd_density" "384"`（`1440 / density × 160 ≥ 600`，即 `density ≤ 384`）
- **伪装机型**：改 `FP` 指纹、型号/设备名与 build 字段
- **不需要机型伪装**：删掉第 1–4 段，只保留 `ro.sf.lcd_density` 即可获得纯大屏模式
- **不需要应用宽高比开关**：删掉 `module/boot-completed.sh`，并从 `build.sh` 的 `FILES` / Python 列表里移除它后重新打包；模块将只做密度与身份伪装

改完执行 `sh build.sh` 重新打包。

## 构建

```sh
sh build.sh
```

脚本会把 `module/` 下的文件放到 zip 根目录（`module.prop`、`post-fs-data.sh`、`boot-completed.sh`），输出到 `dist/p26-tablet-mode-v<version>.zip`。`.sh` 会带可执行权限（755），注意保持脚本为 LF 换行。

## 变更日志

见 [CHANGELOG.md](CHANGELOG.md)。

## 许可证

[MIT](LICENSE)
