# selectric-mode

![MELPA](https://melpa.org/packages/selectric-mode-badge.svg)
![MELPA Stable](https://stable.melpa.org/packages/selectric-mode-badge.svg)

![IBM
Selectric](https://upload.wikimedia.org/wikipedia/commons/9/9f/IBM_Selectric.jpg)

*Photo By Oliver Kurmis - Self-photographed, CC BY 2.5,
https://commons.wikimedia.org/w/index.php?curid=104015*

Make your Emacs sound like a proper typewriter. Extremely useful if you
have a puny, silent, rubberish, non-clicky keyboard.

"I noticed this in the Spacemacs config and have it set up for occasional use.
Makes writing documentation feel more important." -- mcguire on Hacker News

The sound of the typewriter moving and typing was recorded by a person
nicknamed "secretmojo" and is available on
https://www.freesound.org/people/secretmojo/sounds/224012/ and the bell
was extracted from https://freesound.org/people/knufds/sounds/345955/,
recorded by "knufds", both available under a Creative Commons
license. The sound of the margin bell, was extracted from
https://www.youtube.com/watch?v=vOIPN70f_-I by Joe Heyming.

To install it, simply add it to your load-path, require it:

```elisp
(add-to-list 'load-path "~/.emacs.d/plugins/selectric-mode")
(require 'selectric-mode)
```

And then activate/deactivate with M-x `selectric-mode`. When it's
activated, you'll hear a typing sound for confirmation. When it
deactivates, you'll hear a carriage movement sound instead.
Selectric mode requires `afplay` on macOS or `aplay` on other platforms
and will not activate when the required player is unavailable.

By default, the margin bell rings when text crosses `fill-column`. Set
`selectric-margin-bell` to `nil` to disable it.

Alternatively, you can install it from [MELPA](https://melpa.org).To
install it, type <kbd>M-x package-install [ret] selectric-mode</kbd>

![selectric-mode on
MELPA](https://raw.githubusercontent.com/wiki/rbanffy/selectric-mode/melpa.png)

## Testing

Run the byte compiler, ERT test suite, and documentation checks with:

```sh
make check
```
