#!/bin/bash
# Archive Pagertron and upload it to TestFlight using the Apple account signed in
# to Xcode (Settings > Accounts). No API keys or secrets are used or stored here.
#
#   scripts/upload-testflight.sh          # archive + upload the current build number
#   scripts/upload-testflight.sh --bump   # add 1 to the build number first
#   ARCHIVE=path.xcarchive scripts/upload-testflight.sh   # upload an existing archive
#
# After processing, add the build to the internal TestFlight group "Tom".
set -euo pipefail
cd "$(dirname "$0")/.."
TEAM_ID="${TEAM_ID:-4FV4P73BFT}"
SCHEME="${SCHEME:-Pagertron}"
PROJECT="Pagertron/Pagertron.xcodeproj"
PBX="$PROJECT/project.pbxproj"

if [ "${1:-}" = "--bump" ]; then
  n=$(sed -nE 's/.*CURRENT_PROJECT_VERSION = ([0-9]+);.*/\1/p' "$PBX" | head -1)
  sed -i '' -E "s/CURRENT_PROJECT_VERSION = $n;/CURRENT_PROJECT_VERSION = $((n+1));/" "$PBX"
  echo "Build number $((n+1))"
fi
BUILD=$(sed -nE 's/.*CURRENT_PROJECT_VERSION = ([0-9]+);.*/\1/p' "$PBX" | head -1)

mkdir -p Pagertron/build
if [ ! -f Pagertron/build/ExportOptions.plist ]; then
  cat > Pagertron/build/ExportOptions.plist <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>${TEAM_ID}</string>
</dict></plist>
PL
fi

if [ -z "${ARCHIVE:-}" ]; then
  ARCHIVE="Pagertron/build/${SCHEME}-b${BUILD}.xcarchive"
  xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release -destination 'generic/platform=iOS' \
    -archivePath "$ARCHIVE" -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic archive \
    | grep -E "ARCHIVE (SUCCEEDED|FAILED)|error:" || true
fi
[ -d "$ARCHIVE" ] || { echo "Archive missing: $ARCHIVE" >&2; exit 1; }

rm -rf Pagertron/build/export
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist Pagertron/build/ExportOptions.plist \
  -exportPath Pagertron/build/export -allowProvisioningUpdates 2>&1 | tee Pagertron/build/upload.log \
  | grep -E "EXPORT|error|Upload succeeded|processing" || true
grep -q "Upload succeeded" Pagertron/build/upload.log && echo "Uploaded build $BUILD. It shows in TestFlight after processing (5-30 min)." \
  || { echo "Upload failed; see Pagertron/build/upload.log. A 'bundle version must be higher' error means: rerun with --bump." >&2; exit 1; }
