# yorha-shot: region screenshots and recordings

Copied from https://github.com/ooNyxoo/umbriel-dots (commit ae00b39), whose
selector is modelled on the YoRHa one in flick0/dotfiles. Neither file came with
a licence. Installed by `modules/desktop/shells/yorha-shot.nix`, with noctalia
as the shell only.

Drag a box, then Enter or Space takes it; Esc or right click cancels. Saved to
~/Pictures/Screenshots and copied.

    yorha-shot          screenshot of a region
    yorha-shot video    record a region, or stop the running recording
    yorha-shot screen   record the focused monitor, or stop the running recording
    yorha-shot stop     stop the running recording

While it records, the bar shows a timer (noctalia plugin in
dotfiles/noctalia/plugins/yorha-rec); clicking it stops too.

Recordings (with the sound that's playing, not the microphone) go to
~/Videos/Recordings.

Changed here: captures the monitor named in `YORHA_OUTPUT` (the `yorha-shot`
command sets it to the focused one) instead of always the first. Video mode is
ours too: the same selector, in the error colour, starting wl-screenrec.
