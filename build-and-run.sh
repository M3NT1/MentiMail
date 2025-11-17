#!/bin/bash

echo "🔨 MentiMail Build Script"
echo "========================="
echo ""

# Build the project
echo "📦 Building project..."
swift build -c release

if [ $? -ne 0 ]; then
    echo "❌ Build failed!"
    exit 1
fi

echo "✅ Build successful!"
echo ""

# Create app bundle
echo "📱 Creating app bundle..."
APP_NAME="MentiMail"
BUILD_DIR=".build/release"
APP_BUNDLE="$APP_NAME.app"

# Remove old bundle if exists
rm -rf "$APP_BUNDLE"

# Create bundle structure
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# Copy executable
cp "$BUILD_DIR/$APP_NAME" "$APP_BUNDLE/Contents/MacOS/"

# Create Info.plist
cat > "$APP_BUNDLE/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>MentiMail</string>
    <key>CFBundleIdentifier</key>
    <string>com.mentimail.app</string>
    <key>CFBundleName</key>
    <string>MentiMail</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticTermination</key>
    <true/>
    <key>NSSupportsSuddenTermination</key>
    <true/>
</dict>
</plist>
EOF

echo "✅ App bundle created: $APP_BUNDLE"
echo ""
echo "🚀 Launching MentiMail..."
open "$APP_BUNDLE"

echo ""
echo "✨ Done! MentiMail should be starting..."
