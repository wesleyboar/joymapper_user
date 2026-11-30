To sync [JoyMapper](https://diaohs.com/joymapper/) settings —

`~/Library/Containers/com.diaohs.joym/Data/Library/Application Support/com.diaohs.joym/settings.bin`

— between different users on the same system.

## Usage

Run `./joymapper.sh` to choose an action interactively, or run:

- `./joymapper.sh save` — Copies the live settings into this repo and regenerates `settings.readable.json`. Run after changing mappings in the app.
- `./joymapper.sh apply` — Copies this repo's `settings.bin` onto the live path (e.g. to apply settings pulled from another account). Quit JoyMapper first. Backs up the live file and asks for confirmation.

The `_accessibility/joymapper.sh` shortcut points here. To create it, run this from `_accessibility`:

```bash
ln -s joymapper_user/joymapper.sh joymapper.sh
```

> [!NOTE]
> Nothing runs automatically — run `./joymapper.sh save` whenever you want to sync, then review `git diff -- settings.readable.json` and commit/push at will.

> [!WARNING]
> **Do not symlink JoyMapper's settings path to this repo**, because JoyMapper can't reliably read/write through a symlink that points outside its container (because it is sandboxed) — it silently resets to a fresh trial when it fails to load settings that way.
