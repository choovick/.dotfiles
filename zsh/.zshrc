# ZSH
## Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"
## Plugins
plugins=(
  git
  fzf-tab
  zsh-syntax-highlighting
  zsh-autosuggestions
  zsh-system-clipboard
  ohmyzsh-full-autoupdate
)
## Conditional plugings, if not in MC shell add vi-mode
if [ -z "$MC_SID" ]; then
  plugins+=(vi-mode)
fi
## Enable cursor changes for vi-mode
export VI_MODE_SET_CURSOR=true
## Load oh-my-zsh
source $ZSH/oh-my-zsh.sh
## enable vi mode
bindkey -v
## enable escape on jk in insert mode
bindkey -M viins 'jk' vi-cmd-mode
## ZSH fix slow paste
zstyle ':bracketed-paste-magic' active-widgets '.self-*'
## ZSH disable matches
setopt +o nomatch
## ZSH do not add to history if things start with space
setopt HIST_IGNORE_SPACE
## ZSH big history
export HISTFILESIZE=1000000000
export HISTSIZE=1000000000
export SAVEHIST=1000000000
## ZSH don't show "%" on partial lines
PROMPT_EOL_MARK=''
## ZSH disable matches, so that * does not expand to files in the folder
setopt +o nomatch

# Startship there
## theme https://starship.rs/guide/#%F0%9F%9A%80-installation
if [ -f $(which starship) ]; then
  eval "$(starship init zsh)"
fi

## TUIOS command marks (OSC 133), so `tuios capture-pane --last-command` can find a command's output.
## Must come after starship init because PS1+= appends to the prompt starship builds.
if [[ "$TUIOS_ENV" == "1" ]]; then
  autoload -Uz add-zsh-hook
  _tuios_osc133_precmd() { local s=$?; print -n "\e]133;D;$s\a\e]133;A\a"; }
  _tuios_osc133_preexec() { print -n "\e]133;C\a"; }
  add-zsh-hook precmd _tuios_osc133_precmd
  add-zsh-hook preexec _tuios_osc133_preexec
  PS1+=$'%{\e]133;B\a%}'
fi

# FZF
## fzf https://github.com/junegunn/fzf#using-git
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
## fancy preview for fzf
export FZF_CTRL_R_OPTS="--preview 'echo {2..}'
  --preview-window wrap:top:20%
  --bind 'ctrl-/:toggle-preview'
  --bind 'ctrl-t:track+clear-query'
  --bind 'ctrl-y:execute-silent(echo -n {2..} | pbcopy)+abort'
  --color header:italic
  --height 60%
  --header 'Press CTRL-Y to copy ucommand into clipboard'"
## -- Use fd instead of fzf --
export FZF_DEFAULT_COMMAND="fd --hidden --strip-cwd-prefix --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --strip-cwd-prefix --exclude .git"
##  Use fd (https://github.com/sharkdp/fd) for listing path candidates.
##  - The first argument to the function ($1) is the base path to start traversal
##  - See the source code (completion.{bash,zsh}) for the details.
_fzf_compgen_path() {
  fd --hidden --exclude .git . "$1"
}
##  Use fd to generate the list for directory completion
_fzf_compgen_dir() {
  fd --type=d --hidden --exclude .git . "$1"
}

# Zoxide
## check is zoxide is install and source it
[ -f $(which zoxide) ] && eval "$(zoxide init zsh)" && alias cd='z'

# Brew
eval "$(/opt/homebrew/bin/brew shellenv)" # arm one
## eval "$(/usr/local/bin/brew shellenv)" # x86 one
## Intel Brew for components and are not supported on arm
alias brew64="arch -x86_64 /usr/local/homebrew/bin/brew"
## Add Homebrew to PATH, put arm first
export PATH=/usr/local/Homebrew/bin:$PATH # x86 path
export PATH=/opt/homebrew/bin:$PATH       # arm brew (takes precedence)

# DENO
export DENO_INSTALL="/Users/sjc-lp03734/.deno"
export PATH="$DENO_INSTALL/bin:$PATH"

# cargo
if [ -f $(which cargo) ]; then
  # cargo is installed
. "$HOME/.cargo/env"
fi

# thefuck
if [ -f $(which thefuck) ]; then
  # thefuck is installed
  eval $(thefuck --alias)
  eval $(thefuck --alias fk)
fi

