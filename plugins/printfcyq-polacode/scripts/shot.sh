#!/bin/sh
# Polacode for Winc — 用 silicon 把代码渲染成 PNG 截图(纯编辑器内,macOS/Linux,兼容 WSL 与 SSH 远程主机)。
#
# 编辑器内模式(Winc 调用,stdin 为当前选区,无选区时为光标所在行):
#   shot.sh preview <来源路径> <预览目录> <主题> <固定文件名> <另存为路径> <选区位置 L1:C1:L2:C2>
#     → 渲染到固定文件,由 Winc 以图片标签页打开(预览);无选区时渲染整个文件
#   shot.sh save <来源路径> <输出目录> <主题> <> <> <选区位置 L1:C1:L2:C2>
#     → 时间戳命名保存(下载文件夹或设置目录)并用系统看图程序打开
# silicon 直连模式(保留给测试):
#   shot.sh <file|selection|stdin|clipboard> <来源路径> <输出目录> <主题> <固定文件名> <另存为路径>
# 环境变量(由 Winc 从插件设置展开):
#   POLA_PADDING / POLA_BG / POLA_TRANSPARENT / POLA_RATIO / POLA_CONTROLS

set -eu

die() {
  printf '%s\n' "$1" >&2
  exit 1
}

# 消息跟随系统语言(中文 / 英文)
case "${LC_ALL:-${LANG:-C}}" in
  *zh*)
    MSG_ARGS7="Polacode: 参数不足(需要 7 个参数)。"
    MSG_ARGS6="Polacode: 参数不足(需要 6 个参数)。"
    MSG_NO_NAME="Polacode: 缺少预览文件名。"
    MSG_NO_SAVE="Polacode: 当前文件尚未保存,请先保存再截图。"
    MSG_NO_FILE="Polacode: 找不到文件 "
    MSG_SEL_FAIL="Polacode: 读取选区失败。"
    MSG_BAD_MODE="Polacode: 未知模式 "
    MSG_NO_OUT="Polacode: 无法生成输出文件名。"
    MSG_NO_RESIZE="Polacode: 无法测量图片尺寸,已跳过比例适配。"
    MSG_CLIP_XCLIP="Polacode: 无法读取剪贴板(xclip)。"
    MSG_CLIP_WL="Polacode: 无法读取剪贴板(wl-paste)。"
    MSG_CLIP_NONE="Polacode: 无法读取剪贴板(需要 pbpaste / xclip / wl-paste)。"
    MSG_SAVED="已保存:%s"
    MSG_PREVIEW="预览已更新:%s"
    MSG_OPENED_WINC="已通过 winc 命令在编辑器中打开预览。"
    MSG_FALLBACK_HINT="提示:未找到 winc 命令,已用系统看图器打开。在命令面板执行「Shell 命令:安装 winc 命令」后,预览将直接打开到 Winc 编辑器。"
    ;;
  *)
    MSG_ARGS7="Polacode: not enough arguments (7 required)."
    MSG_ARGS6="Polacode: not enough arguments (6 required)."
    MSG_NO_NAME="Polacode: missing preview file name."
    MSG_NO_SAVE="Polacode: the current file is not saved yet - save it before taking a screenshot."
    MSG_NO_FILE="Polacode: file not found: "
    MSG_SEL_FAIL="Polacode: failed to read the selection."
    MSG_BAD_MODE="Polacode: unknown mode "
    MSG_NO_OUT="Polacode: could not generate an output file name."
    MSG_NO_RESIZE="Polacode: could not measure the image size; ratio adaptation skipped."
    MSG_CLIP_XCLIP="Polacode: failed to read the clipboard (xclip)."
    MSG_CLIP_WL="Polacode: failed to read the clipboard (wl-paste)."
    MSG_CLIP_NONE="Polacode: failed to read the clipboard (requires pbpaste / xclip / wl-paste)."
    MSG_SAVED="Saved: %s"
    MSG_PREVIEW="Preview updated: %s"
    MSG_OPENED_WINC="Preview opened in the Winc editor via the winc command."
    MSG_FALLBACK_HINT="Tip: the winc command was not found, so the preview opened in the system viewer. Run 'Shell command: Install winc command' from the command palette to open previews inside the Winc editor."
    ;;
esac

MODE=${1:-}
SRC=${2:-}

tmp=
cleanup() {
  if [ -n "$tmp" ]; then
    rm -f "$tmp"
  fi
}

