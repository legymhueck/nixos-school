# ~/.bashrc for the m account on the school machines.
#
# Tracked in the nixos-school repo and deployed as a symlink into the
# read-only Nix store by system.activationScripts.userBashrc. Edit this repo
# copy and rebuild; editing ~/.bashrc directly will fail.

# Rebuild this machine from the published flake.
#
# The flake label is the hostname, which flake.nix sets from the machine's own
# label, so there is nothing machine-specific to hardcode here.
#
# This points at GitHub rather than /etc/nixos on purpose: it works whether or
# not this machine ever cloned the repository, and it always builds exactly
# what is pushed. That also means a rollout needs no git pull -- push the
# change, then run nrs.
alias nrs="sudo nixos-rebuild switch --flake github:legymhueck/nixos-school#$(hostname)"

# Same, without switching. Use this to check a change before applying it.
alias nrs-dry="sudo nixos-rebuild dry-build --flake github:legymhueck/nixos-school#$(hostname)"

# Build from a local clone instead, for testing a change before pushing it.
# Only useful on a machine that has the repository checked out.
alias nrs-local="sudo nixos-rebuild switch --flake /etc/nixos#$(hostname)"

# Move the pinned nixpkgs inputs forward. This one needs a clone, since it
# rewrites flake.lock in the working tree.
alias nrs-update="sudo nix flake update /etc/nixos"
