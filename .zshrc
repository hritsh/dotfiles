# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="powerlevel10k/powerlevel10k"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git zsh-autosuggestions zsh-syntax-highlighting web-search)

source $ZSH/oh-my-zsh.sh

# Set up fzf key bindings and fuzzy completion
source <(fzf --zsh)

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

alias vi="nvim"
alias ls="eza --icons"
alias wython="! /opt/homebrew/bin/wine python"
alias o="open ."
alias qr="qrencode -t ANSI -o -"
alias c="code ."
alias n="nvim ."
alias space="$HOME/cli-tools/space"
export PATH="$PATH:$HOME/cli-tools"

mp3() {yt-dlp -f 'ba' -x --audio-format mp3 $1 -o '%(title)s.%(ext)s'}
playlist() {yt-dlp -S res,ext:mp4:m4a --recode mp4 --download-archive videos.txt  $1 -o '%(title)s'}

export PATH=$PATH:/Users/hritish/.spicetify

  export NVM_DIR="$HOME/.nvm"
  [ -s "/opt/homebrew/opt/nvm/nvm.sh" ] && \. "/opt/homebrew/opt/nvm/nvm.sh"  # This loads nvm
  [ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ] && \. "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"  # This loads nvm bash_completion


# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

eval "$(zoxide init zsh)"

function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

# Change Yazi's CWD to PWD on subshell exit
if [[ -n "$YAZI_ID" ]]; then
	function _yazi_cd() {
		ya emit cd "$PWD"
	}
	add-zsh-hook zshexit _yazi_cd
fi

export WINEDEBUG=-all

export EDITOR=nvim

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

. "$HOME/.local/bin/env"

[[ "$TERM_PROGRAM" == "vscode" ]] && . "$(code --locate-shell-integration-path zsh)"



. "/usr/local/bin/env"

fpath+=~/.zfunc; autoload -Uz compinit; compinit


# Added by Windsurf
export PATH="/Users/hritish/.codeium/windsurf/bin:$PATH"

# Added by Antigravity IDE
export PATH="/Users/hritish/.antigravity-ide/antigravity-ide/bin:$PATH"

# Added for Cargo
export PATH="$HOME/.cargo/bin:$PATH"


# bun completions
[ -s "/Users/hritish/.bun/_bun" ] && source "/Users/hritish/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH=/opt/homebrew/opt/mysql-client/bin:$PATH

# HY300 projector keyboard and MacBook Air speaker volume.
alias remote='"$HOME/.local/bin/hy300-remote-tui"'
alias remote-gui='adb connect 10.2.88.35:5555 && adb -s 10.2.88.35:5555 push "$HOME/.local/share/hy300-remote/picture-brightness.jar" /data/local/tmp/hy300-picture-brightness.jar >/dev/null && HY300_BRIGHTNESS=$(adb -s 10.2.88.35:5555 shell "CLASSPATH=/data/local/tmp/hy300-picture-brightness.jar:/system/framework/com.softwinner.tv.jar app_process / Hy300Brightness") && local_route=$("$HOME/.local/bin/projector-audio-output" status || true) && HY300_BRIGHTNESS="$HY300_BRIGHTNESS" HY300_AUDIO_OUTPUT="$local_route" HY300_OUTPUT_VOLUME=$("$HOME/.local/bin/projector-audio-output" volume "$local_route" get || true) SCRCPY_ICON_DIR="$HOME/.local/share/hy300-remote" SCRCPY_SERVER_PATH="$HOME/.local/share/hy300-remote/scrcpy-server" "$HOME/.local/bin/hy300-scrcpy" -s 10.2.88.35:5555 --no-video --no-audio --keyboard=uhid --mouse=uhid --window-width=300 --window-height=720 --window-title="HY300 Keyboard"'

alias projector-airplay='"$HOME/.local/bin/projector-airplay"'

air-volume() {
  if (( $# == 0 )); then
    ssh air 'osascript -e "output volume of (get volume settings)"'
  elif (( $# == 1 )) && [[ $1 =~ '^(100|[0-9]{1,2})$' ]]; then
    ssh air "osascript -e 'set volume output volume $1' -e 'output volume of (get volume settings)'"
  else
    print -u2 'Usage: air-volume [0-100]'
    return 2
  fi
}