lang_of() {
  base=${1##*/}
  out=
  case $base in
    *.*) out=${base##*.} ;;
  esac
  if [ -n "$out" ]; then
    out=$(printf '%s' "$out" | tr '[:upper:]' '[:lower:]')
  fi
  printf '%s' "$out"
}

# 输出路径:另存为优先(完整文件路径),否则输出目录 + 文件名(空则时间戳)
resolve_out() {
  _outdir=$1
  _name=$2
  _saveas=$3
  if [ -n "$_saveas" ]; then
    OUT=$_saveas
    case $OUT in
      *.png|*.PNG) ;;
      *) OUT="$OUT.png" ;;
    esac
    return 0
  fi
  if [ -n "$_outdir" ]; then
    DIR=$_outdir
  elif [ -d "${HOME:-.}/Downloads" ]; then
    DIR=$HOME/Downloads
  else
    DIR=${HOME:-.}
  fi
  mkdir -p "$DIR" 2>/dev/null || DIR=.
  if [ -n "$_name" ]; then
    OUT="$DIR/$_name"
    return 0
  fi
  OUT=
  n=1
  while [ "$n" -le 100 ]; do
    stamp=$(date "+%Y-%m-%d %H-%M-%S")
    if [ "$n" -gt 1 ]; then
      stamp="$stamp ($n)"
    fi
    candidate="$DIR/$stamp.png"
    if [ ! -e "$candidate" ]; then
      OUT=$candidate
      return 0
    fi
    n=$((n + 1))
  done
  die "$MSG_NO_OUT"
}

# 渲染参数:R_SRC=代码来源文件 R_LANG=语言标识(空则 silicon 按文件名识别) R_CLIP=1 读剪贴板
render() {
  _ph=$1
  _pv=$2
  set --
  if [ "$R_CLIP" = 1 ]; then
    set -- --from-clipboard -l "$R_LANG"
  else
    if [ -n "$R_LANG" ]; then
      set -- -l "$R_LANG"
    fi
    set -- "$@" "$R_SRC"
  fi
  if [ -n "$THEME" ]; then
    set -- "$@" --theme "$THEME"
  fi
  set -- "$@" --pad-horiz "$_ph" --pad-vert "$_pv"
  if [ "$TRANSPARENT" = true ]; then
    set -- "$@" --background '#fff0'
  elif [ -n "$BGCOLOR" ]; then
    set -- "$@" --background "$BGCOLOR"
  fi
  if [ "$CONTROLS" = true ]; then
    set -- "$@" --no-window-controls
  fi
  set -- "$@" -o "$OUT"
  silicon "$@"
}

# 测量 PNG 尺寸,输出 "宽 高"(sips / ImageMagick identify / file 依次尝试)
get_size() {
  if command -v sips >/dev/null 2>&1; then
    _w=$(sips -g pixelWidth "$1" 2>/dev/null | awk '/pixelWidth/{print $2}')
    _h=$(sips -g pixelHeight "$1" 2>/dev/null | awk '/pixelHeight/{print $2}')
    if [ -n "$_w" ] && [ -n "$_h" ]; then
      printf '%s %s\n' "$_w" "$_h"
      return 0
    fi
  fi
  if command -v identify >/dev/null 2>&1; then
    _wh=$(identify -format '%w %h' "$1" 2>/dev/null)
    if [ -n "$_wh" ]; then
      printf '%s\n' "$_wh"
      return 0
    fi
  fi
  _wh=$(file -b "$1" 2>/dev/null | sed -n 's/.*PNG image data, \([0-9][0-9]*\) x \([0-9][0-9]*\).*/\1 \2/p')
  if [ -n "$_wh" ]; then
    printf '%s\n' "$_wh"
    return 0
  fi
  return 1
}

