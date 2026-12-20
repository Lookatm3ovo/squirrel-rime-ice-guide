# macOS 鼠须管（Squirrel）+ 雾凇拼音（rime-ice）部署与使用指南

一套面向 macOS 的离线中文输入法配置方案：以 **鼠须管（Squirrel）** 作为输入法引擎，搭配 **雾凇拼音（rime-ice）** 词库与方案，默认按贴近 Windows 微软拼音并兼顾 macOS 习惯调优（横排候选、左 `Shift` 切中英、每页 7 词、同时支持 `-` / `=` 与 `[` / `]` 翻页、跟随系统深浅色），也完整说明了如何改成接近苹果原生输入法或其他个人习惯。

本方案全程在本地运行，不上传打字数据，无需关闭系统 SIP，也支持无 Homebrew 环境部署。

## 仓库文件

| 文件 | 用途 |
| --- | --- |
| `README.md` | 完整的人类阅读版部署、定制、排障与使用说明（本文档） |
| `install_rime_squirrel.sh` | macOS 安装与配置脚本（幂等，默认不覆盖已有的 `*.custom.yaml` 和用户词库） |
| `AGENT_PROMPT.md` | 可直接复制发给 AI Coding Agent 的一键部署提示词与安全约束 |

---

## 一、环境说明与部署前准备

- **系统与架构**：适用于 macOS（Apple Silicon `arm64` 与 Intel `x86_64` 均适用）。脚本自动兼容 `/opt/homebrew/bin/brew` 和 `/usr/local/bin/brew`。
- **必备工具**：`git` 和 `rsync`（macOS 通常自带；若提示缺 `git`，先执行 `xcode-select --install`）。
- **Homebrew 可选**：
  - 有 Homebrew：脚本会自动执行 `brew install --cask squirrel-app`（注意旧名 `squirrel` 已更名为 `squirrel-app`）。
  - 没有 Homebrew：先用脚本的 `--config-only` 参数把配置部署进 `~/Library/Rime`，再手动下载安装官方 `.pkg` 包。
- **网络与代理**：脚本需要从 GitHub 克隆 `iDvel/rime-ice`。直连慢或超时时，可通过 `--proxy` 为单次 `git clone` 指定代理，不会修改全局 git 配置。
- **旧配置保护**：如果 `~/Library/Rime` 已存在且非空，脚本会先整份备份为 `~/Library/Rime.backup.时间戳`，再用 `rsync`（不带 `--delete`）同步上游文件，保留你已有的 `*.custom.yaml`、`*.userdb/`、`sync/`、`installation.yaml` 与 `user.yaml`。

> **版本参考（2026 年实测基线）**：本文实测环境为 `macOS 26.6 (arm64)`、`Squirrel 1.1.2`（内置 `librime 1.16.0`），对应 `iDvel/rime-ice` 的 `squirrel.yaml` 中 `config_version: '2026-01-31'`。如果上游更新，请以官方仓库说明为准。

---

## 二、快速部署

### 方式 A：使用脚本部署（推荐）

#### 1. 有 Homebrew（一步到位）

默认部署 **雾凇全拼**（`rime_ice`）：

```bash
bash install_rime_squirrel.sh
```

常用参数组合：

```bash
# 直接启用微软双拼（其他可用方案 ID 见第六节）
bash install_rime_squirrel.sh --schema double_pinyin_mspy

# 仅对本次拉取走本地代理
bash install_rime_squirrel.sh --proxy http://127.0.0.1:7890

# 强制覆盖已有的 default.custom.yaml 和 squirrel.custom.yaml
bash install_rime_squirrel.sh --overwrite-custom

# 查看帮助
bash install_rime_squirrel.sh --help
```

#### 2. 没有 Homebrew（分两步走）

第一步：先部署 `~/Library/Rime` 配置与词库（无需管理员权限）：

```bash
bash install_rime_squirrel.sh --config-only
```

第二步：下载并安装最新官方 `Squirrel-*.pkg`（需要输入一次 Mac 管理员密码）：

