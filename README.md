# HANNES Terrain Toolkit for Godot

**Easy to learn. Powerful by design.**

A free, independent MIT-licensed toolkit that turns a static landscape into a playable, editable Godot scene. **Version 1.0.1 Stable**, tested with Godot 4.8 Standard. Written in GDScript. No service, account, telemetry, runtime libraries or HANNES installation required.

## Download

Get the installable addon ZIP from [GitHub Releases](https://github.com/FrankysDevCorner/HANNES-Godot-Toolkit/releases). You do not need the developer project or HANNES Terrain Studio.

## Your first terrain

1. Open a Godot 4.8 project and [install the addon](docs/INSTALLATION.md).
2. In the **HANNES** dock select **Import GLB…**. Pick a self-contained GLB from your Downloads folder, or **Project GLB…** for a file already in your project.
3. Choose **Quick Playtest** to prepare and walk the terrain immediately. Or choose **Open Terrain** to adjust width, depth and height first.
4. Use WASD and the mouse, Shift to sprint, Space to jump, R to reset, Escape to release the mouse. Select **Input** rather than 3D in Godot's embedded game. F8 stops play.

For a quick development test, open this repository as a Godot project and use the included sample GLBs in examples/. The developer project intentionally does not set a main scene.

The scrollable dock groups terrain, dimensions and advanced settings; status and Quick Playtest remain at the bottom. The question-mark button opens inline help.

Read the [quick start](docs/QUICK-START.md) for a manual workflow.

## Scope

Designed for planar heightfields with Y up. Large exact colliders, GLB imports and scene saves can pause the editor. Stage messages identify which operation is underway; no estimated percentage is displayed. The source GLB is never modified. The plugin does not change your main scene or input map. Generated scenes use ordinary Godot nodes. Keep referenced assets beside them.

## Project and license

HANNES Terrain Toolkit for Godot is an independently maintained companion to [HANNES Terrain Studio](https://github.com/FrankysDevCorner/HANNES). It also accepts suitable GLBs from other tools. MIT licensed.

[Architecture](docs/ARCHITECTURE.md) · [Tests](docs/TESTING.md) · [Roadmap](docs/ROADMAP.md) · [Changes](CHANGELOG.md) · [License](LICENSE) · [HANNES](https://github.com/FrankysDevCorner/HANNES)
