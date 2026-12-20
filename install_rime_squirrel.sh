#!/usr/bin/env bash
# 鼠须管（Squirrel）+ 雾凇拼音（rime-ice）安装与配置脚本（macOS）
#
# 用法：
#   bash install_rime_squirrel.sh [选项]
#
# 选项：
#   --schema <id>        默认输入方案（默认: rime_ice；微软双拼可用 double_pinyin_mspy）
#   --config-only        只拉取并部署 ~/Library/Rime 配置，跳过安装鼠须管
#   --overwrite-custom   覆盖已有的 default.custom.yaml 和 squirrel.custom.yaml
#   --proxy <url>        仅为本次 git clone 使用代理（如 http://127.0.0.1:7890）
#   -h, --help           显示帮助

set -euo pipefail

SCHEMA="rime_ice"
CONFIG_ONLY=false
OVERWRITE_CUSTOM=false
PROXY=""
RIME_DIR="${HOME}/Library/Rime"
REPO_URL="https://github.com/iDvel/rime-ice.git"
FIRST_INSTALL=false

usage() {
  sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
}

log() {
  printf '\n==> %s\n' "$1"
}

warn() {
  printf '警告: %s\n' "$1" >&2
}

die() {
  printf '错误: %s\n' "$1" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --schema)
      [[ $# -ge 2 && -n "$2" ]] || die "--schema 需要指定一个方案 ID"
      SCHEMA="$2"
      shift 2
      ;;
    --config-only)
      CONFIG_ONLY=true
      shift
      ;;
    --overwrite-custom)
      OVERWRITE_CUSTOM=true
      shift
      ;;
    --proxy)
      [[ $# -ge 2 && -n "$2" ]] || die "--proxy 需要指定代理地址"
      PROXY="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "未知参数: $1（用 --help 查看用法）"
      ;;
  esac
done

[[ "$(uname -s)" == "Darwin" ]] || die "此脚本仅适用于 macOS"
command -v git >/dev/null 2>&1 || die "未找到 git，请先安装 Command Line Tools（xcode-select --install）"
command -v rsync >/dev/null 2>&1 || die "未找到 rsync"

# 1. 检测并安装鼠须管（Squirrel）
find_squirrel_app() {
  if [[ -d "/Library/Input Methods/Squirrel.app" ]]; then
    printf '%s\n' "/Library/Input Methods/Squirrel.app"
  elif [[ -d "${HOME}/Library/Input Methods/Squirrel.app" ]]; then
    printf '%s\n' "${HOME}/Library/Input Methods/Squirrel.app"
  fi
}

find_brew() {
  if command -v brew >/dev/null 2>&1; then
    command -v brew
  elif [[ -x "/opt/homebrew/bin/brew" ]]; then
    printf '%s\n' "/opt/homebrew/bin/brew"
  elif [[ -x "/usr/local/bin/brew" ]]; then
    printf '%s\n' "/usr/local/bin/brew"
  fi
}

SQUIRREL_APP="$(find_squirrel_app || true)"
if [[ "$CONFIG_ONLY" == true ]]; then
  log "已指定 --config-only，跳过检测/安装鼠须管"
elif [[ -z "$SQUIRREL_APP" ]]; then
  BREW_BIN="$(find_brew || true)"
  [[ -n "$BREW_BIN" ]] || die "未检测到鼠须管，也没有找到 Homebrew。可先加 --config-only 部署配置，再手动安装 Squirrel（https://github.com/rime/squirrel/releases/latest），或先安装 Homebrew（https://brew.sh）。"
  log "通过 Homebrew 安装鼠须管（squirrel-app）"
  "$BREW_BIN" install --cask squirrel-app
  FIRST_INSTALL=true
  SQUIRREL_APP="$(find_squirrel_app || true)"
else
  log "已检测到鼠须管: ${SQUIRREL_APP}"
fi

# 2. 拉取雾凇拼音到临时目录
TMP_DIR="$(mktemp -d)"
cleanup() {
  if [[ -n "${TMP_DIR:-}" && -d "$TMP_DIR" ]]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT

log "拉取雾凇拼音（iDvel/rime-ice）"
GIT_ARGS=(clone --depth=1 "$REPO_URL" "${TMP_DIR}/rime-ice")
if [[ -n "$PROXY" ]]; then
  git -c "http.proxy=${PROXY}" -c "https.proxy=${PROXY}" "${GIT_ARGS[@]}"
else
  git "${GIT_ARGS[@]}"
fi

if [[ ! -f "${TMP_DIR}/rime-ice/${SCHEMA}.schema.yaml" ]]; then
  die "雾凇拼音仓库里没找到方案文件: ${SCHEMA}.schema.yaml（常见方案：rime_ice、double_pinyin_mspy、double_pinyin_flypy）"
fi

# 3. 备份已有配置（若非空）
if [[ -d "$RIME_DIR" ]] && [[ -n "$(ls -A "$RIME_DIR" 2>/dev/null)" ]]; then
  BACKUP_DIR="${HOME}/Library/Rime.backup.$(date +%Y%m%d_%H%M%S)"
  log "备份现有配置到 ${BACKUP_DIR}"
  cp -R "$RIME_DIR" "$BACKUP_DIR"
fi

# 4. 同步雾凇拼音文件（保留用户词库和个人补丁文件）
mkdir -p "$RIME_DIR"
log "同步雾凇拼音到 ${RIME_DIR}"
rsync -a \
  --exclude='.git/' \
  --exclude='.github/' \
  --exclude='.gitignore' \
  --exclude='LICENSE' \
  --exclude='README.md' \
  --exclude='others/' \
  --exclude='*.custom.yaml' \
  --exclude='*.userdb/' \
  --exclude='build/' \
  --exclude='sync/' \
  --exclude='installation.yaml' \
  --exclude='user.yaml' \
  "${TMP_DIR}/rime-ice/" "${RIME_DIR}/"

# 5. 写入自定义补丁（默认不覆盖已有 *.custom.yaml）
write_default_custom() {
  local target="${RIME_DIR}/default.custom.yaml"
  if [[ -f "$target" && "$OVERWRITE_CUSTOM" != true ]]; then
    log "已存在 ${target}，跳过写入（如需覆盖请加 --overwrite-custom）"
    return
  fi

  log "写入 ${target}（主方案: ${SCHEMA}）"
  cat > "$target" <<EOF
# 由 install_rime_squirrel.sh 生成；修改后请重新部署鼠须管
patch:
  # 启用的输入方案列表（常见 ID：rime_ice 全拼 / double_pinyin_mspy 微软双拼 / double_pinyin_flypy 小鹤双拼）
  schema_list:
    - schema: ${SCHEMA}

  # 每页候选词数量
  menu/page_size: 7

  # 追加苹果原生 [ / ] 翻页键（保留雾凇默认的 - / = 翻页）
  # 注意：雾凇默认把 [ / ] 绑给 lua_processor@*select_character（以词定字），
  #      该 processor 优先级高于 key_binder，必须置空这两个键，否则 [ / ] 翻页会被截胡。
  #      功能代码本身未删；想恢复可改成其他键（如 "Control+bracketleft" / "Control+bracketright"，
  #      注意 Vim 用户会与 Esc 冲突；个人若不用 - / = 翻页也可改成 "minus" / "equal"）。
  key_binder/select_first_character: ""
  key_binder/select_last_character: ""
  key_binder/bindings/+:
    - { when: has_menu, accept: bracketleft, send: Page_Up }
    - { when: has_menu, accept: bracketright, send: Page_Down }

  # Caps Lock 保持系统原本的大小写锁定行为
  ascii_composer/good_old_caps_lock: true

  # 中英文切换按键（贴近 Windows 微软拼音手感）
  # 可选动作：commit_code（原样上屏拼音并切英文）/ commit_text（上屏候选词并切英文）
  #          clear（清空未上屏拼音并切英文）/ inline_ascii（临时英文）/ noop（不切换）
  ascii_composer/switch_key/Shift_L: commit_code
  ascii_composer/switch_key/Shift_R: noop
  ascii_composer/switch_key/Caps_Lock: clear
EOF
}

write_squirrel_custom() {
  local target="${RIME_DIR}/squirrel.custom.yaml"
  if [[ -f "$target" && "$OVERWRITE_CUSTOM" != true ]]; then
    log "已存在 ${target}，跳过写入（如需覆盖请加 --overwrite-custom）"
    return
  fi

  log "写入 ${target}"
  cat > "$target" <<'EOF'
# 由 install_rime_squirrel.sh 生成；修改后请重新部署鼠须管
patch:
  # 跟随 macOS 系统浅色 / 深色模式
  style/color_scheme: native
  style/color_scheme_dark: native

  # 候选词横排（linear=横排，stacked=竖排）
  style/candidate_list_layout: linear

  # 拼音内嵌在输入框中
  style/inline_preedit: true

  # 候选词字号
  style/font_point: 15

  # 需要某些应用默认英文时，取消下面注释并重新部署
  # app_options/com.apple.Terminal:
  #   ascii_mode: true
  # app_options/com.googlecode.iterm2:
  #   ascii_mode: true
  # app_options/com.microsoft.VSCode:
  #   ascii_mode: true
EOF
}

write_default_custom
write_squirrel_custom

# 6. 确保 LaunchServices 已登记鼠须管，并尝试重新部署
if [[ -n "$SQUIRREL_APP" ]]; then
  LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
  if [[ -x "$LSREGISTER" ]]; then
    if ! "$LSREGISTER" -dump 2>/dev/null | grep -i "im\.rime\.inputmethod\.Squirrel" >/dev/null; then
      log "在 LaunchServices 中补充登记鼠须管（避免系统设置/切换找不到）"
      "$LSREGISTER" -f "$SQUIRREL_APP" || warn "lsregister 登记失败，请尝试注销重登后在系统设置手动添加"
    fi
  fi

  SQUIRREL_BIN="${SQUIRREL_APP}/Contents/MacOS/Squirrel"
  if [[ -x "$SQUIRREL_BIN" ]]; then
    log "预编译方案与词库（Squirrel --build）"
    (cd "$RIME_DIR" && "$SQUIRREL_BIN" --build) || warn "命令行预编译失败，请在添加输入源后手动点击「重新部署」"
    log "尝试触发鼠须管重新部署"
    if ! "$SQUIRREL_BIN" --reload; then
      warn "命令行触发重新部署失败，请在添加输入源后从菜单栏手动点击「重新部署」"
    fi
  fi
fi

log "完成"
if [[ -z "$SQUIRREL_APP" ]]; then
  cat <<'EOF'
配置已写入 ~/Library/Rime，但尚未安装鼠须管，还需要：
  1. 下载并安装最新版鼠须管 .pkg：https://github.com/rime/squirrel/releases/latest
  2. 安装后注销并重新登录 macOS（或重启）。
  3. 在「系统设置 → 键盘 → 文字输入 → 输入法 → 编辑 → +」添加「简体中文 → 鼠须管」，切过去后点菜单栏「重新部署」。
EOF
elif [[ "$FIRST_INSTALL" == true ]]; then
  cat <<'EOF'
首次安装鼠须管，还需要手动做 3 步：
  1. 注销并重新登录 macOS（或重启），否则系统输入法列表里可能看不到鼠须管。
  2. 打开「系统设置 → 键盘 → 文字输入 → 输入法 → 编辑 → +」，添加「简体中文 → 鼠须管」。
  3. 切到鼠须管后，点右上角输入法图标里的「重新部署」（等几秒词库编译完即可开打）。
EOF
else
  cat <<'EOF'
如果新配置没立刻生效，点右上角鼠须管图标里的「重新部署」即可。
后续想更新雾凇拼音词库，直接重跑本脚本就行，默认会保留你的 *.custom.yaml 和用户词库。
EOF
fi
