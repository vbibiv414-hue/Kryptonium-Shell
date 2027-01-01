#!/usr/bin/env bash
set -u

REPO="https://github.com/vbibiv414-hue/Kryptonium-Shell.git"
yes=0; sddm_flag=0; deps=1; dry=0
for a in "$@"; do
    case "$a" in
        -y) yes=1 ;;
        --sddm) sddm_flag=1 ;;
        --no-deps) deps=0 ;;
        --dry-run) dry=1 ;;
        *) echo "usage: install.sh [-y] [--sddm] [--no-deps] [--dry-run]"; exit 2 ;;
    esac
done

here="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)"
if [ ! -d "$here/kryptonium" ]; then
    command -v git >/dev/null || { echo "git is needed to fetch Kryptonium"; exit 1; }
    src="${XDG_DATA_HOME:-$HOME/.local/share}/kryptonium-src"
    if [ -d "$src/.git" ]; then git -C "$src" pull -q --ff-only || true
    else git clone -q --depth 1 "$REPO" "$src" || exit 1
    fi
    exec bash "$src/install.sh" "$@"
fi

dst="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/kryptonium"
LOG="$(mktemp /tmp/kryptonium-install.XXXXXX)"
required=(quickshell qt6-5compat qt6-svg python curl pipewire wireplumber libpulse networkmanager bluez util-linux brightnessctl power-profiles-daemon grim slurp wl-clipboard wf-recorder wlr-randr fastfetch cava ttf-jetbrains-mono-nerd python-pillow cliphist satty libnotify zenity qt6-multimedia)
optional=(wlopm wtype noto-fonts-cjk tesseract tesseract-data-eng xdg-utils)
declare -A OPT
for p in "${optional[@]}"; do OPT[$p]=1; done
wm_names=(Hyprland niri mango)
declare -A WMPKG=([Hyprland]=hyprland [niri]=niri [mango]=mangowm)
declare -A WMCMD=([Hyprland]=Hyprland [niri]=niri [mango]=mango)
declare -A WMON
for w in "${wm_names[@]}"; do command -v "${WMCMD[$w]}" >/dev/null 2>&1 && WMON[$w]=1 || WMON[$w]=0; done
[ "${WMON[Hyprland]}${WMON[niri]}${WMON[mango]}" = "000" ] && WMON[Hyprland]=1
EX_SDDM=$sddm_flag; EX_REMBG=0
L=en; UPDATE=0; TOTAL=8
tty=1; [ "$yes" -eq 1 ] && tty=0
if [ "$tty" -eq 1 ]; then exec 3</dev/tty 2>/dev/null || tty=0; fi

