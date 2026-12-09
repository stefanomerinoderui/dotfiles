function config --wraps="git -C $HOME/dotfiles" --description "Git wrapper for dotfiles"
    git -C "$HOME/dotfiles" $argv
end