# ---------------- 编辑器内模式:preview / save ----------------
case $MODE in
  preview|save)
    OUTDIR=${3:-}
    THEME=${4:-}
    NAME=${5:-}
    SAVEAS=${6:-}
    SELPOS=${7:-}
    [ $# -ge 7 ] || die "$MSG_ARGS7"

    TRANSPARENT=${POLA_TRANSPARENT:-false}
    CONTROLS=${POLA_CONTROLS:-false}
    BG_PRESET=${POLA_BG_PRESET:-}
    BG_CUSTOM=${POLA_BG_CUSTOM:-}
    case $BG_PRESET in
      custom) BGCOLOR=${BG_CUSTOM:-#ffffff} ;;
      ""|*) BGCOLOR=$BG_PRESET ;;
    esac
    RATIO=${POLA_RATIO:-auto}
    PH=${POLA_PADDING:-80}
    case $PH in
      ''|*[!0-9]*) PH=80 ;;
    esac
    PV=$PH

    if [ "$MODE" = "preview" ] && [ -z "$NAME" ]; then
      die "$MSG_NO_NAME"
    fi

    tmp=$(mktemp)
    trap cleanup EXIT

    # 无选区时 Winc 的选区起止行列都等于光标位置 → 渲染整个文件;否则按行截取选区
    L1=${SELPOS%%:*}
    _rest=${SELPOS#*:}
    C1=${_rest%%:*}
    _rest=${_rest#*:}
    L2=${_rest%%:*}
    C2=${_rest##*:}
    if [ "$L1" = "$L2" ] && [ "$C1" = "$C2" ]; then
      USESEL=0
    else
      USESEL=1
    fi

    if [ "$USESEL" = 1 ]; then
      if [ -z "$SRC" ]; then
        die "$MSG_NO_SAVE"
      fi
      [ -f "$SRC" ] || die "$MSG_NO_FILE$SRC"
      if [ "$L1" -gt "$L2" ]; then
        _s=$L1
        L1=$L2
        L2=$_s
      fi
      # 按 Winc 报告的起止行截取选区(整行;保存文档后与文件内容一致)
      sed -n "${L1},${L2}p" "$SRC" > "$tmp" || die "$MSG_SEL_FAIL"
      R_SRC=$tmp
      R_LANG=$(lang_of "$SRC")
      if [ -z "$R_LANG" ]; then
        R_LANG=txt
      fi
    else
      if [ -z "$SRC" ]; then
        die "$MSG_NO_SAVE"
      fi
      [ -f "$SRC" ] || die "$MSG_NO_FILE$SRC"
      R_SRC=$SRC
      R_LANG=
    fi
    R_CLIP=0

    resolve_out "$OUTDIR" "$NAME" "$SAVEAS"
    render "$PH" "$PV"

    # 比例适配:只放大不裁剪,按需要的额外边距重新渲染一次(保持透明度)
    if [ -n "$RATIO" ] && [ "$RATIO" != "auto" ]; then
      if size=$(get_size "$OUT"); then
        w=${size% *}
        h=${size#* }
        calc=$(awk -v w="$w" -v h="$h" -v r="$RATIO" 'BEGIN{
          n = split(r, a, ":")
          if (n != 2 || a[1] <= 0 || a[2] <= 0) { print "0 0"; exit }
          t = a[1] / a[2]
          c = w / h
          nw = w
          nh = h
          if (c > t + 0.002) {
            nh = int(w / t)
            if (nh * t < w) nh++
          } else if (c < t - 0.002) {
            nw = int(h * t)
            if (nw < h * t) nw++
          }
          print nw - w, nh - h
        }')
        eh=${calc% *}
        ev=${calc#* }
        if [ "$eh" -gt 0 ] || [ "$ev" -gt 0 ]; then
          ph2=$((PH + (eh + 1) / 2))
          pv2=$((PV + (ev + 1) / 2))
          render "$ph2" "$pv2"
        fi
      else
        printf '%s\n' "$MSG_NO_RESIZE" >&2
      fi
    fi

    # 预览:优先 winc 命令行打开到正在运行的 Winc;不可用时回退系统看图器并提示
    if [ "$MODE" = "preview" ]; then
      opened=0
      if command -v winc >/dev/null 2>&1; then
        if winc "$OUT" >/dev/null 2>&1; then
          opened=1
          printf '%s\n' "$MSG_OPENED_WINC"
        fi
      fi
      if [ "$opened" = 0 ]; then
        if command -v open >/dev/null 2>&1 && [ "$(uname -s)" = Darwin ]; then
          open "$OUT" >/dev/null 2>&1 || true
        elif command -v xdg-open >/dev/null 2>&1; then
          xdg-open "$OUT" >/dev/null 2>&1 || true
        fi
        printf '%s\n' "$MSG_FALLBACK_HINT"
      fi
      printf "$MSG_PREVIEW\n" "$OUT"
    else
      case $(basename "$OUT") in
        .*) ;;
        *)
          if command -v open >/dev/null 2>&1 && [ "$(uname -s)" = Darwin ]; then
            open "$OUT" >/dev/null 2>&1 || true
          elif command -v xdg-open >/dev/null 2>&1; then
            xdg-open "$OUT" >/dev/null 2>&1 || true
          fi
          ;;
      esac
      printf "$MSG_SAVED\n" "$OUT"
    fi
    exit 0
    ;;
esac

# ---------------- silicon 直连模式(保留) ----------------

OUTDIR=${3:-}
THEME=${4:-}
NAME=${5:-}
SAVEAS=${6:-}

[ $# -ge 6 ] || die "$MSG_ARGS6"

TRANSPARENT=${POLA_TRANSPARENT:-false}
CONTROLS=${POLA_CONTROLS:-false}
BG_PRESET=${POLA_BG_PRESET:-}
BG_CUSTOM=${POLA_BG_CUSTOM:-}
case $BG_PRESET in
  custom) BGCOLOR=${BG_CUSTOM:-#ffffff} ;;
  ""|*) BGCOLOR=$BG_PRESET ;;
esac
RATIO=${POLA_RATIO:-auto}
PH=${POLA_PADDING:-80}
case $PH in
  ''|*[!0-9]*) PH=80 ;;
esac
PV=$PH

if [ "$MODE" = "file" ] && [ -z "$SRC" ]; then
  die "$MSG_NO_SAVE"
fi

# 语言识别:file 模式由 silicon 按扩展名识别;stdin/selection/clipboard 用来源文件扩展名
R_CLIP=0
case $MODE in
  file)
    R_SRC=$SRC
    R_LANG=
    ;;
  selection|stdin)
    tmp=$(mktemp)
    trap cleanup EXIT
    cat > "$tmp"
    R_SRC=$tmp
    R_LANG=$(lang_of "$SRC")
    [ -n "$R_LANG" ] || R_LANG=txt
    ;;
  clipboard)
    tmp=$(mktemp)
    trap cleanup EXIT
    if command -v pbpaste >/dev/null 2>&1; then
      pbpaste > "$tmp"
    elif command -v xclip >/dev/null 2>&1; then
      xclip -selection clipboard -o > "$tmp" 2>/dev/null || die "$MSG_CLIP_XCLIP"
    elif command -v wl-paste >/dev/null 2>&1; then
      wl-paste > "$tmp" 2>/dev/null || die "$MSG_CLIP_WL"
    else
      die "$MSG_CLIP_NONE"
    fi
    R_SRC=$tmp
    R_LANG=$(lang_of "$SRC")
    [ -n "$R_LANG" ] || R_LANG=txt
    ;;
  *)
    die "$MSG_BAD_MODE$MODE"
    ;;
