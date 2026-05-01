# MacClipper Clean Install

Run this before installing a fresh MacClipper DMG if you want to remove old app copies without touching your saved clips.

## One-line command

```bash
curl -fsSL https://raw.githubusercontent.com/Userbro20/macclipper-clean-install/main/macclipper-clean-install.sh | bash
```

## What it removes

- Old `MacClipper.app`, `MacClipper Dev.app`, and `MacClipper Uninstaller.app` copies from `/Applications`, `~/Applications`, `~/Desktop`, and `~/Downloads`
- MacClipper cache folders
- MacClipper log folders

## What it keeps

- Your saved clips
- Your MacClipper settings
- Your selected clip folder path

That means the new DMG can install cleanly without piling up duplicate MacClipper app bundles, while your clip library stays where it already lives.

## Optional dry run

```bash
curl -fsSL https://raw.githubusercontent.com/Userbro20/macclipper-clean-install/main/macclipper-clean-install.sh | bash -s -- --dry-run
```

The dry run prints what would be removed without deleting anything.