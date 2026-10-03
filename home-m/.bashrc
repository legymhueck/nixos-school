# ~/.bashrc for the m account on the school machines.
#
# Tracked in the nixos-school repo and deployed as a symlink into the
# read-only Nix store by system.activationScripts.userBashrc. Edit this repo
# copy and rebuild; editing ~/.bashrc directly will fail.

# Rebuild this machine. The flake label is the hostname, which flake.nix sets
# from the machine's own label, so there is nothing machine-specific to
# hardcode here.
alias nrs="sudo nixos-rebuild switch --flake /etc/nixos#$(hostname)"

# Same target, without switching. Useful for checking a change first.
alias nrs-dry="sudo nixos-rebuild dry-build --flake /etc/nixos#$(hostname)"

# Update the pinned inputs, then show what would change.
alias nrs-update='sudo nix flake update /etc/nixos'
