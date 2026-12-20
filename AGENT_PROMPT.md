# 给 AI Agent 的一键部署提示词

把下方代码块里的完整内容直接复制发给支持终端操作与文件读写的 AI Coding Agent（如 Antigravity、Claude Code、Codex 等），即可让它按安全流程完成部署、校验与排障。

> **为什么单独准备这一版？** `README.md` 适合人读、方便理解选项和原理；本文件把每一步拆成 Agent 不会跑偏的探测、边界、确认点和验收清单，尤其规避了无 Homebrew、`api.github.com` 限流、`LaunchServices` 未登记、`style:` 整块覆盖等真实踩坑。

---

## 直接复制以下内容发给你的 Agent

````text
请帮我在当前这台 macOS 电脑上安全部署并配置「鼠须管（Squirrel）+ 雾凇拼音（rime-ice）」。

【一、动手前先确认我的偏好】
开始写入配置前，先用简短的一段话向我确认下面几项（我也可以直接回复“全部默认”）：
1. 输入方案：默认 `rime_ice`（雾凇全拼）；或切换双拼（例如 `double_pinyin_mspy` 微软双拼、`double_pinyin_flypy` 小鹤双拼、`double_pinyin` 自然码等）。
2. 中英文切换习惯：
   - 偏微软拼音（默认）：左 `Shift` 原样上屏拼音并切英文（`commit_code`），右 `Shift` 为 `noop`，`Caps Lock` 保留大写锁定（`good_old_caps_lock: true`）。
   - 偏苹果原生：`Caps Lock` 切中英文，并提醒我不要与 macOS 系统设置里「使用大写锁定键切换『ABC』输入法」冲突。
3. 候选框与附加开关：默认横排 `linear`、每页 7 词、字号 15、皮肤 `native`（跟随系统深浅色）、翻页同时支持 `-` / `=` 和苹果原生 `[` / `]`（默认关闭 `[` / `]` 以词定字以避开冲突）、Emoji 开启；要不要改成竖排/其他字号/保留以词定字并挪键、默认关闭 Emoji、或让终端/VS Code 默认英文。
4. 网络情况：拉取 GitHub 是否需要临时代理（如 `http://127.0.0.1:7890`）。

【二、硬性安全边界（必须遵守）】
1. 禁止关闭 macOS SIP，禁止删除或修改苹果原生输入法（`ABC` 和原生简体拼音保留兜底）。
2. 禁止静默覆盖或删除用户已有数据：
   - 若 `~/Library/Rime` 已存在且非空，动手前必须先整份备份为 `~/Library/Rime.backup.<时间戳>`。
   - 用 `rsync -a` 同步雾凇拼音，禁止加 `--delete`，必须排除 `.git/`、`.github/`、`.gitignore`、`LICENSE`、`README.md`、`others/`、`*.custom.yaml`、`*.userdb/`、`build/`、`sync/`、`installation.yaml`、`user.yaml`。
   - 除非我明确要求重置，否则不要覆盖已有的 `*.custom.yaml`。
3. 禁止擅自替我安装 Homebrew、禁止修改全局 git config、禁止绕过管理员密码。若需要安装 `.pkg` 或运行 `sudo`，停下来把官方直链与准确命令交给我本人执行，等我回复完成后再继续。
4. 编写 `*.custom.yaml` 补丁时尽量使用斜杠路径（例如 `style/font_point: 15`、`ascii_composer/switch_key/Shift_L: commit_code`），不要用整块 `style:` 覆盖掉上游默认项。
5. 汇报必须区分“已文件核验 / 已编译通过 / 已运行加载 / 待用户手动确认”，不要把未实测项说成已生效。

【三、执行步骤】
第 1 步：只读环境探测
- 检查 `uname -m`、`sw_vers`、`git`、`rsync`。
- 检查 Homebrew（`command -v brew`、`/opt/homebrew/bin/brew`、`/usr/local/bin/brew`）。
- 检查是否已装 `/Library/Input Methods/Squirrel.app` 或 `~/Library/Input Methods/Squirrel.app`。
- 检查 `~/Library/Rime` 是否存在及是否非空。
- 测试 GitHub 连通性：`git ls-remote --heads https://github.com/iDvel/rime-ice.git main`。

第 2 步：部署雾凇拼音配置到 `~/Library/Rime`
- 如果当前目录已有 `install_rime_squirrel.sh`，先检查脚本参数再按需调用（无 Homebrew 时加 `--config-only`）。
- 否则使用 `mktemp -d` 克隆 `https://github.com/iDvel/rime-ice.git`（`--depth=1`；若需要代理，只对该命令加 `-c http.proxy=... -c https.proxy=...`），校验目标 `${SCHEMA}.schema.yaml` 存在，备份旧目录后用 `rsync -a` 同步，再清理临时目录。
- 按我确认的偏好写入 `~/Library/Rime/default.custom.yaml`、`~/Library/Rime/squirrel.custom.yaml`（如开启 `[` / `]` 翻页，必须同步设置 `key_binder/select_first_character: ""`、`key_binder/select_last_character: ""` 并用 `key_binder/bindings/+:` 追加 `bracketleft`/`bracketright`，因为雾凇的 `lua_processor@*select_character` 排在 `key_binder` 前面会截胡；如有关闭 Emoji 或禁用快捷前缀需求，先核对 `rime_ice.schema.yaml` 中 `switches:` 的实际索引再写 `rime_ice.custom.yaml`）。
- 若我将 `double_pinyin_mspy` 等双拼设为方案，确认 `default.custom.yaml` 的 `schema_list` 正确。