```bash
# 方式 1：直接去浏览器下载最新 .pkg 并双击安装
# https://github.com/rime/squirrel/releases/latest

# 方式 2：终端通过重定向获取最新版本号并下载（避免 api.github.com 未认证限流）
TAG="$(curl -sSI https://github.com/rime/squirrel/releases/latest | awk 'BEGIN{IGNORECASE=1}/^location:/{print $2}' | tr -d '\r' | sed 's|.*/||')"
curl -fL "https://github.com/rime/squirrel/releases/download/${TAG}/Squirrel-${TAG}.pkg" -o "$HOME/Downloads/Squirrel-${TAG}.pkg"
sudo installer -pkg "$HOME/Downloads/Squirrel-${TAG}.pkg" -target /
```

安装完成后，再重跑一次脚本（不加 `--config-only`），让脚本自动完成 LaunchServices 检查、预编译和重新部署；也可以直接看下面的“首次激活输入法”。

### 方式 B：纯手动部署

1. 安装鼠须管：有 Homebrew 运行 `brew install --cask squirrel-app`，否则下载安装官方 `Squirrel-*.pkg`。
2. 克隆雾凇拼音到临时目录：
   ```bash
   git clone --depth=1 https://github.com/iDvel/rime-ice.git /tmp/rime-ice
   ```
3. 如 `~/Library/Rime` 非空，先备份，再同步（排除无关与个人文件）：
   ```bash
   mkdir -p "$HOME/Library/Rime"
   rsync -a \
     --exclude='.git/' --exclude='.github/' --exclude='.gitignore' \
     --exclude='LICENSE' --exclude='README.md' --exclude='others/' \
     --exclude='*.custom.yaml' --exclude='*.userdb/' \
     --exclude='build/' --exclude='sync/' \
     --exclude='installation.yaml' --exclude='user.yaml' \
     /tmp/rime-ice/ "$HOME/Library/Rime/"
   rm -rf /tmp/rime-ice
   ```
4. 在 `~/Library/Rime/` 下新建 `default.custom.yaml` 和 `squirrel.custom.yaml`（示例见本文第六节，或直接抄 `install_rime_squirrel.sh` 中的默认补丁）。
5. 预编译检查：
   ```bash
   cd "$HOME/Library/Rime" && "/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --build
   ```

---

## 三、首次激活输入法（必做）

macOS 安装输入法 `.pkg` 后要求重新登录账号，系统才会完整刷新输入法列表。

1. **退出登录并重新登录（或直接重启）**：
   - 先保存正在编辑的文档（会关闭当前打开的应用窗口）。
   - 点击屏幕左上角苹果图标 → **「退出登录 “你的用户名”…」**（注意不是「锁定屏幕」，锁屏不会刷新输入法列表）。
   - 弹窗中可勾选「重新登录时重新打开窗口」。
   - 重新输入密码进入桌面。
2. **在系统设置中添加鼠须管**：
   - 打开「系统设置 → 键盘 → 文字输入 → 输入法 → 编辑… → +」。
   - 左侧选 **「简体中文」**，右侧找到 **「鼠鬚管」**（中文界面下常显示为繁体“鬚”，也可搜索 `Squirrel`），点击「添加」。
   - 建议暂时保留系统自带 `ABC` 和原生拼音作为兜底，确认用顺后再决定是否移除原生拼音。
3. **切换并重新部署**：
   - 在右上角菜单栏切换到鼠须管，点击菜单里的 **「重新部署」**，等待几秒词库加载完成即可输入。

> **关于 macOS 命令行启用**：鼠须管虽然带 `--register-input-source` / `--enable-input-source` / `--select-input-source` 参数，但在部分 macOS 版本（例如实测的 `macOS 26.6`）上，即使命令行输出 `User already enabled`，`AppleEnabledInputSources` 清单里仍可能没有出现它；如遇到切换或找不到的问题，请按第七节排查 `LaunchServices` 并在系统设置界面手动「添加」一次。

---

## 四、验证部署是否成功

运行下面三条命令，可以确认配置是否真正合入并加载：

```bash
# 1. 检查鼠须管进程是否在运行（切换到鼠须管或手动启动后应有输出）
pgrep -fl Squirrel

# 2. 检查编译后的全局配置（应能看到 schema_list、page_size 和 ascii_composer）
grep -nE '^(schema_list|menu|ascii_composer):|  - schema:|  page_size:|  good_old_caps_lock:|  switch_key:|    (Caps_Lock|Shift_L|Shift_R|Control_L|Control_R):' "$HOME/Library/Rime/build/default.yaml"

# 3. 检查编译后的前端样式（需要鼠须管进程启动并执行过一次「重新部署」后才会生成）
grep -nE '^(config_version|style):|  (color_scheme|color_scheme_dark|candidate_list_layout|inline_preedit|font_point):' "$HOME/Library/Rime/build/squirrel.yaml"
```