declare -A VI=(
    ["Language"]="Ngôn ngữ" ["Welcome"]="Chào mừng" ["Desktop"]="Môi trường" ["Extras"]="Tuỳ chọn thêm"
    ["Packages"]="Gói" ["Review"]="Xem lại" ["Install"]="Cài đặt" ["Done"]="Xong"
    ["Pick the compositors Kryptonium should run on. Enter continues."]="Chọn compositor để chạy Kryptonium. Enter để tiếp tục."
    ["installed"]="đã cài" ["will be installed"]="sẽ được cài"
    ["Login screen theme"]="Màn hình đăng nhập Saturn (SDDM)"
    ["Depth effect (rembg)"]="Hiệu ứng chữ sau chủ thể (rembg)"
    ["Optional extras. Space toggles, Enter continues."]="Tuỳ chọn thêm. Space để bật/tắt, Enter để tiếp tục."
    ["Required packages"]="Gói bắt buộc" ["to install"]="cần cài" ["already there"]="đã có"
    ["Optional packages. Space toggles, Enter continues."]="Gói tuỳ chọn. Space để bật/tắt, Enter để tiếp tục."
    ["Ready. This is what happens when you go on."]="Sẵn sàng. Đây là những gì sẽ xảy ra."
    ["Back"]="Quay lại" ["Update"]="Cập nhật" ["Change the setup"]="Đổi cấu hình"
    ["Update: copies the newest files. Settings stay."]="Cập nhật: chép file mới nhất. Cài đặt giữ nguyên."
    ["Change the setup: go through the choices again."]="Đổi cấu hình: chọn lại từ đầu."
    ["Installing Kryptonium"]="Đang cài Kryptonium" ["Shell files"]="File shell" ["Login theme"]="Theme đăng nhập"
    ["Depth tool"]="Công cụ depth" ["Kryptonium is installed"]="Kryptonium đã cài xong"
    ["Start it now"]="Chạy ngay" ["Restart now"]="Khởi động lại" ["Later"]="Để sau"
    ["up/down move   space toggle   enter next   esc back   q quit"]="↑↓ di chuyển   space bật/tắt   enter tiếp   esc quay lại   q thoát"
    ["It asks for your password once, to install packages."]="Cần mật khẩu một lần để cài gói."
    ["Autostart, add one of these to your compositor config:"]="Tự chạy, thêm một dòng vào config compositor:"
    ["Failed. Log:"]="Lỗi. Xem log:" ["System"]="Hệ thống" ["Processor"]="CPU" ["Graphics"]="Đồ hoạ"
    ["Installed now"]="Đã cài" ["yes"]="có" ["no"]="chưa"
)
t() { if [ "$L" = vi ] && [ -n "${VI[$1]:-}" ]; then printf '%s' "${VI[$1]}"; else printf '%s' "$1"; fi; }

E=$'\e'; B="${E}[1m"; D="${E}[2m"; R="${E}[0m"; AC="${E}[38;5;111m"; GR="${E}[32m"; RD="${E}[31m"
P() { printf '%s%s[K\n' "$1" "$E"; }
fstart() { printf '%s[H' "$E"; }
fend() { printf '%s[J' "$E"; }
cleanup() { printf '%s[?25h%s[?1049l' "$E" "$E"; stty sane 2>/dev/null; }

K=""
key() {
    local k k2=""
    IFS= read -rsn1 -u3 k || { K=q; return; }
    if [ "$k" = "$E" ]; then read -rsn2 -t0.02 -u3 k2 || true; k="$k$k2"; fi
    case "$k" in
        "${E}[A") K=up ;; "${E}[B") K=down ;; "${E}[C") K=right ;; "${E}[D") K=left ;;
        "$E") K=esc ;; "") K=enter ;; " ") K=space ;; q|Q) K=q ;; *) K="$k" ;;
    esac
}
quit() { cleanup; echo "cancelled"; exit 1; }

header() {
    P "${B}${AC}KRYPTONIUM${R}  ${D}$1/$TOTAL${R}  $(t "$2")"
    P "${D}$(printf '%*s' "$(( $(tput cols) - 1 ))" '' | tr ' ' '-')${R}"
    P ""
}
footer() { P ""; P "${D}$(t "up/down move   space toggle   enter next   esc back   q quit")${R}"; }

ITEMS=(); NOTES=(); STATE=(); SEL=0
list_ui() {
    local mode="$1" step="$2" title="$3" intro="$4" n i rows top=0 end mark line
    n=${#ITEMS[@]}; SEL=0
    while :; do
        rows=$(( $(tput lines) - 9 )); [ "$rows" -lt 4 ] && rows=4
        [ "$SEL" -lt "$top" ] && top=$SEL
        [ "$SEL" -ge $(( top + rows - 1 )) ] && top=$(( SEL - rows + 2 ))
        fstart; header "$step" "$title"
        if [ -n "$intro" ]; then
            while IFS= read -r line; do P "$line"; done <<<"$intro"
            P ""
        fi
        end=$(( top + rows - 1 )); [ "$end" -gt "$n" ] && end=$n
        for (( i=top; i<end; i++ )); do
            if [ "$mode" = multi ]; then
                case "${STATE[$i]}" in 1) mark="${GR}[x]${R}" ;; *) mark="[ ]" ;; esac
            else mark=" "; fi
            if [ "$i" -eq "$SEL" ]; then
                P " ${AC}>${R} $mark ${B}${ITEMS[$i]}${R}"
                [ -n "${NOTES[$i]}" ] && P "       ${D}${NOTES[$i]}${R}"
            else P "   $mark ${ITEMS[$i]}"; fi
        done
        footer; fend
        key
        case "$K" in
            up) SEL=$(( (SEL + n - 1) % n )) ;;
            down) SEL=$(( (SEL + 1) % n )) ;;
            space) [ "$mode" = multi ] && STATE[$SEL]=$(( 1 - STATE[SEL] )) ;;
            enter|right) return 0 ;;
            esc|left) return 1 ;;
            q) quit ;;
        esac
    done
}

