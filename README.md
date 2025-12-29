# Autobattler Prototype

A Love2D project featuring a controllable circle on a checkered background - the foundation for a 2D autobattler game.

## Requirements

- [Love2D](https://love2d.org/) (version 11.4 or later)

## How to Run

### macOS
```bash
# If Love2D is in Applications
/Applications/love.app/Contents/MacOS/love .

# Or if 'love' is in your PATH
love .
```

### Windows
```bash
# Drag the folder onto love.exe, or:
"C:\Program Files\LOVE\love.exe" .
```

### Linux
```bash
love .
```

## Controls

- **WASD** or **Arrow Keys** - Move the circle
- **ESC** - Quit

## Features

- ✨ Smooth 8-directional movement
- 🎨 Stylish checkered background with parallax
- 💫 Motion trail effect
- 🔮 Glowing player circle with bob animation
- 📐 Grid-based foundation (perfect for autobattler mechanics)

## Building Standalone Executables

Want to distribute your game? See **[docs/BUILDING.md](docs/BUILDING.md)** for complete instructions on building for:

- 🪟 **Windows** - .exe with bundled DLLs
- 🍎 **macOS** - .app bundle
- 📱 **iOS** - Xcode project for App Store
- 🤖 **Android** - APK for Google Play

### Quick Build

```bash
# Create .love file
./build.sh

# Or use makelove for all platforms
pip install makelove
makelove
```

## Next Steps for Autobattler

1. **Add Units** - Create different unit types with stats (HP, Attack, Speed)
2. **Grid System** - Implement tile-based placement
3. **Combat System** - Auto-attack nearest enemy
4. **Teams** - Player vs Enemy teams
5. **Shop Phase** - Buy/sell units between rounds
6. **Synergies** - Bonuses for unit combinations

## Project Structure

```
first-proj/
├── main.lua        # Main game code
├── conf.lua        # Love2D configuration
├── build.sh        # Build script
├── makelove.toml   # Multi-platform build config
├── docs/
│   └── BUILDING.md # Complete build documentation
└── README.md       # This file
```