查看运行日志（如有报错优先看 `WARNING` 或 `ERROR`）：

```bash
find "${TMPDIR:-/tmp}" -maxdepth 2 -name 'rime.squirrel*' 2>/dev/null
```

正常现象提示（不是故障）：
- 执行 `Squirrel --build` 时出现 `User notification authorization error: Notifications are not allowed for this application`，只是它尝试发送“部署完成”通知被系统拒绝，不影响编译。
- 刚启动鼠须管还未执行首次部署时，日志里可能有一条 `nonexistent config file '.../build/squirrel.yaml'` 的 `WARNING`，部署完成后即会生成并加载。
- 确认 `~/Library/Rime/build/` 中已生成 `default.yaml`、`squirrel.yaml`、`rime_ice.schema.yaml`、`rime_ice.table.bin`（约 60 MB）以及 `melt_eng.*`、`radical_pinyin.*` 即表示部署正常。

---

## 五、鼠须管 + 雾凇拼音使用说明

### 1. 日常快捷键（以本脚本默认配置为准）

| 操作 | 快捷键 | 说明 |
| --- | --- | --- |
| 中英文切换 | 左 `Shift` | 按本脚本默认为 `commit_code`：将未选完的拼音原样上屏并切到英文 |
| 右 `Shift` | 无动作（`noop`） | 防止误触；需要时可在 `default.custom.yaml` 中改回 |
| 大写锁定 | `Caps Lock` | 默认保留系统原本的大小写锁定行为 |
| 上一页 / 下一页 | `-` / `=`、`[` / `]` 或 `PageUp` / `PageDown` | 默认每页横排 7 个候选词；已解除雾凇默认 `[` / `]` 与「以词定字」的按键冲突（详见第六节） |
| 方案选单 | `F4` / `Control + \`` / `Control + Shift + \`` | 切换输入方案、简繁、Emoji、中英标点、全半角、辅码单字模式 |
| 快切中英标点 | `Control + Shift + 3` | 中英文标点快速切换 |
| 快切简繁 | `Control + Shift + 4` | 简体 / 繁体快速切换 |
| 调整拼音内光标 | `Tab` / `Shift + Tab` 或 `Option + ←/→` | 在未上屏拼音串内移动选词位置 |
| 删除学歪的自造词 | MacBook 键盘：`Shift + Fn + Delete`<br>外接带独立 `Del` 键键盘：`Shift + Delete` 或 `Control + Delete` | 仅能删除用户自造词或动态调频词，不能删除核心静态词库中的固有词 |

> 按键名中的 `` ` `` 指键盘左上角 `Esc` 下方的反引号 / 波浪键。

### 2. 雾凇拼音内置快捷功能

以下触发词均来自雾凇拼音默认 `rime_ice.schema.yaml`：

| 功能 | 输入方式 | 示例 |
| --- | --- | --- |
| 日期 | `rq` | `2026-12-21` 等多种格式 |
| 时间 | `sj` | 当前时间 |
| 星期 | `xq` | 星期一等 |
| ISO 日期时间 | `dt` | `2026-12-21T00:00:00+08:00` |
| 时间戳 | `ts` | Unix 时间戳 |
| 特殊符号 / 序号 | `v` + 数字或字母缩写 | 如 `v1`、`vsz`（骰子）、`vxh`（星号）、`vxzm`（星座名）等，详见 `symbols_v.yaml` |
| 拆字反查生僻字 | `uU` + 部件拼音 | 如 `uUrenmu` |
| 数字转中文大写金额 | `R` + 数字 | 如 `R123.45` |
| 公历转农历 | `N` + 8 位日期数字 | 如 `N20261221` |
| 简易计算器 | `cC` + 算式 | 如 `cC1+2*3` |
| Unicode 字符输入 | `U` + 十六进制编码 | 如 `U4e2d` |
| 辅码筛字 | 拼音后接 `` ` `` + 辅码 | 缩小同音字候选范围 |
| 中英混输 / Emoji | 直接打英文或中文词 | Emoji 默认开启；不想看到可在 `F4` 选单关闭 |

