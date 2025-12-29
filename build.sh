#!/bin/bash

# Build script for Autobattler
# Creates .love file and optionally builds for platforms

GAME_NAME="autobattler"
VERSION="1.0.0"

echo "🎮 Building $GAME_NAME v$VERSION"
echo "================================"

# Create build directory
mkdir -p build

# Create .love file
echo "📦 Creating .love file..."
zip -9 -r "build/${GAME_NAME}.love" . \
    -x "*.git*" \
    -x "docs/*" \
    -x "build/*" \
    -x "*.love" \
    -x ".DS_Store" \
    -x "build.sh" \
    -x "README.md" \
    -x "*.md"

echo "✅ Created build/${GAME_NAME}.love"

# Test the .love file
echo ""
echo "🧪 Testing .love file..."
if command -v love &> /dev/null; then
    echo "   Love2D found! You can run: love build/${GAME_NAME}.love"
elif [ -d "/Applications/love.app" ]; then
    echo "   Love2D found in Applications!"
    echo "   Run: /Applications/love.app/Contents/MacOS/love build/${GAME_NAME}.love"
else
    echo "   ⚠️  Love2D not found in PATH. Install from https://love2d.org"
fi

echo ""
echo "📁 Build complete! Files in ./build/"
ls -la build/

echo ""
echo "📖 Next steps:"
echo "   • See docs/BUILDING.md for platform-specific builds"
echo "   • Use 'makelove' for automated multi-platform builds:"
echo "     pip install makelove && makelove --init && makelove"

