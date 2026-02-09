# Readies

A Windower addon for Final Fantasy XI that displays animated toast notifications when monsters ready their abilities. Only shows abilities for your current battle target.

## Features

- **Smart Filtering**: Only displays abilities from monsters you're currently targeting
- **Animated Toasts**: Smooth slide-in/slide-out animations with customizable timing
- **Multiple Toasts**: Supports up to 3 simultaneous toast notifications stacked vertically
- **Fully Customizable**: Adjust position, font, size, color, duration, and more
- **Persistent Settings**: Save your preferences to XML configuration file

## Installation

1. Copy the `readies` folder to your Windower `addons` directory
2. Load the addon in-game with: `//lua load readies`

## Usage

The addon automatically monitors chat for "readies" messages. When a monster you're targeting readies an ability, a toast notification will appear on screen.

### Commands

- `//readies` or `//rd` - Main command prefix
- `//readies test [text]` - Show a test toast (default: "Meteor")
- `//readies pos <x> <y>` - Set toast position on screen
- `//readies size <px>` - Set font size in pixels
- `//readies font <name>` - Set font name (e.g., "consolas", "arial")
- `//readies duration <sec>` - Set display duration in seconds
- `//readies clear` - Clear all active toasts
- `//readies save` - Save current settings to XML
- `//readies reload` - Reload settings from XML file
- `//readies debug` - Toggle debug output
- `//readies help` - Display command help

### Examples

```
//readies pos 960 400
//readies size 28
//readies font arial
//readies duration 5.0
//readies test Meteor
```

## Configuration

Settings are stored in `data/settings.xml` and can be edited manually or via in-game commands.

### Default Settings

- **Position**: x=960, y=400
- **Font**: Consolas, size 24
- **Color**: RGB(255, 80, 80) - Red
- **Duration**: 3.0 seconds
- **Animation**: 250ms enter, 200ms exit
- **Background**: Visible with 160 alpha

## How It Works

1. Monitors incoming chat messages for the word "readies"
2. Extracts the monster name (before "readies") and ability name (after "readies")
3. Compares the monster name with your current battle target (ignoring "The " prefix)
4. If they match, displays an animated toast notification
5. Toasts slide in from the right, display for the configured duration, then slide out

## Technical Details

- Uses Windower's `texts` library for rendering
- Implements object pooling for efficient text object reuse
- Smooth cubic easing animations for enter/exit transitions
- Handles special characters and control bytes in chat messages
- Automatically filters out ".1" suffix and trailing periods from ability names

## Version

1.0

## Author

Jay Simons

## License

Copyright (c) 2026, Jay Simons. All rights reserved.

See the license header in `readies.lua` for full terms.
