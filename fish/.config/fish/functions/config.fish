function config --wraps="git -C $HOME/dotfiles" --description "Git wrapper for dotfiles with Hyprland guard"
    set -l subcmd $argv[1]
    set -l mutating pull checkout switch merge rebase stash reset restore

    if set -q HYPRLAND_INSTANCE_SIGNATURE; and contains -- $subcmd $mutating
        hyprctl eval "hl.config({misc={disable_autoreload=true}})" >/dev/null 2>&1
        git -C "$HOME/dotfiles" $argv
        set -l exit_code $status
        hyprctl reload >/dev/null 2>&1
        return $exit_code
    else
        git -C "$HOME/dotfiles" $argv
    end
end
