#========================================================================
# ZSH Config
#========================================================================
#------------------------------------------------------------------------
# brew
#------------------------------------------------------------------------
pathadd "/opt/homebrew/bin"

# Add brew auto-completions to zsh lookup path
if [ -n "$HOMEBREW_PREFIX" ]; then
   pathadd FPATH "${HOMEBREW_PREFIX}/share/zsh/site-functions"
fi

#------------------------------------------------------------------------
# spack
#------------------------------------------------------------------------
export SPACK_SKIP_MODULES=1
export SPACK_ROOT="${HOME}/src/spack/spack"

default_env="${HOME}/.config/spack/environments/default/.spack-env/view"

if [ -d "${SPACK_ROOT}" ]; then
    pathadd PYTHONPATH "${SPACK_ROOT}/lib/spack/spack/vendor"
    pathadd PYTHONPATH "${SPACK_ROOT}/lib/spack"
    alias cdsp="cd ${SPACK_ROOT}"
fi

if [ -f "${default_env}/bin/python" ]; then
    export SPACK_PYTHON=${default_env}/bin/python
fi

pathadd "${SPACK_ROOT}/bin"
pathadd "${default_env}/bin"
pathadd FPATH "${default_env}/share/zsh/site-functions"

# Lazy-load spack shell integration on first use
if [ -f "${SPACK_ROOT}/share/spack/setup-env.sh" ]; then
    spack() {
        unfunction spack
        bashcompinit
        source "${SPACK_ROOT}/share/spack/setup-env.sh"
        spack "$@"
    }
fi

#------------------------------------------------------------------------
# ~/.bin
#------------------------------------------------------------------------
pathadd "${HOME}/.bin"

