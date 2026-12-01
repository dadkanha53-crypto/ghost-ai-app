#!/usr/bin/env bash
# Turns a checkout of ghorbelhamdi/buddy-android (Apache-2.0) into the Ghost app. Run from the repo root.
set -euo pipefail
OLD=app.buddy.assistant; NEW=app.ghost.assistant
# 1. package rename (dirs, sources, manifest, gradle, JNI names, scripts)
for d in app/src/main/java app/src/github/java app/src/fdroid/java; do
  [ -d "$d/app/buddy" ] && git mv "$d/app/buddy" "$d/app/ghost"
done
grep -rlE 'app\.buddy\.assistant|app_buddy_assistant|app/buddy/assistant' . --exclude-dir=.git --exclude=rebrand.sh --exclude-dir=.github \
  | xargs sed -i -e 's/app\.buddy\.assistant/app.ghost.assistant/g' -e 's/app_buddy_assistant/app_ghost_assistant/g' -e 's#app/buddy/assistant#app/ghost/assistant#g'
# 2. visible name: the word Buddy (not class names, not BUDDY_ protocol markers)
find app/src/main/res -name '*.xml' | xargs sed -i -E 's/\bBuddy\b/Ghost/g'
find app/src -name '*.java' | xargs sed -i -E 's/"([^"\\]*)\bBuddy\b/"\1Ghost/g; s/\bBuddy\b([ ,.:;!?'"'"'])/Ghost\1/g' || true
sed -i -E 's/\bBuddy\b/Ghost/g' linux/system-prompt.md linux/lite-prompt.md linux/browser-prompt.md linux/AGENTS.md 2>/dev/null || true
sed -i 's#<string name="service_label">Ghost assistant#<string name="service_label">Ghost assistant#' app/src/main/res/values/strings.xml
# 3. no self-updater pointing at the original project: use the store-style build (Flavor.FDROID = true)
sed -i 's/FDROID = false/FDROID = true/' app/src/github/java/app/ghost/assistant/Flavor.java
# 4. speed: fewer screen reads, chained steps, short thinking
python3 - <<'PY'
import re
p='linux/system-prompt.md'; s=open(p).read()
s=s.replace("After every action, call read_screen again to check the result before the next step. Element ids change after each read_screen.",
 "SPEED: you are judged on speed. Think in one short line, never write plans. Do not call read_screen after every action: when the next step is obvious (open_app, tap a known button, type in a field you just tapped) chain the steps with do_steps in ONE call and read the screen once at the end. Call read_screen only when you need fresh element ids or must verify a result. Element ids change after each read_screen.")
open(p,'w').write(s)
p='linux/lite-prompt.md'; s=open(p).read()
s=s.replace("Before acting on the screen, call phone_read_screen, and again after every action:","SPEED: think in one short line; chain obvious steps in one do_steps call and read the screen only when you need fresh ids or to verify. Before acting on the screen, call phone_read_screen when you need ids:")
open(p,'w').write(s)
PY
# 5. icon: white ghost on dark
cat > app/src/main/res/drawable/ic_launcher_foreground.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#FFF4F4FF" android:pathData="M54,26c-11,0 -20,9 -20,20v30c0,1.6 1.8,2.5 3,1.4l5,-4.4l5.5,4.8c0.9,0.8 2.2,0.8 3.1,0l5.4,-4.7l5.4,4.7c0.9,0.8 2.2,0.8 3.1,0l5.5,-4.8l5,4.4c1.2,1.1 3,0.2 3,-1.4V46C74,35 65,26 54,26z"/>
    <path android:fillColor="#FF1B1B2F" android:pathData="M45,47m-4,0a4,5.5 0,1 1,8 0a4,5.5 0,1 1,-8 0M63,47m-4,0a4,5.5 0,1 1,8 0a4,5.5 0,1 1,-8 0"/>
    <path android:fillColor="#FF1B1B2F" android:pathData="M50,58h8c0,3 -1.8,5 -4,5s-4,-2 -4,-5z"/>
</vector>
XML
cat > app/src/main/res/drawable/ic_launcher_background.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#FF1B1B2F" android:pathData="M0,0h108v108h-108z"/>
</vector>
XML
cat > app/src/main/res/drawable/ic_launcher_monochrome.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#FF000000" android:pathData="M54,26c-11,0 -20,9 -20,20v30c0,1.6 1.8,2.5 3,1.4l5,-4.4l5.5,4.8c0.9,0.8 2.2,0.8 3.1,0l5.4,-4.7l5.4,4.7c0.9,0.8 2.2,0.8 3.1,0l5.5,-4.8l5,4.4c1.2,1.1 3,0.2 3,-1.4V46C74,35 65,26 54,26z"/>
</vector>
XML
# 6. Apache-2.0 attribution
cat > NOTICE <<'TXT'
Ghost
Based on Buddy (https://github.com/ghorbelhamdi/buddy-android), Copyright its contributors, licensed under the Apache License 2.0 (see LICENSE).
Modified: renamed to Ghost (package, name, icon), self-updater disabled, agent prompts tuned for fewer screen reads.
TXT