### 3. 核心维护原则：就认 3 个文件 + 1 个动作

- `~/Library/Rime/default.custom.yaml`：管理输入方案、每页候选数、中英切换键、翻页键与快捷键。
- `~/Library/Rime/squirrel.custom.yaml`：管理皮肤、横竖排、字号、字体、特定 App 默认英文。
- `~/Library/Rime/custom_phrase.txt`：管理置顶常用短语（邮箱、地址、缩写等）。
- **每次修改任何配置文件后，必须点击菜单栏鼠须管图标里的「重新部署」**（或执行 `"/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --reload`），否则改动不会生效。

---

## 六、进阶定制（覆盖常见未默认开启的需求）

> **Rime 补丁写法铁律**：在 `*.custom.yaml` 中尽量使用斜杠路径（如 `style/font_point: 16`），避免直接写 `style:` 子块把上游 `squirrel.yaml` 中的其他默认字段整块覆盖丢失。

### 1. 苹果原生习惯 vs 微软拼音习惯

本脚本默认按接近 Windows 微软拼音的习惯设置。如果你已经习惯苹果原生输入法，对照下表在 `default.custom.yaml` 中调整即可：

| 习惯项 | 本脚本默认（偏微软） | 更接近苹果原生 |
| --- | --- | --- |
| 切中英文 | 左 `Shift`（`commit_code`），`Caps Lock` 保持大写锁定 | `Caps Lock` 切中英（见下方说明） |
| 翻页键 | `-` / `=`、`[` / `]`、`PageUp` / `PageDown` | 已默认兼容苹果原生 `[` / `]`（慎用 `,` / `.`，会与标点上屏冲突） |
| 每页候选数 | `7` | `5` 或 `9` |
| Emoji / `v` 等快捷前缀 | 开启 | 按需在 `rime_ice.custom.yaml` 中关闭 |

关于 **`Caps Lock` 切中英文** 的双层机制（最容易混淆）：
- **系统级**：macOS「系统设置 → 键盘 → 文字输入 → 输入法 → 编辑…」里的「使用大写锁定键切换『ABC』输入法」，是在 **`ABC` 和 `鼠须管` 两个输入法之间**切换。
- **Rime 内部**：`default.custom.yaml` 里的 `ascii_composer/good_old_caps_lock: false`，是在 **鼠须管内部** 切换中英文状态。
- 两者不要混用冲突；如果你已经开了 macOS 系统级 `Caps Lock` 切换，通常保持 `good_old_caps_lock: true` 反而更稳。

`ascii_composer/switch_key` 可选动作含义：
- `commit_code`：把未选完的原始拼音直接上屏并切英文（接近 Windows 微软拼音）
- `commit_text`：把当前高亮候选词上屏并切英文
- `clear`：清空未上屏拼音并切英文
- `inline_ascii`：进入临时英文模式，按回车回到中文
- `noop`：不响应切换

关于 **`[` / `]` 翻页与「以词定字」的冲突（默认已处理）**：
- 雾凇拼音默认把 `[`（`bracketleft`）和 `]`（`bracketright`）绑给了 `lua_processor@*select_character`（以词定字：上屏当前候选词的首字/尾字）。
- 在 `rime_ice.schema.yaml` 的 `processors` 列表中，`select_character` 排在 `key_binder` **前面**，因此**只追加 `key_binder/bindings/+:` 是不生效的**，按键会被以词定字截胡。
- 本脚本默认同时写入了置空配置（`when: has_menu` 保证第一页按 `[` 不会把候选词和 `【` 一起顶上屏；没有候选框时仍可正常输入 `【` 和 `】`）：

```yaml
  key_binder/select_first_character: ""
  key_binder/select_last_character: ""
  key_binder/bindings/+:
    - { when: has_menu, accept: bracketleft, send: Page_Up }
    - { when: has_menu, accept: bracketright, send: Page_Down }
```