#------------------------------------------------------------------------
# aspell
#------------------------------------------------------------------------
# Dynamically find aspell directory (e.g., aspell-0.60, aspell-0.61, etc.)
aspell_dir=(${default_env}/lib/aspell-*(N))
if [ ${#aspell_dir[@]} -gt 0 ]; then
    export ASPELL_CONF="dict-dir ${aspell_dir[1]}"
fi

#------------------------------------------------------------------------
# difftastic
#------------------------------------------------------------------------
# Only for interactive terminal output; scripts and agents get plain unified diffs
if [[ $- == *i* ]] && [ -t 1 ] && type difft &>/dev/null; then
    export GIT_EXTERNAL_DIFF="difft --display=inline"
fi

#------------------------------------------------------------------------
# direnv
#------------------------------------------------------------------------
export DIRENV_WARN_TIMEOUT=30s
if type direnv &>/dev/null; then
    eval "$(direnv hook zsh)"
fi

#------------------------------------------------------------------------
# fzf
#------------------------------------------------------------------------
export FZF_DEFAULT_COMMAND='fd --type file --follow --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

if type fzf &>/dev/null; then
    eval "$(fzf --zsh)"
fi

#------------------------------------------------------------------------
# rf (ripgrep->fzf->$EDITOR [QUERY])
#------------------------------------------------------------------------
rf() (
  RELOAD='reload:rg --column --color=always --smart-case {q} || :'
  OPENER='eval "$EDITOR +{2} {1}"'
  fzf --disabled --ansi --multi \
      --bind "start:$RELOAD" --bind "change:$RELOAD" \
      --bind "enter:become:$OPENER" \
      --bind "ctrl-o:execute:$OPENER" \
      --bind 'alt-a:select-all,alt-d:deselect-all,ctrl-/:toggle-preview' \
      --delimiter : \
      --preview 'bat --style=full --color=never --highlight-line {2} {1}' \
      --preview-window '~4,+{2}+4/3,<80(up)' \
      --query "$*"
)

#------------------------------------------------------------------------
# zoxide
#------------------------------------------------------------------------
if type zoxide &>/dev/null; then
    eval "$(zoxide init zsh)"
    alias cd="z"
fi

#------------------------------------------------------------------------
# go
#------------------------------------------------------------------------
export GOPATH="${HOME}/go"
pathadd "${GOPATH}/bin"

#------------------------------------------------------------------------
# python
#------------------------------------------------------------------------
pathadd "${HOME}/.local/bin"

#------------------------------------------------------------------------
# editors
#------------------------------------------------------------------------
# Set system editor.
# Emacs is our most preferred editor
if type emacsclient &>/dev/null; then
    export EDITOR="emacsclient -nw -a ''"

elif type mg &>/dev/null; then
    export EDITOR="mg"

else
    export EDITOR="vi"
fi

# Emacs setup
# Various emacs aliases.
alias estop="emacsclient -e '(kill-emacs)'"
alias emacs="$EDITOR"
alias e="$EDITOR"

#------------------------------------------------------------------------
# gpg
#------------------------------------------------------------------------
export GPG_TTY=$TTY

#------------------------------------------------------------------------
# ls
#------------------------------------------------------------------------
# Give ls decent colors and options depending on version.
if \ls --color -d . >/dev/null 2>&1; then
    export LS_OPTIONS="--color=auto -F -B"
    export LS_COLORS="di=34:ln=35:so=32:pi=33:ex=31:bd=34;46:cd=34;\
                      43:su=30;41:sg=30;46:tw=30;42:ow=30;43"
elif \ls -G -d . >/dev/null 2>&1; then
    export LS_OPTIONS="-G -F"
    export LSCOLORS="exfxcxdxbxegedabagacad"
fi

alias ls="ls $LS_OPTIONS"
alias lst="ls -t $LS_OPTIONS"
alias ll="ls -lh $LS_OPTIONS"
alias llt="ls -lht $LS_OPTIONS"
alias lsla="ls -lah $LS_OPTIONS"

#------------------------------------------------------------------------
# ssh
#------------------------------------------------------------------------
# alias ssh to custom configuration file to prevent override
if [ -f "$HOME/.ssh/default" ]; then
    alias ssh="ssh -F ${HOME}/.ssh/default"
    alias scp="scp -F ${HOME}/.ssh/default"
    alias rsync="rsync -e 'ssh -F ${HOME}/.ssh/default'"

    export GIT_SSH_COMMAND="ssh -F ${HOME}/.ssh/default"
fi

# manually forward agent when required and ignore existing connections
alias ssha='ssh -A -S none'

#------------------------------------------------------------------------
# zsh
#------------------------------------------------------------------------
source_if_exists ~/.zsh/zsh-autosuggestions.zsh
source_if_exists ~/.zsh/demo.zsh

ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_HISTORY_IGNORE="(cd|cat|e|git|ls) *"

setopt prompt_subst

# Set up vcs_info for git branch display (faster than spawning git process)
autoload -Uz vcs_info
precmd_vcs_info() { vcs_info }
precmd_prompt_pwd() { prompt_pwd; psvar[1]=$REPLY }
precmd_functions+=( precmd_vcs_info precmd_prompt_pwd )
zstyle ':vcs_info:git:*' formats '(%b)'
zstyle ':vcs_info:*' enable git

PROMPT_COLOR="$(get_host_color)"
PROMPT_PREFIX="%F{$PROMPT_COLOR}%n@%m%F{reset_color}"
# Use vcs_info_msg_0_ directly to avoid subprocess for git_branch function
export PROMPT='${PROMPT_PREFIX}:%1v ${vcs_info_msg_0_}'$'\n''> '


#------------------------------------------------------------------------
# limits and shell settings
#------------------------------------------------------------------------
stty erase '^?'

# Use the system's max stack size: prevents crashes on cluster apps.
ulimit -s $(ulimit -Hs)

# enable/disable core dumps
# ulimit -c $(ulimit -Hc)
ulimit -c 0

#------------------------------------------------------------------------
# make key bindings for M-[fb], M-delete, etc. work
#------------------------------------------------------------------------
bindkey -me >& /dev/null
bindkey '[3~' delete-char
bindkey '[4~' end-of-line
bindkey '[1~' beginning-of-line
bindkey 'OH' beginning-of-line
bindkey 'OF' end-of-line
bindkey '[H' beginning-of-line
bindkey '[F' end-of-line
bindkey '[1;3D' beginning-of-line
bindkey '[1;3C' end-of-line
bindkey '[1;9C' forward-word
bindkey '[1;9D' backward-word

#------------------------------------------------------------------------
# history
#------------------------------------------------------------------------
export HISTFILE=~/.zsh_history # set history location
export HISTSIZE=10000          # set history size
export SAVEHIST=10000          # save history after logout
setopt INC_APPEND_HISTORY      # append into history file
setopt HIST_IGNORE_DUPS        # save only one command if 2 are same
setopt EXTENDED_HISTORY        # add timestamp for each entry

#------------------------------------------------------------------------
# other settings
#------------------------------------------------------------------------
# make grep highlight search string in red
alias grep='grep --color=auto'

# make which behave like it does elsewhere
alias which='whence -p'

# make an alias for getting to the dotfiles git repo
alias cddot='cd ${HOME}/src/${USER}/dotfiles/'

#------------------------------------------------------------------------
# zsh tab completions
#------------------------------------------------------------------------
autoload -Uz compinit bashcompinit
if [[ -n ~/.zcompdump(#qNmh-24) ]]; then
    compinit -C
else
    compinit
fi