第 3 步：安装鼠须管（Squirrel）本体（若尚未安装）
- 有 Homebrew：执行 `brew install --cask squirrel-app`（注意旧 cask 名 `squirrel` 已更名，不要用旧名）。
- 无 Homebrew：不要调 `api.github.com`（未认证易触发 HTTP 403 限流）。改用重定向获取最新 tag 并给出官方 `.pkg` 下载安装命令让我执行：
  `TAG="$(curl -sSI https://github.com/rime/squirrel/releases/latest | awk 'BEGIN{IGNORECASE=1}/^location:/{print $2}' | tr -d '\r' | sed 's|.*/||')"`
  `curl -fL "https://github.com/rime/squirrel/releases/download/${TAG}/Squirrel-${TAG}.pkg" -o "$HOME/Downloads/Squirrel-${TAG}.pkg" && sudo installer -pkg "$HOME/Downloads/Squirrel-${TAG}.pkg" -target /`
- 安装器若提示 `The install requires logging out now.`，明确提醒我：保存未保存文档，点左上角苹果图标 →「退出登录…」（不要点成「锁定屏幕」），重登后再继续。

第 4 步：注册、预编译与启动
- 确认 `/Library/Input Methods/Squirrel.app` 在 LaunchServices 中已登记：
  `LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"`
  若 `"$LSREGISTER" -dump 2>/dev/null | grep -i "im\.rime\.inputmethod\.Squirrel" >/dev/null` 不匹配，执行 `"$LSREGISTER" -f "/Library/Input Methods/Squirrel.app"`（避免系统设置看不到或 `--select-input-source` 报 `Selection fails`）。
- 预编译方案与词库：
  `cd "$HOME/Library/Rime" && "/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --build`
- 尝试注册/启用/选择简体输入源并启动部署（若失败勿强改 `com.apple.HIToolbox.plist`）：
  `SQ="/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel"`
  `"$SQ" --register-input-source`
  `"$SQ" --enable-input-source`
  `"$SQ" --select-input-source im.rime.inputmethod.Squirrel.Hans`
  `open "/Library/Input Methods/Squirrel.app"`
  `sleep 2 && "$SQ" --reload`

第 5 步：验收与排障检查
逐项核查并汇报真实输出：
1. `pgrep -fl Squirrel` 是否存在运行中的进程。
2. `defaults read com.apple.HIToolbox AppleSelectedInputSources` 与 `AppleEnabledInputSources`（若 `AppleEnabledInputSources` 中仍没有 `im.rime.inputmethod.Squirrel.Hans`，如实说明，并帮我打开 `x-apple.systempreferences:com.apple.Keyboard-Settings.extension`，指导我在「系统设置 → 键盘 → 文字输入 → 输入法 → 编辑… → + → 简体中文」里手动添加「鼠鬚管」/ `Squirrel`）。
3. 检查 `~/Library/Rime/build/default.yaml`、`~/Library/Rime/build/rime_ice.schema.yaml`（若开启了 `[` / `]` 翻页，确认 `select_first_character` / `select_last_character` 已置空且原有绑定未丢失）和 `~/Library/Rime/build/squirrel.yaml` 中我的补丁键是否已真实合入，以及 `rime_ice.table.bin`（或对应方案产物）是否已生成。
4. 检查 `${TMPDIR:-/tmp}/rime.squirrel/rime.squirrel.WARNING` 或最新日志，区分启动初期 `nonexistent config file build/squirrel.yaml` 与真正的配置错误。

已知正常提示（不要误判成失败）：
- `Squirrel --build` 输出 `User notification authorization error` 只是系统禁止通知，不影响编译。
- `spctl` / `codesign --verify` 提示 `a sealed resource is missing or invalid` 且仅列出 `Contents/SharedSupport/build/`、`installation.yaml`、`user.yaml` 为 `file added`，属于 Squirrel `.pkg` postinstall 正常生成的产物（需确认核心二进制与 dylib 通过验证）。

【四、最终回复内容】
1. 简洁汇总：已装版本、已核验生效的配置项、以及仍需我手动点选或实测的事项。
2. 附上针对我当前配置生成的极简速查：中英切换、翻页、方案选单（`F4` / `Control+\``）、标点/简繁快切、删自造词（MacBook 为 `Shift + Fn + Delete`）、常见前缀（`rq`/`sj`/`xq`/`dt`/`ts`/`v`/`uU`/`R`/`N`/`cC`/`U`/`` ` ``）、以及 3 个维护文件（`default.custom.yaml`、`squirrel.custom.yaml`、`custom_phrase.txt`）和“改完必点重新部署”。
````

---

## 更短的用法（上传到 GitHub 后）

如果使用者已经能直接让 Agent 访问仓库地址或本地克隆目录，也可以只发一句：

```text
请先阅读本仓库的 README.md 和 AGENT_PROMPT.md，按 AGENT_PROMPT.md 的安全边界、偏好确认和验收步骤，帮我在这台 Mac 上部署鼠须管 + 雾凇拼音。
```
