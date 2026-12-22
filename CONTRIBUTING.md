# Contributing to Deskbuddy

Thanks for helping improve **Deskbuddy**! Every bug report, feature idea, sprite pack, and pull request is welcome.

Please make sure to read our [Code of Conduct](CODE_OF_CONDUCT.md) before participating.

---

## Ways to Contribute

- **Report Bugs:** Open an issue on [GitHub Issues](https://github.com/simplylovelydev/deskbuddy/issues) with your macOS version, Mac chip, Deskbuddy version (`Settings → General → Updates`), and steps to reproduce.
- **Suggest Features:** Share ideas for new integrations, animations, expressions, or UX improvements.
- **Submit Code or Fixes:** Fork the repository, make your change on a feature branch, and open a pull request against `main`.
- **Create Sprite Packs:** Design custom pixel-art packs (folder or `.zip`) following the pose naming conventions below.

---

## Local Development Setup

```bash
git clone https://github.com/simplylovelydev/deskbuddy.git
cd deskbuddy
open Deskbuddy.xcodeproj
```

- **Target:** `Deskbuddy` (macOS, Apple Silicon)
- **Before opening a PR:**
  - Build cleanly in Xcode (`⌘B`) with **0 errors and 0 new warnings**.
  - Avoid committing personal Xcode state (`xcuserdata/`, `.DS_Store`, or `build/`).
  - Keep toggles left-aligned in `SettingsView.swift` using `leftAlignedToggle`.
  - Respect battery/eco-idle behavior — avoid adding continuous background polling loops.
  - Do not bump `MARKETING_VERSION` or `CURRENT_PROJECT_VERSION` unless you are cutting a release.

---

## Pull Request Checklist

1. Fork and create a branch (e.g. `fix/fullscreen-menu` or `feat/custom-pose`).
2. Keep changes focused and minimal.
3. Describe what changed, why, and how you tested it (attach a screenshot or short clip for UI changes).
4. Submit your PR to `main`.

---

## Custom Sprite Pack Contributions

Deskbuddy loads custom packs from folders or `.zip` archives using the folder name as the pack name.

- **Core Poses (10):** `idle`, `blush`, `kiss`, `sit`, `surprised`, `music`, `dance1`, `dance2`, `walk1`, `walk2`
- **Optional Extra Expressions (9):** `thinking`, `writing`, `call`, `coding`, `reading`, `celebrate`, `sleepy`, `wave`, `angry`

Any missing optional pose automatically adjusts to the closest available pose inside the pack.

---

## License

By contributing to Deskbuddy, you agree that your contributions will be licensed under the [MIT License](LICENSE.md).