is_arch=0; command -v pacman >/dev/null 2>&1 && is_arch=1
helper=""; command -v paru >/dev/null 2>&1 && helper=paru
[ -z "$helper" ] && command -v yay >/dev/null 2>&1 && helper=yay
OFFICIAL=(); AUR=(); NEED_OK=1; REQ_HAVE=0; MISSING_NAMES=()
resolve() {
    OFFICIAL=(); AUR=(); NEED_OK=1; REQ_HAVE=0; MISSING_NAMES=()
    [ "$is_arch" -eq 1 ] || return 0
    local list=("${required[@]}") p w
    for p in "${optional[@]}"; do [ "${OPT[$p]}" = 1 ] && list+=("$p"); done
    for w in "${wm_names[@]}"; do [ "${WMON[$w]}" = 1 ] && ! command -v "${WMCMD[$w]}" >/dev/null 2>&1 && list+=("${WMPKG[$w]}"); done
    [ "$EX_SDDM" -eq 1 ] && list+=(sddm)
    [ "$EX_REMBG" -eq 1 ] && list+=(python-pipx)
    for p in "${list[@]}"; do
        if pacman -Qq "$p" >/dev/null 2>&1; then REQ_HAVE=$(( REQ_HAVE + 1 )); continue; fi
        if pacman -Si "$p" >/dev/null 2>&1; then OFFICIAL+=("$p")
        elif [ -n "$helper" ]; then AUR+=("$p")
        else MISSING_NAMES+=("$p")
        fi
    done
    [ "${#MISSING_NAMES[@]}" -gt 0 ] && NEED_OK=0
    return 0
}

