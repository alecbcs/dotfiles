#------------------------------------------------------------------------
# Initial definitions
#------------------------------------------------------------------------
# Prepends directories to path, if they exist.
#      pathadd /path/to/dir            # add to PATH
# or   pathadd OTHERPATH /path/to/dir  # add to OTHERPATH
function pathadd {
    # If no variable name is supplied, just append to PATH
    # otherwise append to that variable.
    _pa_varname=PATH
    _pa_new_path="$1"
    if [ -n "$2" ]; then
        _pa_varname="$1"
        _pa_new_path="$2"
    fi

    # Do the actual prepending here.
    eval "_pa_oldvalue=\$${_pa_varname}"

    if [ -d "$_pa_new_path" ] && [[ ":$_pa_oldvalue:" != *":$_pa_new_path:"* ]];
    then
        # Convert path to absolute path if it is not one.
        # Use realpath for performance (faster than cd in subshell)
        _pa_new_path=$(realpath "$_pa_new_path" 2>/dev/null || echo "$_pa_new_path")

        # Add it to the PATH.
        if [ -n "$_pa_oldvalue" ]; then
            eval "export $_pa_varname=\"$_pa_new_path:$_pa_oldvalue\""
        else
            export $_pa_varname="$_pa_new_path"
        fi
    fi
}

# Remove duplicate entries from PATH.
function clean_path {
    export PATH=$(echo "$PATH" | \
                  awk -F: '{for (i=1;i<=NF;i++) { if ( !x[$i]++ ) printf("%s:",$i); }}')
}

# Source a file if it exists
function source_if_exists {
    if [ -f "$1" ]; then
        . "$1"
    fi
}

# Automatically apply --signoff to the relevant commands.
function git {
    case "$1" in
        "commit"|"revert")
            cmd=$1
            shift
            command git $cmd --signoff "$@"
            ;;
        "rebase")
            shift
            # Don't add --signoff for continue/skip/abort
            if [[ $1 == "--continue" ]] || [[ $1 == "--skip" ]] || [[ $1 == "--abort" ]]; then
                command git rebase "$@"
            else
                command git rebase --signoff "$@"
            fi
            ;;
        *)
            command git "$@"
            ;;
    esac
}

# Disable stupid X11 programs that ask for your ssh password.
export SSH_ASKPASS=

source_if_exists /etc/bashrc

#------------------------------------------------------------------------
# brew
#------------------------------------------------------------------------
pathadd "/opt/homebrew/bin"

# Hardcode brew prefix to reduce shell load time. This could be wrong
# for homebrew on Linux installs or for machines that are Apple Silicon
export HOMEBREW_PREFIX=/opt/homebrew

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

# Expose the default environments completions to bash-completion's on-demand
# loader rather than eagerly sourcing them. For each XDG_DATA_DIRS entry it
# searches <entry>/bash-completion/completions/<cmd> and loads a completion
# only when that command is first used.
pathadd XDG_DATA_DIRS "${default_env}/share"

# Lazy-load Spack: setup-env.sh is the heavy part and isn't needed until the
# first `spack` invocation. The stub sources it once, then setup-env.sh
# redefines `spack` over this function.
spack() {
    unset -f spack
    source_if_exists "${HOME}/src/spack/spack/share/spack/setup-env.sh"
    spack "$@"
}

#------------------------------------------------------------------------
# ~/.bin
#------------------------------------------------------------------------
pathadd "${HOME}/.bin"

#------------------------------------------------------------------------
# EXIT HERE if this is a non-interactive shell
#------------------------------------------------------------------------
# Test whether this is an interactive shell.
case $- in
    *i*) ;;       # interactive
    *) return ;;  # non-interactive
esac

#------------------------------------------------------------------------
# bash autocompletion
#------------------------------------------------------------------------
source_if_exists /etc/bash_completion

#------------------------------------------------------------------------
# aspell
#------------------------------------------------------------------------
# Dynamically find aspell directory (e.g., aspell-0.60, aspell-0.61, etc.)
aspell_dir=("${default_env}"/lib/aspell-*)
if [ -d "${aspell_dir[0]}" ]; then
    export ASPELL_CONF="dict-dir ${aspell_dir[0]}"
fi

#------------------------------------------------------------------------
# difftastic
#------------------------------------------------------------------------
# Only for interactive terminal output; scripts and agents get plain unified diffs
if [ -t 1 ] && type difft &>/dev/null; then
    export GIT_EXTERNAL_DIFF="difft --display=inline"
fi

#------------------------------------------------------------------------
# direnv
#------------------------------------------------------------------------
export DIRENV_WARN_TIMEOUT=30s

if type direnv &>/dev/null; then
    eval "$(direnv hook bash)"
fi

#------------------------------------------------------------------------
# fzf
#------------------------------------------------------------------------
export FZF_DEFAULT_COMMAND='fd --type file --follow --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

if type fzf &>/dev/null; then
    eval "$(fzf --bash)"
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
    eval "$(zoxide init bash)"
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
# gpg settings
#------------------------------------------------------------------------
export GPG_TTY=$(tty)

#------------------------------------------------------------------------
# ls options
#------------------------------------------------------------------------
# Give ls decent colors and options depending on version.
if ls --color -d . >/dev/null 2>&1; then
    export LS_OPTIONS="--color=auto -F -B"
    export LS_COLORS="di=34:ln=35:so=32:pi=33:ex=31:bd=34;46:cd=34;\
                      43:su=30;41:sg=30;46:tw=30;42:ow=30;43"
elif ls -G -d . >/dev/null 2>&1; then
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
if [ -f $HOME/.ssh/default ]; then
    alias ssh="ssh -F ${HOME}/.ssh/default"
    alias scp="scp -F ${HOME}/.ssh/default"
    alias rsync="rsync -e 'ssh -F ${HOME}/.ssh/default'"

    export GIT_SSH_COMMAND="ssh -F ${HOME}/.ssh/default"
fi

# manually forward agent when required and ignore existing connections
alias ssha='ssh -A -S none'

#------------------------------------------------------------------------
# limits and shell settings
#------------------------------------------------------------------------
stty erase '^?'

# use the system's max stack size: prevents crashes on cluster apps.
ulimit -s $(ulimit -Hs)

# enable/disable core dumps
# ulimit -c $(ulimit -Hc)
ulimit -c 0

# Make bash set LINES and COLUMNS after each command.
shopt -s checkwinsize

# Shorten and customize terminal bash prompt.
export PS1="\u@\h:\W\$ "

#------------------------------------------------------------------------
# demo
#------------------------------------------------------------------------
demo() {
  if [[ -z "$ORIGINAL_PROMPT" ]]; then
    # Save the original prompt
    export ORIGINAL_PROMPT="$PS1"

    # Set the custom prompt
    export PS1="alec@laptop:\W\$ "

    echo "Demo mode activated."
  else
    # Restore the original prompt
    export PS1="$ORIGINAL_PROMPT"
    unset ORIGINAL_PROMPT

    echo "Demo mode deactivated. Original prompt restored."
  fi
}

#------------------------------------------------------------------------
# history
#------------------------------------------------------------------------
# append instead of overwrite (good for multiple sessions)
shopt -s histappend

# don't save duplicate entries
export HISTCONTROL=ignoreboth
export HISTSIZE=10000
export HISTFILE=~/.bash_history

#------------------------------------------------------------------------
# other settings
#------------------------------------------------------------------------
# make grep highlight search string in red.
alias grep='grep --color=auto'

# make an alias for getting to the dotfiles git repo
alias cddot="cd ${HOME}/src/${USER}/dotfiles/"