- **代价与恢复方法**：这样只是清空了触发按键（`select_character.lua` 功能代码本身仍在，没有删除），用来给 `[` / `]` 翻页让路。如果你想恢复「以词定字」：
  - 方案 1（通用推荐）：把上面两项改为不常用组合键，例如 `"Control+bracketleft"` / `"Control+bracketright"`（注意：如果你常在终端里用 Vim，`Ctrl + [` 会与 `Esc` 冲突，请换其他组合键）。
  - 方案 2（个人折中，不适合做仓库默认）：如果你确定自己只用 `[` / `]` 翻页、从不按 `-` / `=` 翻页，也可以把两项改为 `"minus"` / `"equal"`，并自行移除 `default.yaml` 继承来的 `-` / `=` 翻页（避免冲突歧义）。仓库默认不这么改，是因为绝大多数用户都有 `-` / `=` 翻页的肌肉记忆。
- 若觉得第一页按 `[` 就该直接上屏 `【`，把 `bracketleft` 那行的 `has_menu` 改为 `paging` 即可。
- 提醒：`comma` / `period`（`,` / `.`）绑定翻页后，在候选菜单出现时按逗号句号会翻页而不是上屏标点，容易误按，建议保留 `-`/`=` 和 `[`/`]` 即可。注意必须使用 `key_binder/bindings/+:`（追加）而非 `key_binder/bindings:`（整表覆盖）。

### 2. 切换双拼或启用多个方案

雾凇拼音仓库自带的方案 ID：

| 方案 ID | 说明 |
| --- | --- |
| `rime_ice` | 雾凇全拼（默认） |
| `double_pinyin` | 自然码双拼 |
| `double_pinyin_abc` | 智能 ABC 双拼 |
| `double_pinyin_mspy` | 微软双拼 |
| `double_pinyin_sogou` | 搜狗双拼 |
| `double_pinyin_flypy` | 小鹤双拼 |
| `double_pinyin_ziguang` | 紫光双拼 |
| `double_pinyin_jiajia` | 拼音加加双拼 |
| `t9` | 中文九键（依赖 `rime_ice.schema.yaml`，主要给移动端仓输入法 / 元书输入法用） |

修改 `default.custom.yaml` 的 `schema_list` 即可，支持同时启用多个，运行时用 `F4` 或 `Control + \`` 切换：

```yaml
patch:
  schema_list:
    - schema: double_pinyin_mspy
    - schema: rime_ice
```

### 3. 关闭 Emoji 联想或禁用特定快捷前缀

新建 `~/Library/Rime/rime_ice.custom.yaml`（若使用双拼，改成对应方案名，例如 `double_pinyin_mspy.custom.yaml`）：

```yaml
patch:
  # 默认关闭 Emoji 联想（switches 列表中第 4 项，索引从 0 开始：0=ascii_mode 1=ascii_punct 2=traditionalization 3=emoji）
  # 注意：如想靠 F4 选单手动记忆开关，请不要写死 reset，直接在 F4 选单里切一次即可
  switches/@3/reset: 0

  # 若确实撞上日常英文输入，可取消下面注释禁用对应前缀正则（改完请重新部署并实测）
  # recognizer/patterns/punct: ""        # 禁用 v 开头符号输入
  # recognizer/patterns/calculator: ""   # 禁用 cC 开头计算器
```

> 不同版本的雾凇拼音 `switches` 顺序可能微调，修改前建议先看一眼 `~/Library/Rime/rime_ice.schema.yaml` 中 `switches:` 的实际排序。

### 4. 外观皮肤、横竖排、字号与特定 App 默认英文

`squirrel.yaml` 自带的常见内置配色名：`native`（系统原生，跟随深浅色）、`aqua`、`azure`、`luna`、`ink`、`purity_of_form`、`purity_of_form_custom`、`purity_of_essence`、`google`、`clean_white`、`mojave_dark`、`solarized_light`、`solarized_dark`、`apathy`、`dust` 等。

在 `squirrel.custom.yaml` 中按需调整：

```yaml
patch:
  # 浅色 / 深色模式皮肤
  style/color_scheme: native
  style/color_scheme_dark: native

  # 排列方式：linear 横排 | stacked 竖排（旧版 horizontal 已弃用）
  style/candidate_list_layout: linear
  style/inline_preedit: true

  # 字体与字号
  style/font_face: "Avenir"
  style/font_point: 15

  # 让终端、编辑器等默认进入英文模式（先取消注释）
  # app_options/com.apple.Terminal:
  #   ascii_mode: true
  # app_options/com.googlecode.iterm2:
  #   ascii_mode: true
  # app_options/com.microsoft.VSCode:
  #   ascii_mode: true
```