step_lang() {
    ITEMS=("English" "Tiếng Việt"); NOTES=("" ""); STATE=()
    list_ui single 1 "Language" "" || return 1
    [ "$SEL" -eq 1 ] && L=vi || L=en
}
step_welcome() {
    local d c g v intro
    d="$(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-Linux}")"
    c="$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2 | sed 's/^ //')"
    g="$(lspci 2>/dev/null | grep -Ei 'vga|3d|display' | head -n1 | sed 's/.*: //')"
    v="$(git -C "$here" rev-parse --short HEAD 2>/dev/null || echo local)"
    intro="   $(t System): $d"$'\n'"   $(t Processor): ${c:-?}"$'\n'"   $(t Graphics): ${g:-?}"$'\n'"   Version: $v"$'\n'"   $(t "Installed now"): $([ -d "$dst" ] && t yes || t no)"
    if [ -d "$dst" ]; then
        ITEMS=("$(t Update)" "$(t "Change the setup")")
        NOTES=("$(t "Update: copies the newest files. Settings stay.")" "$(t "Change the setup: go through the choices again.")")
    else ITEMS=("$(t Install)"); NOTES=(""); fi
    STATE=()
    list_ui single 2 "Welcome" "$intro" || return 1
    if [ -d "$dst" ] && [ "$SEL" -eq 0 ]; then UPDATE=1; else UPDATE=0; fi
}
step_wm() {
    local w i=0
    ITEMS=(); NOTES=(); STATE=()
    for w in "${wm_names[@]}"; do
        ITEMS+=("$w"); STATE+=("${WMON[$w]}")
        if command -v "${WMCMD[$w]}" >/dev/null 2>&1; then NOTES+=("$(t installed)")
        else NOTES+=("$(t "will be installed") (${WMPKG[$w]})"); fi
    done
    list_ui multi 3 "Desktop" "$(t "Pick the compositors Kryptonium should run on. Enter continues.")" || return 1
    for w in "${wm_names[@]}"; do WMON[$w]=${STATE[$i]}; i=$(( i + 1 )); done
}
step_extras() {
    ITEMS=("$(t "Login screen theme")" "$(t "Depth effect (rembg)")")
    NOTES=("sddm + Saturn theme" "pipx install rembg")
    STATE=("$EX_SDDM" "$EX_REMBG")
    list_ui multi 4 "Extras" "$(t "Optional extras. Space toggles, Enter continues.")" || return 1
    EX_SDDM=${STATE[0]}; EX_REMBG=${STATE[1]}
}
step_pkgs() {
    local p i=0
    ITEMS=(); NOTES=(); STATE=()
    for p in "${optional[@]}"; do ITEMS+=("$p"); NOTES+=(""); STATE+=("${OPT[$p]}"); done
    list_ui multi 5 "Packages" "$(t "Required packages"): ${#required[@]}"$'\n'"$(t "Optional packages. Space toggles, Enter continues.")" || return 1
    for p in "${optional[@]}"; do OPT[$p]=${STATE[$i]}; i=$(( i + 1 )); done
}
step_review() {
    local w sel="" x="" intro
    resolve
    for w in "${wm_names[@]}"; do [ "${WMON[$w]}" = 1 ] && sel="$sel $w"; done
    [ "$EX_SDDM" -eq 1 ] && x="$x sddm"; [ "$EX_REMBG" -eq 1 ] && x="$x rembg"
    ITEMS=("$(t Install)" "$(t Back)"); NOTES=("" ""); STATE=()
    intro="$(t "Ready. This is what happens when you go on.")"$'\n\n'
    intro+="   $(t Desktop): ${sel:- -}"$'\n'"   $(t Extras): ${x:- -}"$'\n'
    if [ "$is_arch" -eq 1 ]; then
        intro+="   $(t Packages): ${#OFFICIAL[@]} + ${#AUR[@]} AUR $(t "to install"), $REQ_HAVE $(t "already there")"$'\n'
        [ "$NEED_OK" -eq 0 ] && intro+="   ${RD}missing, no AUR helper: ${MISSING_NAMES[*]}${R}"$'\n'
    else intro+="   $(t Packages): not Arch. See the README, section Supported distros"$'\n'; fi
    intro+=$'\n'"   $(t "It asks for your password once, to install packages.")"
    list_ui single 6 "Review" "$intro" || return 1
    [ "$SEL" -eq 0 ] || return 1
}

