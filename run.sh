#!/bin/bash

echo "🚀 MentiMail Launcher"
echo "===================="
echo ""

cd "$(dirname "$0")"

# Build if needed
if [ ! -f ".build/arm64-apple-macosx/debug/MentiMail" ]; then
    echo "📦 First run - building project..."
    swift build
    echo ""
fi

# Kill old instance
pkill -9 MentiMail 2>/dev/null
sleep 0.2

# Launch the app
echo "✨ Launching MentiMail..."
"./.build/arm64-apple-macosx/debug/MentiMail" &
PID=$!

# Wait and activate
sleep 0.5
osascript -e "tell application \"System Events\" to set frontmost of first process whose unix id is $PID to true" 2>/dev/null

echo ""
echo "✅ MentiMail started (PID: $PID)"
echo ""
echo "💡 FONTOS - Billentyűzet használat:"
echo "   1. Kattints az alkalmazás ablakára egyet"
echo "   2. Most már működnie kell a billentyűzetnek"
echo "   3. Ha mégsem, nyomd meg Command+Tab-ot kétszer"
echo ""
