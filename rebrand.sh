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
find app/src/main/res -name '*.xml' | xargs perl -pi -e 's/Buddy(?![A-Z])/Ghost/g'
find app/src -name '*.java' | xargs sed -i -E 's/"([^"\\]*)\bBuddy\b/"\1Ghost/g; s/\bBuddy\b([ ,.:;!?'"'"'])/Ghost\1/g' || true
perl -pi -e 's/Buddy(?![A-Z])/Ghost/g' docs/GUIDE.md linux/system-prompt.md linux/lite-prompt.md linux/browser-prompt.md linux/AGENTS.md 2>/dev/null || true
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
# 5. visuals: ghost mascot, launcher icon, soft purple palette
python3 "$(dirname "$0")/ghostart.py" app/src/main/res
J=app/src/main/java/app/ghost/assistant
python3 - <<'PY'
import re
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b)
    open(J+f,"w").write(s)
edit("Theme.java",[
 ('{"#D97757", "Coral"}','{"#A78BFA", "Ghost"}'),
 ("set(0xFF121110, 0xFF1D1B19, 0xFF2A2724, 0xFF24221F, 0xFF0F0E0D)","set(0xFF14111C, 0xFF1E1A2A, 0xFF2B2640, 0xFF251F36, 0xFF0F0C16)"),
 ("set(0xFFF6F2EC, 0xFFFFFFFF, 0xFFEEE7DE, 0xFFFFFFFF, 0xFF24211E)","set(0xFFF5F0FF, 0xFFFFFFFF, 0xFFEBE3FF, 0xFFFFFFFF, 0xFF241B3D)"),
 ("Ui.TEXT = 0xFFF3EFE8;","Ui.TEXT = 0xFFF4F0FF;"),("Ui.TEXT2 = 0xFFC9C3B9;","Ui.TEXT2 = 0xFFCFC8E6;"),("Ui.MUTED = 0xFFA39D93;","Ui.MUTED = 0xFFA79FC4;"),
 ("Ui.TEXT = 0xFF1F1B17;","Ui.TEXT = 0xFF1F1830;"),("Ui.TEXT2 = 0xFF4A443D;","Ui.TEXT2 = 0xFF4A4262;"),("Ui.MUTED = 0xFF6B635A;","Ui.MUTED = 0xFF6B6388;"),
 ("luminance(accent) > 0.45 ? 0xFF1A1714 : 0xFFFFFFFF","luminance(accent) > 0.3 ? 0xFF1E1236 : 0xFFFFFFFF"),
])
for f in ["Ui.java","Prefs.java","TermColors.java","SetupActivity.java","Theme.java"]:
    s=open(J+f).read().replace("D97757","A78BFA"); open(J+f,"w").write(s)