TASKS=(); FUNCS=(); TSTAT=(); TTIME=()
pkgs_task() {
    if [ "${#OFFICIAL[@]}" -gt 0 ]; then
        if [ "$dry" -eq 1 ]; then echo "+ sudo pacman -S --needed --noconfirm ${OFFICIAL[*]}"; sleep 0.4
        else sudo pacman -S --needed --noconfirm "${OFFICIAL[@]}" || return 1; fi
    fi
    if [ "${#AUR[@]}" -gt 0 ]; then
        if [ "$dry" -eq 1 ]; then echo "+ $helper -S --needed --noconfirm ${AUR[*]}"; sleep 0.4
        else "$helper" -S --needed --noconfirm "${AUR[@]}" || return 1; fi
    fi
}
files_task() {
    if [ "$dry" -eq 1 ]; then echo "+ copy $here/kryptonium to $dst"; sleep 0.3; return 0; fi
    if [ -d "$dst" ]; then mv "$dst" "$dst.bak.$(date +%s)"; echo "previous install moved to $dst.bak.*"; fi
    mkdir -p "$dst" && cp -r "$here/kryptonium/." "$dst/" && echo "installed: $dst" || return 1
    printf '#!/bin/sh\nexec qs -c kryptonium "$@"\n' >"$here/.kr-bin" && { sudo install -Dm755 "$here/.kr-bin" /usr/local/bin/kryptonium || install -Dm755 "$here/.kr-bin" "$HOME/.local/bin/kryptonium"; }
    rm -f "$here/.kr-bin"; echo "command: kryptonium"
}
sddm_task() {
    if [ "$dry" -eq 1 ]; then echo "+ sh $here/sddm/install.sh"; sleep 0.3; else sh "$here/sddm/install.sh"; fi
}
rembg_task() {
    if [ "$dry" -eq 1 ]; then echo '+ pipx install "rembg[cli,cpu]"'; sleep 0.3
    else pipx install "rembg[cli,cpu]" && pipx ensurepath; fi
}

SPIN=0
draw_install() {
    local i sym tl w
    local spin=('|' '/' '-' '\')
    fstart; header 7 "Install"
    P "${B}$(t "Installing Kryptonium")${R}"; P ""
    for i in "${!TASKS[@]}"; do
        case "${TSTAT[$i]}" in
            ok) sym="${GR}v${R}" ;; run) sym="${AC}${spin[$(( SPIN % 4 ))]}${R}" ;; fail) sym="${RD}x${R}" ;; *) sym="${D}.${R}" ;;
        esac
        P "  $sym $(t "${TASKS[$i]}")   ${D}${TTIME[$i]}${R}"
    done
    P ""
    w=$(( $(tput cols) - 6 ))
    tail -n 8 "$LOG" 2>/dev/null | cut -c1-"$w" | while IFS= read -r tl; do P "  ${D}$tl${R}"; done
    fend
}
run_tasks() {
    local i pid st start
    for i in "${!TASKS[@]}"; do
        TSTAT[$i]=run; start=$SECONDS
        ( ${FUNCS[$i]} ) >>"$LOG" 2>&1 &
        pid=$!
        while kill -0 "$pid" 2>/dev/null; do
            TTIME[$i]="$(( SECONDS - start ))s"
            [ "$tty" -eq 1 ] && draw_install
            SPIN=$(( SPIN + 1 )); sleep 0.15
        done
        wait "$pid"; st=$?
        TTIME[$i]="$(( SECONDS - start ))s"
        if [ "$st" -ne 0 ]; then TSTAT[$i]=fail; [ "$tty" -eq 1 ] && draw_install; return 1; fi
        TSTAT[$i]=ok
        [ "$tty" -eq 0 ] && echo "ok: ${TASKS[$i]}"
    done
    [ "$tty" -eq 1 ] && draw_install
    return 0
}
build_tasks() {
    local i
    TASKS=(); FUNCS=(); TSTAT=(); TTIME=()
    if [ "$UPDATE" -eq 0 ] && [ "$deps" -eq 1 ] && { [ "${#OFFICIAL[@]}" -gt 0 ] || [ "${#AUR[@]}" -gt 0 ]; }; then TASKS+=("Packages"); FUNCS+=(pkgs_task); fi
    TASKS+=("Shell files"); FUNCS+=(files_task)
    if [ "$UPDATE" -eq 0 ]; then
        [ "$EX_SDDM" -eq 1 ] && { TASKS+=("Login theme"); FUNCS+=(sddm_task); }
        [ "$EX_REMBG" -eq 1 ] && { TASKS+=("Depth tool"); FUNCS+=(rembg_task); }
    fi
    for i in "${!TASKS[@]}"; do TSTAT[$i]=wait; TTIME[$i]=""; done
}
need_sudo() { [ "$UPDATE" -eq 0 ] && [ "$dry" -eq 0 ] && [ "$deps" -eq 1 ] && [ "$is_arch" -eq 1 ] && { [ "${#OFFICIAL[@]}" -gt 0 ] || [ "$EX_SDDM" -eq 1 ]; }; }

