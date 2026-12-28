# arc-split

Opens a link in an Arc split next to the current tab.

```sh
arc-split https://example.com      # a link
arc-split --clip                   # the link from the clipboard
arc-split --link "Learn more"      # a link from the current page, by text or address
arc-split --link docs --nth 2      # the second match
arc-split --links                  # links on the current page, as JSON
arc-split --json https://example.com   # prints {"url": ..., "tab": ID} for the new pane
arc-split --urls                   # addresses of every pane of the split in front
arc-split --copy                   # the same, copied to the clipboard
arc-split --state ID               # "open" or "closed" for that pane
arc-split --close ID               # close that pane
```

## Install

Needs macOS and the Xcode Command Line Tools.

```sh
git clone https://github.com/inem/arc-split ~/Code/arc-split
make -C ~/Code/arc-split
ln -s ~/Code/arc-split/arc-split ~/.local/bin/arc-split
```

For the hotkey, add this to `~/.hammerspoon/init.lua`:

```lua
_G.arcSplit = dofile(os.getenv("HOME") .. "/Code/arc-split/hotkey.lua").start()
```

⌃⇧V in Arc does the same as `--clip`, ⌃⇧C the same as `--copy` (Hammerspoon, `hotkey.lua`).

Exit codes: 0 opened, 2 Arc not running, 3 no permission or no answer,
4 no such link or no address prompt, 5 several links match, 6 no new pane.

## How it works

Arc's AppleScript dictionary has no splits. `open-split` (Swift) presses
View > Add Split View through Accessibility and enters `about:blank` in the
prompt; its keys go to Arc's process only. `arc-split` then sets the real
address on the new pane through AppleScript. The link is never typed into the
prompt, because Arc can send typed text to web search.

`split-urls` (Swift) reads the panes the same way: each page shown in the front
window is a web area with its own address, found through Accessibility.

The menu item is found by its English title. The app that runs the command
needs Accessibility and Automation (Arc) permissions. Arc comes to the front.

Checked with Arc 1.174.1.
