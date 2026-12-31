# Screenshot Clipboard

Copy new Mac screenshots while keeping the original PNG files.

I take a screenshot and usually want to paste it straight into a message. I also want to be able to find the file after I copy something else. This little Mac tool does both.

[Try the interactive demo](https://jimcoleman1982.github.io/screenshot-clipboard/) · [Step-by-step setup](SETUP.md) · [Agent prompt](PROMPT.md)

The browser demo uses sample filenames and its own pretend clipboard. The Mac tool can replace your real clipboard. You can also open `docs/index.html` locally.

## Set it up with an AI agent

Give this prompt to Codex, Claude Code or Antigravity on your Mac.

```text
Help me set up Screenshot Clipboard on my Mac.
https://github.com/jimcoleman1982/screenshot-clipboard

Read README.md, AGENTS.md and SETUP.md before running anything. Use a new local folder. Review the source and tell me what it will access and change. Ask before installing dependencies or making persistent changes. Build and run the dry tests without touching my clipboard. Ask before reading my screenshots, starting a watcher or changing my clipboard. Keep it foreground only. Show me how to stop it. Keep my files and results private. Tell me what passed, what you skipped and how to remove it.
```

## Requirements

macOS 13 or later and the Swift compiler from Xcode or Apple Command Line Tools. No third-party Swift packages are required.

## Setup

Download the [source](https://github.com/jimcoleman1982/screenshot-clipboard) with Code > Download ZIP. Extract it to a private folder. In Terminal, type `cd `, drag the extracted folder into the window and press Return. Or, if you already use Git, run the following from a directory you own.

```sh
git clone https://github.com/jimcoleman1982/screenshot-clipboard.git
cd screenshot-clipboard
```

1. Run `swiftc --version` in Terminal. If it is unavailable, install Apple's Command Line Tools with `xcode-select --install` and finish the Apple installer before continuing.
2. From the project folder run `sh build.sh` and `sh test.sh`. The tests create tiny synthetic images in a temporary folder and never touch your clipboard.
3. Press Shift + Command + 5 and look at Options > Save to. Find your actual screenshot folder. Use Finder to verify the prefix of the files, especially if your Mac uses another language. This utility expects PNG files.
4. Check an existing, non-sensitive PNG with `.build/screenshot-clipboard --once --dry-run --folder "$HOME/Desktop" --prefix Screenshot`. Replace the folder and prefix as needed. Quote any prefix with spaces.
5. Only when you are ready to replace the current clipboard, run the watch command below. Take a harmless test screenshot and press Command + V in a blank note. Leave that Terminal open while using the watcher.
6. Return to the same Terminal and press Control + C to stop.

## Test with temporary data

```sh
sh test.sh
```

## Run

```sh
.build/screenshot-clipboard --watch --folder "$HOME/Desktop" --prefix Screenshot
```

## How it works

The watcher listens for directory events, waits briefly for writes to finish and checks only matching regular PNG files in that folder. It ignores subfolders, symbolic links and files already present at startup. If several files arrive together, the most recently modified match wins. An unrelated folder event will not re-copy the last screenshot. Files over 128 MiB and images above 80 million pixels are skipped.

Use `--once` to explicitly copy the newest existing match and exit. Add `--dry-run` to either mode to validate without replacing the clipboard. If you omit `--folder`, the tool checks the macOS screenshot preference, then falls back to Desktop. The default prefix is `Screenshot`. For a localized name, pass the exact starting text, for example `--prefix "Captura de pantalla"`.

## Privacy

Real copy mode clears the old clipboard and supplies PNG data, plus TIFF when available. Clipboard history tools or Universal Clipboard may retain or sync images independently. Anyone who can put a matching image in that folder can change what you paste while the watcher runs. Use a trusted local folder. The utility performs no network calls, writes no image history and never deletes your screenshots.

## Troubleshooting

**No matching PNG.** Check the folder, filename prefix and format. If screenshots are saved only to Clipboard, there is no file for this tool to read.

**No access.** Give Terminal permission only for the chosen folder if macOS asks, or choose a different folder. No accessibility permissions are needed.

**Build error.** Check `xcode-select -p` and `swiftc --version`. Run both shell scripts from the extracted directory, not inside the ZIP.

**The folder moved.** Stop and restart the command with its new path.

## Undo

Press Control + C in the watcher Terminal. Copy something harmless to replace its last clipboard item if needed. The build lives in `.build/` inside the project. Remove that directory or the whole project when you are finished. Screenshots stay in their original folder. No login item or LaunchAgent is installed.

## License

[MIT](LICENSE) for the original code and demo. External tools keep their own licenses.