查任意 macOS 应用的 Bundle ID：

```bash
osascript -e 'id of app "WeChat"'
```

如需自定义十六进制颜色皮肤，注意 Rime 默认 `color_format` 为 `abgr`（`0xAABBGGRR`），也可显式写 `color_format: rgba` 或 `argb`，以免红蓝通道写反。

### 5. 自定义短语与置顶候选词

- **`custom_phrase.txt`**（适合邮箱、手机号、长固定短语）：
  - 格式为 `词汇<Tab>编码<Tab>权重`，务必使用真正的 `Tab` 键分隔（不是空格）。
  - 尽量使用非完整拼音缩写（如 `myemail`、`dz`），**不要占用常用完整拼音**，否则会影响该词正常参与自造词记忆。
  - 双拼方案默认读 `custom_phrase_double.txt`，需手动新建并同步调整 `db_name`。
- **`pin_cand_filter`**（适合“某个完整拼音下固定某几个词排第一”）：
  - 在 `rime_ice.custom.yaml` 里配置，格式为 `编码<Tab>字词1<Space>字词2`。

### 6. 叠加万象语法模型提升长句准确率（可选，本次未实测）

`Squirrel 1.1.2` 已自带 `Contents/Frameworks/rime-plugins/librime-octagram.dylib` 插件。如果觉得雾凇拼音静态词库的长句选词还不够聪明，可以叠加万象语法模型（`wanxiang-lts-zh-hans.gram`）：

1. 从上游仓库（如 `amzxyz/RIME-LMDG` 或 `amzxyz/rime-wanxiang` Releases）下载 `wanxiang-lts-zh-hans.gram`，放进 `~/Library/Rime/`。
2. 在 `~/Library/Rime/rime_ice.custom.yaml` 中加入：
   ```yaml
   patch:
     grammar:
       language: wanxiang-lts-zh-hans
       collocation_max_length: 5
       collocation_min_length: 2
     translator/contextual_suggestions: true
     translator/max_homophones: 7
     translator/max_homographs: 7
   ```
3. 重新部署即可。

> 注：以上语法模型挂载配置参考上游社区文档整理，本次部署未实测下载与打字效果；若部署报错请先移除该段配置并查看 `rime.squirrel` 日志。

### 7. 跨设备同步与备份

1. 在 `~/Library/Rime/installation.yaml` 中添加或修改 `sync_dir`（可指向 iCloud Drive、坚果云或本地备份目录）：
   ```yaml
   sync_dir: "/Users/你的用户名/Library/Mobile Documents/com~apple~CloudDocs/RimeSync"
   ```
2. 触发同步：点击菜单栏「同步用户资料」，或执行：
   ```bash
   "/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --sync
   ```
3. **跨平台统一手感**：Windows 上安装小狼毫（Weasel），共用同一套 `default.custom.yaml`（注意前端皮肤 `weasel.custom.yaml` 与 `squirrel.custom.yaml` 不通用）和雾凇词库即可。
4. **隐私提醒**：如果要把自己的 `~/Library/Rime` 备份到 GitHub，务必忽略 `installation.yaml`（含本机唯一 `installation_id`）、`user.yaml`、`build/`、`*.userdb/`、`sync/` 和 `custom_phrase.txt`（如含手机号/地址等私人信息），避免泄露隐私。

### 8. 常见配套工具（按需）

