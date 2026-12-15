#!/bin/bash
set -e

export FrameworkPathOverride=/opt/homebrew/opt/mono/lib/mono/4.7.2-api

if [ -z "${RimWorldDir}" ]; then
  echo "RimWorldDir is not set. Export it to your RimWorld install before building." >&2
  exit 1
fi

# Local mods sit beside the game's own Data folder, because GenFilePaths.GetOrCreateModsFolder
# takes the parent of the data path. 1.6 and 1.7.4985 kept Data directly in RimWorldDir;
# 1.7.5037 moved it into RimWorld.app, and with it the folder the game reads mods from.
# RimWorldModsDir overrides the lookup.
if [ -n "${RimWorldModsDir}" ]; then
  MODS_DIR="${RimWorldModsDir}"
elif [ -d "${RimWorldDir}/Data" ]; then
  MODS_DIR="${RimWorldDir}/Mods"
elif [ -d "${RimWorldDir}/RimWorld.app/Data" ]; then
  MODS_DIR="${RimWorldDir}/RimWorld.app/Mods"
else
  echo "No Data folder in ${RimWorldDir} or its RimWorld.app, so the mods folder is unknown." >&2
  echo "Set RimWorldModsDir to the folder the game reads local mods from." >&2
  exit 1
fi

rm -Rf release
dotnet build rimworld-caravans-critically-enhanced.sln -c Release
mkdir -p release

cp -r About release/About

# Stage 1.6 by naming what ships, rather than copying it wholesale and deleting
# afterwards. The other mods in this workspace shipped their C# source and the
# vendored Harmony reference to every subscriber that way for a year. An allow-list
# is also the shape that stays correct when a folder is added: a new source folder
# is simply not staged, where a deny-list ships it until somebody notices.
mkdir -p release/1.6/Assemblies/net472

# Only our own assembly. Anything else here is a build artefact or a game assembly
# RimWorld already has loaded, and ModAssemblyHandler.ReloadAll loads every .dll at
# any depth, filtered on extension alone, so shipping one is not inert. The vendored
# 0Harmony.dll under Libraries/ is reference-only and is never staged.
cp 1.6/Assemblies/net472/CaravansCriticallyEnhanced.dll release/1.6/Assemblies/net472/

cp -r 1.6/Defs release/1.6/Defs
cp -r 1.6/Languages release/1.6/Languages

# 1.6/Patches holds the XML PatchOperations the game reads beside the C# Harmony patches it does not.
# RimWorld globs *.xml from a folder named exactly Patches, so only the XML is staged.
mkdir -p release/1.6/Patches
cp 1.6/Patches/*.xml release/1.6/Patches/

# Languages carries a developer README. Keep only what the game loads.
find release/1.6/Languages -type f ! -name '*.xml' -delete

mkdir -p "${MODS_DIR}"
rm -Rf "${MODS_DIR}/CaravansCriticallyEnhanced"
cp -r release "${MODS_DIR}/CaravansCriticallyEnhanced"
rm -Rf release
