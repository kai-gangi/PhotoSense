#!/bin/bash
# filepath: /Users/kaikai/Stuff/cs/side-projects/PhotoSense/Scripts/import_photos_with_metadata.sh
#
# Purpose: Import photos to simulator with proper creation dates preserved
# Usage: ./import_photos_with_metadata.sh

PHOTOS_DIR="$HOME/Desktop/PhotoSenseTestPhotos"

# Get the booted simulator device ID
DEVICE_ID=$(xcrun simctl list devices | grep "Booted" | grep -oE '[A-F0-9-]{36}' | head -1)

if [ -z "$DEVICE_ID" ]; then
    echo "❌ No booted simulator found. Please start your iOS Simulator first."
    exit 1
fi

echo "📱 Found simulator: $DEVICE_ID"
echo "📂 Importing photos from: $PHOTOS_DIR"
echo ""

# Use xcrun simctl addmedia which preserves file metadata
count=0
for photo in "$PHOTOS_DIR"/*.{jpg,jpeg,png,JPG,JPEG,PNG}; do
    if [ -f "$photo" ]; then
        xcrun simctl addmedia "$DEVICE_ID" "$photo"
        count=$((count + 1))
        echo "✓ Imported: $(basename "$photo")"
    fi
done

echo ""
echo "✅ Successfully imported $count photos to simulator!"
echo "🎉 Photos should now have their original creation dates."