- **按 App 自动切换输入法**：开源工具 [KeyboardHolder](https://github.com/leaves615/KeyboardHolder) 或 Input Source Pro（也可以先用 `squirrel.custom.yaml` 的 `app_options` 解决大半需求）。
- **iPhone / iPad 配套**：App Store 上的仓输入法（Hamster）支持导入同样的 Rime / 雾凇拼音配置。

---

## 七、排障速查表（含真实踩坑记录）

| 症状 | 常见原因 | 解决方法 |
| --- | --- | --- |
| 命令行执行 `--select-input-source` 报错 `Selection fails`，系统设置列表也看不到鼠须管 | `Squirrel.app` 未写入 macOS `LaunchServices` 注册表（`macOS 26.6` 实测遇到） | 执行 `/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "/Library/Input Methods/Squirrel.app"`，然后重开系统设置或再次切换 |
| 命令行 `--enable-input-source` 显示 `User already enabled`，但 `AppleEnabledInputSources` 里没有 | 新版 macOS 系统输入源清单未同步命令行启用结果 | 打开「系统设置 → 键盘 → 文字输入 → 输入法 → 编辑… → +」，手动把「鼠鬚管」添加进列表 |
| `Squirrel --build` 报 `User notification authorization error` | macOS 阻止鼠须管发通知 | 可忽略，不影响编译；想看部署提示可去系统设置「通知」里放开 |
| `spctl --assess` 或 `codesign --verify` 报 `a sealed resource is missing or invalid` | Squirrel 官方 `.pkg` 的安装脚本会在 `Contents/SharedSupport/` 下生成 `build/*.bin`、`installation.yaml`、`user.yaml` | 正常现象；检查关键二进制与 `dylib` 是否均通过 `--validated` 即可，勿手动删改 app 内部文件 |
| 调 `api.github.com` 查最新版本返回 HTTP `403` | GitHub 未认证 API 每小时 60 次限流 | 改走 `curl -sSI https://github.com/rime/squirrel/releases/latest` 读取 `Location` 重定向拿版本号 |
| 刚加完 `[` / `]` 翻页却没反应，反而只上屏了候选词的首字或尾字 | 被雾凇默认排在 `key_binder` 前面的 `lua_processor@*select_character`（以词定字）截胡 | 在 `default.custom.yaml` 中同时设置 `key_binder/select_first_character: ""` 和 `key_binder/select_last_character: ""`（或挪到其他键）后重新部署 |
| 改了 `*.custom.yaml` 但打字没变化 | 忘记重新部署，或 YAML 缩进/键路径写错 | 点菜单栏「重新部署」，再检查 `~/Library/Rime/build/` 对应文件更新时间与 `rime.squirrel` 日志 |
| 某几个错误自造词老排前面 | 动态词频被带歪 | 候选栏选中它，MacBook 键盘按 `Shift + Fn + Delete`（外接带 `Del` 键盘按 `Shift + Delete` 或 `Control + Delete`）删除 |
| 想彻底重置全部个人词频 | 用户词库累积错乱 | 先备份，再退出鼠须管，删除 `~/Library/Rime/*.userdb/` 后重新启动并部署 |
| `brew install --cask squirrel` 找不到包 | Homebrew Cask 已改名 | 改为 `brew install --cask squirrel-app` |

---

## 八、日常维护：更新与卸载

### 更新雾凇拼音词库

直接重跑仓库脚本即可：

```bash
bash install_rime_squirrel.sh
```

脚本会先备份 `~/Library/Rime`，再只覆盖上游词库和方案文件，**不会覆盖**你改过的 `*.custom.yaml`、用户词典 `*.userdb/` 和 `sync/`。更新后点一次「重新部署」。

### 完全卸载鼠须管

1. 切回系统输入法（如 `ABC` 或苹果原生拼音）。
2. 在「系统设置 → 键盘 → 文字输入 → 输入法 → 编辑…」中移除「鼠鬚管」。
3. 退出鼠须管进程并清理文件（确认不需要备份词库后再删 `~/Library/Rime`）：
   ```bash
   "/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --quit || true
   sudo rm -rf "/Library/Input Methods/Squirrel.app"
   rm -rf "$HOME/Library/Rime"
   ```

---

## 九、交给 AI Agent 一键部署

如果你懒得手动敲命令，直接把 [AGENT_PROMPT.md](./AGENT_PROMPT.md) 的内容发给支持终端操作的 AI Coding Agent（例如 Claude Code、Codex、Antigravity 等），它会按顺序先问清你的键位与方案偏好，再安全探测环境、完成部署并逐项验收，同时在涉及管理员密码、删除旧数据或系统设置手动确认时停下来交给你处理。

---

## 参考链接

- [rime/squirrel](https://github.com/rime/squirrel)：macOS 鼠须管官方仓库
- [iDvel/rime-ice](https://github.com/iDvel/rime-ice)：雾凇拼音官方仓库与完整说明
- [amzxyz/rime-wanxiang](https://github.com/amzxyz/rime-wanxiang)：万象拼音与语法模型生态
- [rime/librime](https://github.com/rime/librime)：Rime 核心引擎文档
