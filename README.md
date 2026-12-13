# ScopeWATCH

A tiny macOS menu bar utility (Apple Silicon, macOS 13+, no dependencies).
When Safe Exam Browser launches, ScopeWATCH quits it automatically and reopens
any apps that were closed in the meantime.

## Build

Requires Xcode Command Line Tools.

```bash
./build.sh
cp -R build/ScopeWATCH.app /Applications/
open /Applications/ScopeWATCH.app
```

## Use

Click the eye icon in the menu bar:
- **Monitoring** — turn watching on/off (remembered between launches).
- **Open at Login** — start automatically.
- **Quit ScopeWATCH**.
