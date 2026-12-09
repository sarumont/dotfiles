return {
    profiles = {
        default = {
            -- Native menu bar right of the notch already shows notifications,
            -- volume, wifi, battery, control center and clock.
            trailing = { "media", "system-stats" },
            -- Bar replaces the native menu bar left of the notch (apple/app
            -- menus collapse into the bar); native tray icons stay visible on
            -- the right. Partial width keeps macOS from auto-hiding the menu bar.
            workspaceBar = {
                position = "overlappingMenuBar",
                fullWidth = false,
                notchMode = "fillLeftOfNotch",
            },
        },
    },
}
