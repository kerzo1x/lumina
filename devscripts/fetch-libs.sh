#!/bin/bash
# Downloads the jars of libs/ (not stored in git, see libs/README.md) and checks them against the exact files the
# game runs with. Used by CI; locally the files can also be copied from the game profile.
set -euo pipefail
cd "$(dirname "$0")/../libs"
fetch() {  # <file> <sha1> <url>
    if [ -f "$1" ] && echo "$2  $1" | sha1sum -c --quiet - 2>/dev/null; then return; fi
    curl -fsSL -o "$1" "$3"
    echo "$2  $1" | sha1sum -c --quiet -
}
fetch "VulkanMod-0.6.8+1.21.11.jar" f273dc13efe240532a36ee55fc2e3d88b642a76d \
      "https://cdn.modrinth.com/data/JYQhtZtO/versions/hWKRTXbQ/VulkanMod-0.6.8%2B1.21.11.jar"
fetch "modmenu-17.0.0.jar" 544a8b340ac3918d85bcc7d02eaff5372814354b \
      "https://cdn.modrinth.com/data/mOgUt4GM/versions/Tyk71iSw/modmenu-17.0.0.jar"
echo "libs ok"
