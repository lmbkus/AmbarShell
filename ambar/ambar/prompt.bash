[[ $- == *i* && $TERM != dumb && $TERM != linux && $EUID != 0 ]] || return 0
[[ ${_AMBAR_HYPR_LOADED:-} != 1 ]] || return 0
_AMBAR_HYPR_LOADED=1
_ambar_prompt() {
    local rc=$? p=$PWD b=''
    local a='\[\e[33m\]' g='\[\e[32m\]'
    local text='\[\e[37m\]' faint='\[\e[90m\]'
    local red='\[\e[31m\]' reset='\[\e[0m\]'
    while [[ -n $p && $p != / && ! -e $p/.git ]]; do p=${p%/*}; done
    if [[ -n $p && -e $p/.git ]] && command -v git >/dev/null; then
        b=$(command git --no-optional-locks symbolic-ref -q --short HEAD 2>/dev/null ||
            command git --no-optional-locks rev-parse --short HEAD 2>/dev/null || :)
        b=${b//[^a-zA-Z0-9._\/-]/_}
    fi
    PS1="${a}● \u${faint}@${text}\h  ${faint}·  ${a}\w"
    if [[ -n $b ]]; then PS1+="  ${g}git ${b:0:36}"; fi
    if (( rc != 0 )); then
        PS1+="  ${red}× ${rc}${reset}\n${red}› ${reset}"
    else
        PS1+="${reset}\n${a}› ${reset}"
    fi
    return "$rc"
}
PROMPT_COMMAND=(_ambar_prompt "${PROMPT_COMMAND[@]}")

if [[ $(type -t dolphin) == file ]]; then
    function dolphin {
        python3 "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/control.py" files "$@"
    }
fi

if [[ $(type -t fastfetch) == file ]]; then
    function fastfetch {
        if (( $# )); then
            command fastfetch "$@"
        else
            command fastfetch --config "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/active/fastfetch.jsonc"
        fi
    }
fi

if ! type ambar &>/dev/null; then
    function ambar {
        if command -v fastfetch >/dev/null; then
            command fastfetch --config "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/active/fastfetch.jsonc"
            return
        fi
        local k v _rest total=0 free=0
        while read -r k v _rest; do
            case "$k" in MemTotal:) total=$v;; MemAvailable:) free=$v; break;; esac
        done < /proc/meminfo
        local a=$'\e[33m' r=$'\e[91m' d=$'\e[90m'
        local f=$'\e[37m' z=$'\e[0m'
        printf '\n  %s%s%s     %s%s%s\n' "$a" '        ▄             ' "$z" "$a" 'A M B A R   /   HYPRLAND' "$z"
        printf '  %s%s%s     %s%-10s%s%s%s\n' "$a" '  ▂    ▅█    ▄     ▃  ' "$z" "$d" 'Host' "$f" "${HOSTNAME%%.*}" "$z"
        printf '  %s%s%s     %s%-10s%s%s%s\n' "$a" '  █▅ ▃ ██▅   █▄  ▂▅█  ' "$z" "$d" 'Kernel' "$f" "$(uname -r)" "$z"
        printf '  %s%s%s     %s%-10s%s%s%s\n' "$r" ' ▃██ █▃███▂ ▅██▃ ███▄ ' "$z" "$d" 'Shell' "$f" "Bash ${BASH_VERSINFO[0]}.${BASH_VERSINFO[1]}" "$z"
        printf '  %s%s%s     %s%-10s%s%s%s\n' "$r" '▅███▇██████▃██████████' "$z" "$d" 'Memory' "$f" "$(((total-free)/1024)) / $((total/1024)) MiB" "$z"
        printf '  %s%s%s     %s%-10s%s%s%s\n' "$d" '▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀' "$z" "$d" 'GitHub' "$f" "github.com/lmbkus" "$z"
        printf '                             %s\n\n' $'\e[41m    \e[43m    \e[103m    \e[42m    \e[46m    \e[44m    \e[0m'
    }
fi

_ambar_sudo() {
    local line=$READLINE_LINE pos=$READLINE_POINT prefix rest width
    prefix=${line%%[![:blank:]]*}
    rest=${line#"${prefix}"}
    if [[ $rest == sudo || $rest == sudo[[:blank:]]* ]]; then
        width=5
        [[ $rest == sudo ]] && width=4
        READLINE_LINE="$prefix${rest:width}"
        if (( pos >= ${#prefix} + width )); then
            READLINE_POINT=$((pos - width))
        elif (( pos > ${#prefix} )); then
            READLINE_POINT=${#prefix}
        fi
    else
        READLINE_LINE="${prefix}sudo $rest"
        READLINE_POINT=$((pos + 5))
    fi
}
if [[ -o emacs || -o vi ]]; then
    bind -x '"\e[1;5D":_ambar_sudo'
    bind -x '"\e[5D":_ambar_sudo'
fi

ambar-menu() {
    bash "${XDG_CONFIG_HOME:-$HOME/.config}/ambar/menu.bash"
}
