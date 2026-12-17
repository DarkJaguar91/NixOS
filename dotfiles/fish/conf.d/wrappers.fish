# /run/wrappers/bin holds the setuid sudo, su, etc. It must come before
# /run/current-system/sw/bin, whose sudo is the unprivileged store copy
# ("sudo must be owned by uid 0 and have the setuid bit set"). Shells started
# by herdr-core inherit its environment, which can have the two in the wrong
# order; -m moves the entry to the front if it's already in PATH.
fish_add_path -gm /run/wrappers/bin
