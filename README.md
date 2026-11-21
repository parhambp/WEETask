# WEETask

A pixel-art task manager with **real-time deadlines**, **nested subtasks**, **XP and ranks**, and **image-based themes**. Built with Godot 4.7 (GDScript only).

## Features

- **Tasks with real deadlines** - set a duration, watch the time run, get 50% / 80% warnings and time-up alerts.
- **Nested subtasks** - break work down as deep as you like; collapse and expand branches.
- **XP and ranks** - completing tasks earns XP, failing costs XP. Colored orbs fly into an animated XP bar and you rank up as you grow.
- **Stats panel** - done / failed / pending at a glance.
- **Themes** - fully image-based themes (buttons, rows, dialogs, backgrounds, animations, custom strings and fonts). Import your own from Settings, with a built-in "How to make a theme" guide.
- **9 languages** - English, Persian, Russian, Arabic, Turkish, German, Japanese, Chinese, Hindi.
- **Backup and restore** - export and import all your tasks and XP from Settings -> Data.
- **Windowed or fullscreen** (F11) with adjustable UI scale.

## Download

Get the latest Windows build from the [Releases](../../releases) page. Unzip and run `WEETask.exe`.

> The exe is not code-signed, so Windows SmartScreen may warn you. Click **More info -> Run anyway**.

Your data is stored in your user profile (Godot `user://` folder), not next to the exe, so updating the app keeps your tasks.

## Run from source

1. Install [Godot 4.7](https://godotengine.org/download) (the .NET/mono build also works; no C# is used).
2. Clone this repo and open `project.godot` in Godot.
3. Press **F5**.

## Make your own theme

A theme is a folder with a `theme.json` file and an `Image` folder:

```json
{
  "name": "My Theme",
  "colors": { "text": "e8e8ec" },
  "slots": {
    "left_panel": { "image": "Image/left.png" },
    "right_area": { "image": "Image/right.png" },
    "button": { "normal": "Image/btn.png", "hover": "Image/btn_hover.png", "margin": 12 },
    "task_row": { "image": "Image/row.png", "margin": 12 }
  }
}
```

Every part is optional. Open **Settings -> Theme -> Import** and choose the theme folder. See `Themes/` for complete examples (animations, dialogs, custom strings).

## Project layout

- `Scripts/Core` - managers (settings, XP/ranks)
- `Scripts/Data` - task database and data manager
- `Scripts/Ui` - main UI, settings, theme manager
- `Themes/` - built-in themes
- `Lang/` - translations (JSON)
- `Shaders/` - XP bar wave shader

## Credits

Made with [Godot Engine](https://godotengine.org) (MIT).

## License

[MIT](LICENSE) (c) 2026 SnPStudio