# PATHS
## My BIN
export PATH=$PATH:$HOME/bin
## /Users/sjc-lp03734/.local/bin path
export PATH=$PATH:$HOME/.local/bin
## mysql
export PATH="/opt/homebrew/opt/mysql-client/bin:$PATH"
## NVM
export NVM_DIR="$HOME/.nvm"
[ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && \. "/opt/homebrew/opt/nvm/nvm.sh" # This loads nvm
# Keep nvm node ahead of homebrew node (brew shellenv in .zprofile can push it back)
[ -n "$NVM_BIN" ] && PATH="$NVM_BIN:${PATH//$NVM_BIN:/}"
## Krew
export PATH="${PATH}:${HOME}/.krew/bin"
## Postgresql path
export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"

# ALIASES
## CDR cd to the root of the git repo
alias cdr='cd $(git rev-parse --show-toplevel)'
## Kubectl
alias k="kubectl"
alias ks="kubectl -n kube-system "
alias ka="kubectl --all-namespaces=true "
## kubectl context selector
alias kx='kubectl config use-context $(kubectl config get-contexts -o name | fzf)'
## K9S with context selector
alias k9='k9s --context $(kubectl config get-contexts -o name | fzf)'
## Terraform
TF_BIN="tofu"
alias tf="${TF_BIN}"
# Initialize with OpenTofu
export TERRAPRISM_TOFU=1
# override terraprism binary
alias terraprism="/Users/sjc-lp03734/dev/terraprism/bin/terraprism"
alias tfa="terraprism apply"
alias tfp="terraprism plan"
alias tfi="terraprism init"
function tff() {
  tf fmt -recursive "$(git rev-parse --show-toplevel)/terraform"
}
alias tfo='${TF_BIN} output -json | jq "reduce to_entries[] as \$entry ({}; .[\$entry.key] = \$entry.value.value)"'
## Neovim
alias n="nvim ."
## EZA
if [ -f $(which eza) ]; then
  # eza is installed
  alias ls="eza --icons=auto"
fi
## LS
alias la='ls -lah'
alias ll='ls -lah'
## AWS
### AWS profile selector
alias aws-profile='export AWS_PROFILE=$(aws configure list-profiles | fzf)'
alias ap='aws-profile'
### AWS assume role selector, uses the assume function from awsume
aws-assume() {
  local profiles
  profiles=$(aws configure list-profiles | fzf --multi --header "TAB to select multiple, ENTER to confirm")
  if [[ -n "$profiles" ]]; then
    echo "$profiles" | while read -r p; do
      echo "Assuming: $p"
      assume -c "$p"
    done
  fi
}
alias aa='aws-assume'
## displayplacer alias to restore my monitor setup
alias display-restore='displayplacer "id:2997316B-A423-47EA-8390-865F1276C0E2 res:3440x1440 hz:100 color_depth:8 enabled:true scaling:off origin:(0,0) degree:0" "id:37D8832A-2D66-02CA-B9F7-8F30A301B230 res:1728x1117 hz:120 color_depth:8 enabled:true scaling:on origin:(-1728,0) degree:0" "id:33A9F171-8D5E-4A0A-8472-A882E0CEC299 res:1440x2560 hz:60 color_depth:8 enabled:true scaling:on origin:(3440,-466) degree:270"'

# MODULES
## check if .zshrc-local exists and source it
if [ -f ~/.zshrc-local ]; then
  source ~/.zshrc-local
fi
## Functions
if [ -f ~/.zshrc-func ]; then
  source ~/.zshrc-func
fi

# 3RD PARTY TOOLS AND CONFIGS
## MC editor
export EDITOR=nvim
## disable AWS pager
export AWS_PAGER=""
## Idea fix to use COMMAND ARROWS
bindkey "\e\eOD" beginning-of-line
bindkey "\e\eOC" end-of-line

# SHELL-GPT
## Shell-GPT integration ZSH v0.2
_sgpt_zsh() {
  if [[ -n "$BUFFER" ]]; then
    _sgpt_prev_cmd=$BUFFER
    BUFFER+="⌛"
    zle -I && zle redisplay
    BUFFER=$(sgpt --shell --no-interaction <<<"$_sgpt_prev_cmd")
    zle end-of-line
  fi
}
zle -N _sgpt_zsh
bindkey ^p _sgpt_zsh

# Atuin integration - check if atuin is installed
## https://atuin.sh/#cli-section
if [ -f $(which atuin) ]; then
  eval "$(atuin init zsh --disable-up-arrow)"
fi

# CARAPACE
if [ -f $(which carapace) ]; then
  ## https://carapace-sh.github.io/carapace-bin/setup.html#zsh
  export CARAPACE_BRIDGES='zsh,fish,bash,inshellisense' # optional
  zstyle ':completion:*' format $'\e[2;37mCompleting %d\e[m'
  source <(carapace _carapace)
  zstyle ':completion:*:git:*' group-order 'main commands' 'alias commands' 'external commands'
fi

# Added by Antigravity
export PATH="/Users/sjc-lp03734/.antigravity/antigravity/bin:$PATH"

# krew path
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

# https://docs.granted.dev/recipes/automatically_reassume/
export GRANTED_ENABLE_AUTO_REASSUME=true


# Added by Antigravity CLI installer
export PATH="/Users/sjc-lp03734/.local/bin:$PATH"

# >>> shared-utils options >>>
# <<< shared-utils options <<<
# >>> shared-utils >>>
if [ -f "$HOME/.shared-utils/init.sh" ]; then
  . "$HOME/.shared-utils/init.sh"
fi
# <<< shared-utils <<<
