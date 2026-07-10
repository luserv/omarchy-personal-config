source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

# opencode
fish_add_path /home/kv/.opencode/bin

# Android dev
set -x JAVA_HOME $HOME/.local/java21
fish_add_path $JAVA_HOME/bin
set -x ANDROID_HOME $HOME/.local/android-sdk
fish_add_path $ANDROID_HOME/platform-tools
fish_add_path $ANDROID_HOME/emulator
fish_add_path $ANDROID_HOME/cmdline-tools/latest/bin

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
if test -f /home/kv/miniforge3/bin/conda
    eval /home/kv/miniforge3/bin/conda "shell.fish" "hook" $argv | source
else
    if test -f "/home/kv/miniforge3/etc/fish/conf.d/conda.fish"
        . "/home/kv/miniforge3/etc/fish/conf.d/conda.fish"
    else
        set -x PATH "/home/kv/miniforge3/bin" $PATH
    end
end
# <<< conda initialize <<<

