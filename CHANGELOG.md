# Changelog

## 1.0.2

### Fixed

- **Compatibility**: Qualified the theme color reference as `Commons.Color.foreground` and added `import qs.Commons as Commons`, so the widget loads on Omarchy 4.5 / 4.6+ (Qt 6.12), where the new `QtQuick.Color` type shadows a bare `Color`.
- **Install**: The bar widget now resolves the bundled rename script from the plugin's own directory instead of invoking it by bare command name, so renaming works after a standard `omarchy plugin add` with no manual `PATH` setup.
- **Security**: Added Lua-string escaping for workspace names to prevent configuration injection. Workspace names are now validated against a strict allowlist (alphanumeric, underscores, hyphens) and escaped before being written to `hyprland.lua`. This prevents injection of arbitrary Lua code through malicious workspace names.

## 1.0.1

### Fixed

- **Uninstall fallback**: Added `clonedFrom` metadata so uninstalling the plugin automatically restores the default `omarchy.workspaces` widget in your bar. Previously, removing the plugin left a broken reference and the workspace numbers disappeared.

### Changed

- Lowercased plugin ID from `io.github.MBhalkar.workspace-rename` to `io.github.mbhalkar.workspace-rename` for consistency.
- Removed unused manifest fields (`homepage`, `repository`, `keywords`, `keepLoaded`, `permissions`) that are not used by the omarchy plugin system.

### Migration

If you installed this plugin before v1.0.1, run:

```bash
omarchy plugin update io.github.mbhalkar.workspace-rename
```

This pulls the fix so uninstalling will correctly restore `omarchy.workspaces`.

## 1.0.0

Initial release.

- Click-to-rename workspace widget for the omarchy bar
- Interactive GUI panel with text input
- CLI tool (`omarchy-workspace-rename`) for renaming via terminal
- Persistent names stored in `~/.local/share/omarchy-workspace-rename/`
- Hyprland config auto-update with backup