edit("Ui.java",[("USER = 0xFF4A3A2E","USER = 0xFF3B2F5C"),("BG = 0xFF121110, CARD = 0xFF1D1B19, CARD2 = 0xFF2A2724","BG = 0xFF14111C, CARD = 0xFF1E1A2A, CARD2 = 0xFF2B2640")])
s=open("app/src/main/res/values/strings.xml").read().replace('<string name="prefs_accent_coral">Coral</string>','<string name="prefs_accent_coral">Ghost</string>'); open("app/src/main/res/values/strings.xml","w").write(s)
PY
# 6. Apache-2.0 attribution
cat > NOTICE <<'TXT'
Ghost
Based on Buddy (https://github.com/ghorbelhamdi/buddy-android), Copyright its contributors, licensed under the Apache License 2.0 (see LICENSE).
Modified: renamed to Ghost (package, name, icon), self-updater disabled, agent prompts tuned for fewer screen reads.
TXT

# 7. Gemini voice input (own Google AI Studio key from Settings > connections)
cp "$(dirname "$0")/GeminiDictation.java" $J/GeminiDictation.java
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("Voice.java",[
 ("current != null || ClaudeDictation.active() || CodexDictation.active()","current != null || ClaudeDictation.active() || CodexDictation.active() || GeminiDictation.active()"),
 ('        if ("chatgpt".equals(Prefs.voiceEngine(c))) return unwatchOnError(l, CodexDictation.listen(c, l));',
  '        if ("chatgpt".equals(Prefs.voiceEngine(c))) return unwatchOnError(l, CodexDictation.listen(c, l));\n        if ("gemini".equals(Prefs.voiceEngine(c))) return unwatchOnError(l, GeminiDictation.listen(c, l));'),
 ("        if (CodexDictation.active()) {\n            CodexDictation.finish();\n            return;\n        }",
  "        if (CodexDictation.active()) {\n            CodexDictation.finish();\n            return;\n        }\n        if (GeminiDictation.active()) {\n            GeminiDictation.finish();\n            return;\n        }"),
 ("        if (CodexDictation.active()) {\n            CodexDictation.cancel();\n            return;\n        }",
  "        if (CodexDictation.active()) {\n            CodexDictation.cancel();\n            return;\n        }\n        if (GeminiDictation.active()) {\n            GeminiDictation.cancel();\n            return;\n        }"),
])
edit("SetupActivity.java",[
 ('{"chatgpt", "ChatGPT"}},\n                engine, false, v -> {','{"chatgpt", "ChatGPT"}, {"gemini", "Gemini"}},\n                engine, false, v -> {'),
 ('String engineNote = getString("claude".equals(engine)','String engineNote = "gemini".equals(engine) ? "Google Gemini, with your own Google AI Studio key (add it under connections). Understands Hindi, English and mixed speech. Your voice is sent to Google when you stop talking." : getString("claude".equals(engine)'),
])
PY
# 8. Antigravity: a model it lists but then rejects ("invalid model selection", e.g. a tier the plan lacks): retry once on its default model
python3 - <<'PY'
p="linux/buddy-run"; s=open(p).read()
a='''          jq -cn --arg s "$SID" --arg e "$(cat "$S/agy-error")" \\
            '{type:"result", subtype:"error", is_error:true, result:("Antigravity: " + $e), buddy_session:$s}' | post
'''
b='''          if ! { [ -n "${MODEL:-}" ] && [ -z "${AGY_RETRIED:-}" ] && grep -q -i 'invalid model selection' "$S/agy-error"; }; then
          jq -cn --arg s "$SID" --arg e "$(cat "$S/agy-error")" \\
            '{type:"result", subtype:"error", is_error:true, result:("Antigravity: " + $e), buddy_session:$s}' | post
          fi
'''
if a not in s: raise SystemExit("missing agy error block")
s=s.replace(a,b,1)
c='''    # a failed turn (quota reached, …) is already in the chat from its result; agy also exits non-zero and prints'''
d='''    if [ -n "${MODEL:-}" ] && grep -q -i 'invalid model selection' "$S/agy-error" 2>/dev/null; then
      event buddy_step "That model isn't available on this Antigravity account, so Ghost used Antigravity's default model instead."
      MODEL=""; EFFORT=""; AGY_RETRIED=1
      ended run_agy | stream_agy
      status=${PIPESTATUS[0]}
    fi
'''
if c not in s: raise SystemExit("missing agy anchor")
s=s.replace(c,d+c,1)
open(p,"w").write(s)
PY
bash -n linux/buddy-run || exit 1
# 9. Background mode for ALL chats: on by default once paired; existing chats switch over once; turning the global switch on applies it to every chat (a chat's own switch still works)
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("Prefs.java",[('getBoolean("bg_default", false)','getBoolean("bg_default", true)')])
edit("Sessions.java",[("        boolean older = load(); // chats from before Linux tools were per chat\n",
"""        boolean older = load(); // chats from before Linux tools were per chat
        if (!sp.getBoolean("bg_all_done", false) && Prefs.backgroundPaired(c) && Prefs.backgroundDefault(c)) {
            for (Session x : all) if (x.wantsOwn && !x.background) { x.background = true; save(x); }
            sp.edit().putBoolean("bg_all_done", true).apply();
        }
""")])
edit("BackgroundActivity.java",[("Prefs.backgroundDefault(this), on -> Prefs.setBackgroundDefault(this, on));",
"""Prefs.backgroundDefault(this), on -> {
                    Prefs.setBackgroundDefault(this, on);
                    if (on && Prefs.backgroundPaired(this)) {
                        ChatHub hub = ChatHub.get(this);
                        for (Sessions.Session x : new java.util.ArrayList<>(hub.sessions.all)) if (x.wantsOwn && !x.background) hub.setBackground(x, true);
                    }
                });""")])
PY
# 10. Chats list in Ghost style: purple ghost tile instead of agent initials, model-only subline; floating bubble off by default and not forced on while controlling
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("MainActivity.java",[
("        r.addView(agentTile(this, ses.backend));\n        LinearLayout col = column(this);",
 "        TextView gt = agentTile(this, \"agy\");\n        gt.setText(\"\\uD83D\\uDC7B\");\n        gt.setTextSize(20);\n        r.addView(gt);\n        LinearLayout col = column(this);"),
("new android.text.SpannableStringBuilder(Account.nameOf(ses.backend) + \" · \");","new android.text.SpannableStringBuilder(\"\");"),
])
edit("Prefs.java",[('getBoolean("bubble", true)','getBoolean("bubble_v2", false)')])
edit("Bubble.java",[("(Prefs.bubbleEnabled(svc) || controlling) && !inBuddy","Prefs.bubbleEnabled(svc) && !inBuddy")])
PY
# 11. Background taps: retry a refused touch once, and say the real reason in the tool result
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("Background.java",[("""        try {
            call(c, b.toString());
            return true;
        } catch (IOException e) {
            return false;
        }
    }

    /** The app in front""","""        lastGestureError = "";
        for (int attempt = 0; attempt < 2; attempt++) {
            try {
                call(c, b.toString());
                return true;
            } catch (IOException e) {
                lastGestureError = String.valueOf(e.getMessage());
                try { Thread.sleep(250); } catch (InterruptedException ie) { break; }
            }
        }
        return false;
    }

    static volatile String lastGestureError = "";

    /** The app in front""")])
edit("Tools.java",[('if (!ok) return done + " Call read_screen to see the result.";','if (!ok) return done + (Background.lastGestureError.isEmpty() ? "" : " Reason from the phone: " + Background.lastGestureError + ".") + " Call read_screen to see the result.";')])
PY
# 12. Theme: any accent the user picks recolours everything (surfaces and text tint with it); purple stays the default look
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("Theme.java",[("        Ui.ACCENT = accent;\n","""        if (accent != 0xFFA78BFA) {
            if (dark) {
                set(blend(accent, 0xFF0E0E10, 0.07f), blend(accent, 0xFF0E0E10, 0.11f), blend(accent, 0xFF0E0E10, 0.19f), blend(accent, 0xFF0E0E10, 0.15f), blend(accent, 0xFF0E0E10, 0.04f));
                Ui.TEXT = blend(accent, 0xFFF4F4F4, 0.05f);
                Ui.TEXT2 = blend(accent, 0xFFCCCCCC, 0.08f);
                Ui.MUTED = blend(accent, 0xFFA3A3A3, 0.10f);
                Ui.USER = blend(accent, Ui.BG, 0.32f);
            } else {
                set(blend(accent, 0xFFFFFFFF, 0.07f), 0xFFFFFFFF, blend(accent, 0xFFFFFFFF, 0.14f), 0xFFFFFFFF, blend(accent, 0xFF111111, 0.12f));
                Ui.TEXT = blend(accent, 0xFF1A1A1A, 0.10f);
                Ui.TEXT2 = blend(accent, 0xFF444444, 0.12f);
                Ui.MUTED = blend(accent, 0xFF6A6A6A, 0.14f);
                Ui.USER = blend(accent, Ui.CARD, 0.22f);
            }
        }
        Ui.ACCENT = accent;
""")])
edit("Ui.java",[('if ("agy".equals(backend)) return DARK ? 0xFFBFA9FF : 0xFF6A4FD0;','if ("agy".equals(backend)) return ACCENT_TEXT;')])
PY
# 13. A refused tap falls back to an accessibility click on the same element (same screen, never the real one)
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("Tools.java",[("""        boolean ok = gesture(p, longPress ? 700 : 60);
        String done = (ok ? (longPress ? "Long-pressed" : "Tapped")""","""        boolean ok = gesture(p, longPress ? 700 : 60);
        boolean viaNode = false;
        if (!ok && (n != null || hit != null)) {
            try {
                AccessibilityNodeInfo t = clickableAncestor(n != null ? n : hit, longPress);
                if (t != null && t.performAction(longPress ? AccessibilityNodeInfo.ACTION_LONG_CLICK : AccessibilityNodeInfo.ACTION_CLICK)) {
                    ok = true;
                    viaNode = true;
                }
            } catch (Throwable ignored) {
            }
        }
        String done = (ok ? (longPress ? "Long-pressed" : "Tapped")""")])
PY
# 14. Approvals never take over the screen: a notification plus the card inside the chat; plain-language labels
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("Bubble.java",[
("Prefs.hadReply(svc))) expand(); // (the chat list shows it too: issue #73)","Prefs.hadReply(svc))) postCardNotice(chat); // (the chat list shows it too: issue #73)"),
("                || (pendingConfirm != null && !cardListed)\n",""),
("        boolean show = !locked &&","        if (pendingConfirm == null) cancelCardNotice();\n        boolean show = !locked &&"),
("    /** Shows the card, or queues it while another one waits for the user. */","""    private void postCardNotice(String chat) {
        try {
            android.app.NotificationManager nm = svc.getSystemService(android.app.NotificationManager.class);
            nm.createNotificationChannel(new android.app.NotificationChannel("ghost_ask", "Needs your OK", android.app.NotificationManager.IMPORTANCE_HIGH));
            android.content.Intent i = chat == null ? new android.content.Intent(svc, MainActivity.class)
                    : new android.content.Intent(svc, ChatActivity.class).putExtra("id", chat);
            i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK | android.content.Intent.FLAG_ACTIVITY_CLEAR_TOP);
            nm.notify("ghost_ask", 1, new android.app.Notification.Builder(svc, "ghost_ask")
                    .setSmallIcon(R.drawable.ic_launcher_monochrome)
                    .setContentTitle("Ghost needs your OK")
                    .setContentText("Tap to see what it wants to do. Nothing happens until you say yes.")
                    .setAutoCancel(true)
                    .setContentIntent(android.app.PendingIntent.getActivity(svc, 21, i, android.app.PendingIntent.FLAG_IMMUTABLE | android.app.PendingIntent.FLAG_UPDATE_CURRENT))
                    .build());
        } catch (Throwable ignored) {
        }
    }

    private void cancelCardNotice() {
        try {
            svc.getSystemService(android.app.NotificationManager.class).cancel("ghost_ask", 1);
        } catch (Throwable ignored) {
        }
    }

    /** Shows the card, or queues it while another one waits for the user. */"""),
])
s=open("app/src/main/res/values/strings.xml").read()
s=s.replace(">Linux tools<",">Power tools<").replace("Turn on Linux tools?","Turn on Power tools?").replace("Linux tools in new chats","Power tools in new chats").replace(">Sessions<",">Activity<").replace(">Approvals<",">Ask me first<")
open("app/src/main/res/values/strings.xml","w").write(s)
PY
# 15. Skills: more shown in the / list, an always-visible "Add more skills" row, clearer words
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("ChatActivity.java",[("if (!it[0].startsWith(q) || n >= 6) continue;","if (!it[0].startsWith(q) || n >= 12) continue;"),
("        slashList.setVisibility(View.VISIBLE);\n    }\n\n    private void send() {","""        if (n > 0) {
            TextView more = text(this, "+ Add more skills", 13, Ui.ACCENT_TEXT);
            more.setPaddingRelative(dp(this, 10), dp(this, 8), dp(this, 10), dp(this, 8));
            more.setOnClickListener(v -> startActivity(new android.content.Intent(this, SkillsActivity.class)));
            slashList.addView(more, full());
        }
        slashList.setVisibility(View.VISIBLE);
    }

    private void send() {""")])
s=open("app/src/main/res/values/strings.xml").read()
s=s.replace(">Import<",">Add a skill (file)<").replace(">Write one<",">Write my own<").replace("No skill by that name. Tap to add skills.","No skill by that name. Tap to add more skills.")
s=s.replace("Import takes a .zip or .skill file (as Claude exports skills) or a SKILL.md.","You can add as many skills as you like. Tap Add a skill and pick a .zip or .skill file, or a SKILL.md file.")
open("app/src/main/res/values/strings.xml","w").write(s)
PY
# 16. Skills: add a whole folder at once (every skill inside it), and pick several files at once
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
def edit(f, pairs):
    s=open(J+f).read()
    for a,b in pairs:
        if a not in s: raise SystemExit("missing in "+f+": "+a)
        s=s.replace(a,b,1)
    open(J+f,"w").write(s)
edit("Skills.java",[("    private static byte[] readAll(InputStream in) throws Exception {","""    /** Every skill inside a picked folder (any depth up to 4): a sub-folder holding SKILL.md, or a .zip/.skill file. Returns the names added. */
    static java.util.List<String> importTree(Context c, Uri tree) throws Exception {
        java.util.List<String> added = new java.util.ArrayList<>();
        String rootId = android.provider.DocumentsContract.getTreeDocumentId(tree);
        walkTree(c, tree, rootId, "", 0, added);
        return added;
    }

    private static java.util.List<String[]> kids(Context c, Uri tree, String docId) {
        java.util.List<String[]> out = new java.util.ArrayList<>();
        Uri q = android.provider.DocumentsContract.buildChildDocumentsUriUsingTree(tree, docId);
        try (android.database.Cursor cur = c.getContentResolver().query(q, new String[]{
                android.provider.DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                android.provider.DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                android.provider.DocumentsContract.Document.COLUMN_MIME_TYPE}, null, null, null)) {
            while (cur != null && cur.moveToNext()) out.add(new String[]{cur.getString(0), cur.getString(1), cur.getString(2)});
        }
        return out;
    }

    private static void walkTree(Context c, Uri tree, String docId, String name, int depth, java.util.List<String> added) throws Exception {
        java.util.List<String[]> ks = kids(c, tree, docId);
        boolean has = false;
        for (String[] k : ks) if ("SKILL.md".equals(k[1])) has = true;
        if (has) {
            String slug = slug(name.isEmpty() ? "skill" : name);
            String md = null;
            for (String[] k : ks) if ("SKILL.md".equals(k[1])) {
                try (InputStream in = c.getContentResolver().openInputStream(android.provider.DocumentsContract.buildDocumentUriUsingTree(tree, k[0]))) {
                    md = new String(readAll(in), StandardCharsets.UTF_8);
                }
            }
            String[] fm = frontMatter(md);
            if (!fm[0].isEmpty()) slug = slug(fm[0]);
            if (slug.isEmpty()) slug = "skill";
            File d = new File(dir(c), slug);
            d.mkdirs();
            copyTree(c, tree, docId, d, 0);
            added.add(slug);
            return;
        }
        for (String[] k : ks) {
            boolean folder = android.provider.DocumentsContract.Document.MIME_TYPE_DIR.equals(k[2]);
            if (folder && depth < 4) walkTree(c, tree, k[0], k[1], depth + 1, added);
            else if (!folder && (k[1].endsWith(".zip") || k[1].endsWith(".skill"))) {
                try {
                    added.add(importUri(c, android.provider.DocumentsContract.buildDocumentUriUsingTree(tree, k[0])));
                } catch (Exception ignored) {
                }
            }
        }
    }

    private static void copyTree(Context c, Uri tree, String docId, File to, int depth) throws Exception {
        if (depth > 5) return;
        for (String[] k : kids(c, tree, docId)) {
            File out = new File(to, k[1].replace("/", "_"));
            if (android.provider.DocumentsContract.Document.MIME_TYPE_DIR.equals(k[2])) {
                out.mkdirs();
                copyTree(c, tree, k[0], out, depth + 1);
            } else {
                try (InputStream in = c.getContentResolver().openInputStream(android.provider.DocumentsContract.buildDocumentUriUsingTree(tree, k[0]));
                     FileOutputStream f = new FileOutputStream(out)) {
                    if (in != null) f.write(readAll(in));
                }
            }
        }
    }

    private static byte[] readAll(InputStream in) throws Exception {""")])
edit("SkillsActivity.java",[
("""        imp.setOnClickListener(v -> startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"), PICK));""",
"""        imp.setOnClickListener(v -> startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE).putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true).setType("*/*"), PICK));
        Button folder = button(this, "Add a whole folder", false);
        folder.setOnClickListener(v -> startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), PICK_TREE));"""),
("        body.addView(btns, gap(14));\n","""        body.addView(btns, gap(14));
        body.addView(folder, new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(this, 48)));
        ((LinearLayout.LayoutParams) folder.getLayoutParams()).topMargin = dp(this, 8);
"""),
("""        if (req != PICK || res != RESULT_OK || data == null || data.getData() == null) return;
        android.net.Uri uri = data.getData();
        new Thread(() -> {
            String msg;
            try {
                msg = getString(R.string.skills_added, Skills.importUri(this, uri));
            } catch (Exception e) {
                msg = e.getMessage();
            }""","""        if ((req != PICK && req != PICK_TREE) || res != RESULT_OK || data == null) return;
        final java.util.List<android.net.Uri> uris = new java.util.ArrayList<>();
        if (data.getData() != null) uris.add(data.getData());
        if (data.getClipData() != null) for (int i = 0; i < data.getClipData().getItemCount(); i++) uris.add(data.getClipData().getItemAt(i).getUri());
        if (uris.isEmpty()) return;
        final boolean tree = req == PICK_TREE;
        new Thread(() -> {
            String msg;
            try {
                java.util.List<String> names = new java.util.ArrayList<>();
                if (tree) names.addAll(Skills.importTree(this, uris.get(0)));
                else for (android.net.Uri u : new java.util.LinkedHashSet<>(uris)) {
                    try {
                        names.add(Skills.importUri(this, u));
                    } catch (Exception one) {
                        if (uris.size() == 1) throw one;
                    }
                }
                msg = names.isEmpty() ? getString(R.string.skills_bad_file) : "Added " + names.size() + ": /" + android.text.TextUtils.join(", /", names);
            } catch (Exception e) {
                msg = e.getMessage();
            }"""),
])
PY
python3 - <<'PY'
p="app/src/main/java/app/ghost/assistant/SkillsActivity.java"
s=open(p).read()
a="    private static final int PICK = 41;"
if a not in s: raise SystemExit("missing PICK")
open(p,"w").write(s.replace(a,a+"\n    private static final int PICK_TREE = 42;",1))
PY
# 17. Service check: Google still lists retired models (404 "no longer available"); try the newest flash models first and up to 6 candidates
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
p=J+"Providers.java"
s=open(p).read()
a="""        for (int i = 0; i < Math.min(2, chat.size()); i++) {
            String m = chat.get(i);"""
b="""        if (base.contains("generativelanguage")) java.util.Collections.sort(chat, (x, y) -> {
            boolean fx = x.contains("flash") && !x.contains("lite"), fy = y.contains("flash") && !y.contains("lite");
            return fx != fy ? (fx ? -1 : 1) : y.compareTo(x); // newest-looking name first
        });
        for (int i = 0; i < Math.min(6, chat.size()); i++) {
            String m = chat.get(i);"""
if a not in s: raise SystemExit("missing ask loop")
open(p,"w").write(s.replace(a,b,1))
PY
# 18. Skill detail shows the whole SKILL.md (it only previewed the first 4,000 characters; the file was always stored and sent in full) with its size
python3 - <<'PY'
p="app/src/main/java/app/ghost/assistant/SkillsActivity.java"
s=open(p).read()
a='if (bodyText.length() > 4000) bodyText = bodyText.substring(0, 4000) + "…";'
if a not in s: raise SystemExit("missing cap")
s=s.replace(a,'int fullLen = bodyText.length();\n        if (bodyText.length() > 300000) bodyText = bodyText.substring(0, 300000) + "…";\n        c.addView(text(this, "Full skill saved: " + fullLen + " characters (" + Math.max(1, fullLen / 1024) + " KB). Everything below is the whole file.", 12, MUTED), gap(6));',1)
open(p,"w").write(s)
PY
# 19. Big skills: the message goes to the agent as one command-line argument, so a 57 KB skill pasted into it can break the run on the phone. Over 12,000 characters, point the agent at the skill file instead. New chats are titled "New chat" (no agent name).
python3 - <<'PY'
J="app/src/main/java/app/ghost/assistant/"
p=J+"Skills.java"
s=open(p).read()
a='        return "Use the skill \\"" + s.name + "\\" for this. Its instructions (from "'
if a not in s: raise SystemExit("missing prompt")
b='''        if (body.length() > 12000) return "Use the skill \\"" + s.name + "\\" for this. It is long, so first read all of its instructions "
                + "from the file /root/.agents/skills/" + s.name + "/SKILL.md (other files it mentions are next to it), then follow them "
                + "fully, step by step, without skipping sections.\\n\\n---\\n\\n" + (rest.isEmpty() ? "Go ahead." : "User message: " + rest);
'''
s=s.replace(a,b+a,1)
open(p,"w").write(s)
r="app/src/main/res/values/strings.xml"
t=open(r).read()
for x,y in [('<string name="session_new_chat">New %1$s chat</string>','<string name="session_new_chat">New chat</string>'),
 ('<string name="chat_empty_hint">New %1$s chat. Ask it','<string name="chat_empty_hint">New chat. Ask it'),
 ('<string name="chat_empty_hint_dev">New %1$s chat with','<string name="chat_empty_hint_dev">New chat with'),
 ('<string name="bubble_empty_chat">New %1$s chat.','<string name="bubble_empty_chat">New chat.')]:
    if x not in t: raise SystemExit("missing "+x)
    t=t.replace(x,y,1)
open(r,"w").write(t)
PY