snippets() {
    local w
    for w in "${wm_names[@]}"; do
        [ "${WMON[$w]}" = 1 ] || continue
        case "$w" in
            Hyprland) P "   Hyprland   exec-once = kryptonium   ${D}(lua: hl.exec_cmd(\"kryptonium\"))${R}" ;;
            niri) P "   niri       spawn-at-startup \"kryptonium\"" ;;
            mango) P "   mango      exec-once=kryptonium   ${D}(older builds: put it in ~/.config/mango/autostart.sh)${R}" ;;
        esac
    done
}
step_done() {
    local n i act=()
    ITEMS=("$(t "Start it now")"); act=(start); NOTES=("kryptonium")
    [ "$EX_SDDM" -eq 1 ] && { ITEMS+=("$(t "Restart now")"); act+=(reboot); NOTES+=(""); }
    ITEMS+=("$(t Later)"); act+=(later); NOTES+=("")
    SEL=0; n=${#ITEMS[@]}
    while :; do
        fstart; header 8 "Done"
        P "${GR}${B}$(t "Kryptonium is installed")${R}"; P ""
        P "$(t "Autostart, add one of these to your compositor config:")"
        snippets; P ""
        for (( i=0; i<n; i++ )); do
            if [ "$i" -eq "$SEL" ]; then P " ${AC}>${R} ${B}${ITEMS[$i]}${R}"; else P "     ${ITEMS[$i]}"; fi
        done
        footer; fend
        key
        case "$K" in
            up) SEL=$(( (SEL + n - 1) % n )) ;; down) SEL=$(( (SEL + 1) % n )) ;;
            q|esc) return 0 ;;
            enter)
                case "${act[$SEL]}" in
                    start) cleanup; setsid -f kryptonium >/dev/null 2>&1; echo "started"; return 0 ;;
                    reboot) cleanup; sudo reboot; return 0 ;;
                    *) return 0 ;;
                esac ;;
        esac
    done
}

if [ "$tty" -eq 0 ]; then
    resolve
    [ "$NEED_OK" -eq 0 ] && { echo "missing packages and no AUR helper: ${MISSING_NAMES[*]}"; exit 1; }
    build_tasks
    run_tasks || { tail -n 15 "$LOG"; echo "failed, log: $LOG"; exit 1; }
    echo "start it with: kryptonium"
    exit 0
fi

trap cleanup EXIT
printf '%s[?1049h%s[?25l' "$E" "$E"
step=1
while [ "$step" -lt 7 ]; do
    case $step in
        1) step_lang && step=2 ;;
        2) if step_welcome; then if [ "$UPDATE" -eq 1 ]; then step=7; else step=3; fi; else step=1; fi ;;
        3) step_wm && step=4 || step=2 ;;
        4) step_extras && step=5 || step=3 ;;
        5) step_pkgs && step=6 || step=4 ;;
        6) step_review && step=7 || step=5 ;;
    esac
done

if [ "$UPDATE" -eq 1 ]; then OFFICIAL=(); AUR=(); else resolve; fi
if [ "$NEED_OK" -eq 0 ]; then cleanup; echo "missing packages and no AUR helper: ${MISSING_NAMES[*]}"; exit 1; fi
build_tasks
if need_sudo; then
    printf '%s[?25h%s[H%s[J' "$E" "$E" "$E"
    echo "$(t "It asks for your password once, to install packages.")"
    sudo -v <&3 || { cleanup; exit 1; }
    printf '%s[?25l' "$E"
fi
if run_tasks; then
    sleep 0.6
    step_done
else
    P ""; P "${RD}$(t "Failed. Log:") $LOG${R}"
    key
    cleanup; tail -n 20 "$LOG"; exit 1
fi