esac

resolve_out "$OUTDIR" "$NAME" "$SAVEAS"
render "$PH" "$PV"

if [ -n "$RATIO" ] && [ "$RATIO" != "auto" ]; then
  if size=$(get_size "$OUT"); then
    w=${size% *}
    h=${size#* }
    calc=$(awk -v w="$w" -v h="$h" -v r="$RATIO" 'BEGIN{
      n = split(r, a, ":")
      if (n != 2 || a[1] <= 0 || a[2] <= 0) { print "0 0"; exit }
      t = a[1] / a[2]
      c = w / h
      nw = w
      nh = h
      if (c > t + 0.002) {
        nh = int(w / t)
        if (nh * t < w) nh++
      } else if (c < t - 0.002) {
        nw = int(h * t)
        if (nw < h * t) nw++
      }
      print nw - w, nh - h
    }')
    eh=${calc% *}
    ev=${calc#* }
    if [ "$eh" -gt 0 ] || [ "$ev" -gt 0 ]; then
      ph2=$((PH + (eh + 1) / 2))
      pv2=$((PV + (ev + 1) / 2))
      render "$ph2" "$pv2"
    fi
  else
    printf '%s\n' "$MSG_NO_RESIZE" >&2
  fi
fi

case $(basename "$OUT") in
  .*) ;;
  *)
    if command -v open >/dev/null 2>&1 && [ "$(uname -s)" = Darwin ]; then
      open "$OUT" >/dev/null 2>&1 || true
    elif command -v xdg-open >/dev/null 2>&1; then
      xdg-open "$OUT" >/dev/null 2>&1 || true
    fi
    ;;
esac

printf "$MSG_SAVED\n" "$OUT"
