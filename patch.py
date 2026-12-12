#!/usr/bin/env python3
"""Alt+Tab App Icons patcher.

Caelestia's window switcher (Alt+Tab) shows each window's title but not the
app's icon. The icon is already there (the shell loads it for the preview
fallback), it just isn't drawn next to the name. The plugin API has no hook
for the switcher, so this puts the icon in front of the title in both
layouts, Grid and Carousel.

Every change is wrapped in marker comments that keep the original text
(base64), so `revert` restores the files byte for byte. The plugin runs
`apply` on every shell start, so a Caelestia update gets patched again; if a
snippet no longer matches, every file goes back to stock instead of being
half patched.

Usage:
    patch.py apply    <shell dir>  -> OK | PATCHED | FAILED[+RELOAD]: <reason>
    patch.py revert   <shell dir>  -> REVERTED | NOTHING
    patch.py status   <shell dir>  -> APPLIED | PARTIAL | MISSING
    patch.py watchdog <shell dir>  -> OK | REVERTED | NOTHING  (run by systemd after a patch)
"""

import base64
import os
import re
import sys
import tempfile

TAG = "switcher-app-icons"
VERSION = "2"

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import heal  # noqa: E402  (self-repair when Caelestia changes a little)

try:
    import json as _json

    NAME = _json.load(open(os.path.join(HERE, "metadata.json"))).get("name") or TAG
except (OSError, ValueError):
    NAME = TAG

BLOCK_RE = re.compile(
    r"^// " + TAG + r":begin[^\n]*\n.*?^// " + TAG + r":orig ([A-Za-z0-9+/=]*)\n// " + TAG + r":end\n",
    re.S | re.M,
)

TILE = "modules/launcher/items/WindowSwitcherTile.qml"
ITEM = "modules/launcher/items/WindowSwitcherItem.qml"

CLOSE_FN = (
    "    function closeWindow(): void {\n"
    "        Windows.closeWindow(root.modelData.address);\n"
    "    }\n"
)

# The icon the taskbar shows for this window: the app's desktop entry through
# the user's icon theme, and the window's own icon only when there is no entry.
THEMED_FN = CLOSE_FN + (
    "\n"
    "    function themedIcon(client: var): string {\n"
    "        const cls = client.class || client.initialClass || \"\";\n"
    # Caelestia 2.8.0 renamed resolveEntry to _resolveEntry (same result).
    "        const resolved = typeof DockManager.resolveEntry === \"function\" ? DockManager.resolveEntry(cls) : DockManager._resolveEntry(cls);\n"
    "        return WinIcons.sourceFor(resolved.entry, cls, resolved.iconName, client.pid ?? 0);\n"
    "    }\n"
)

# (file, exact original snippet, replacement). Snippets are whole lines.
OPS = [
    (TILE, CLOSE_FN, THEMED_FN),
    (ITEM, CLOSE_FN, THEMED_FN),
    # Grid: the caption bar on the selected/hovered preview.
    (
        TILE,
        "        height: label.implicitHeight + Tokens.padding.small * 2\n",
        "        height: Math.max(label.implicitHeight, captionIcon.implicitSize) + Tokens.padding.small * 2\n",
    ),
    (
        TILE,
        "        StyledText {\n"
        "            id: label\n"
        "\n"
        "            anchors.fill: parent\n"
        "            anchors.leftMargin: Tokens.padding.medium\n",
        "        CachingIconImage {\n"
        "            id: captionIcon\n"
        "\n"
        "            anchors.left: parent.left\n"
        "            anchors.leftMargin: Tokens.padding.medium\n"
        "            anchors.verticalCenter: parent.verticalCenter\n"
        "            implicitSize: Math.round(label.implicitHeight * 1.3)\n"
        "            source: root.modelData ? root.themedIcon(root.modelData) : \"\"\n"
        "        }\n"
        "\n"
        "        StyledText {\n"
        "            id: label\n"
        "\n"
        "            anchors.fill: parent\n"
        "            anchors.leftMargin: Tokens.padding.medium + captionIcon.implicitSize + Tokens.spacing.small\n",
    ),
    # Carousel: the title under each preview. Icon and title stay centred as a pair.
    (
        ITEM,
        "    StyledText {\n"
        "        id: label\n"
        "\n"
        "        anchors.top: previewBox.bottom\n"
        "        anchors.topMargin: Tokens.spacing.small / 2\n"
        "        anchors.horizontalCenter: parent.horizontalCenter\n"
        "        width: previewBox.maxW - Tokens.padding.medium * 2\n",
        "    CachingIconImage {\n"
        "        id: labelIcon\n"
        "\n"
        "        anchors.right: label.left\n"
        "        anchors.rightMargin: Tokens.spacing.small\n"
        "        anchors.verticalCenter: label.verticalCenter\n"
        "        implicitSize: Math.round(label.implicitHeight * 1.2)\n"
        "        source: root.modelData ? root.themedIcon(root.modelData) : \"\"\n"
        "    }\n"
        "\n"
        "    StyledText {\n"
        "        id: label\n"
        "\n"
        "        anchors.top: previewBox.bottom\n"
        "        anchors.topMargin: Tokens.spacing.small / 2\n"
        "        anchors.horizontalCenter: parent.horizontalCenter\n"
        "        anchors.horizontalCenterOffset: (labelIcon.implicitSize + Tokens.spacing.small) / 2\n"
        "        width: Math.min(implicitWidth, previewBox.maxW - Tokens.padding.medium * 2 - labelIcon.implicitSize - Tokens.spacing.small)\n",
    ),
]


def block(original: str, replacement: str) -> str:
    b64 = base64.b64encode(original.encode()).decode()
    return f"// {TAG}:begin v{VERSION}\n{replacement}// {TAG}:orig {b64}\n// {TAG}:end\n"


def strip(text: str) -> str:
    return BLOCK_RE.sub(lambda m: base64.b64decode(m.group(1)).decode(), text)


def read(path: str):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except FileNotFoundError:
        return None


def write_atomic(path: str, text: str) -> None:
    mode = os.stat(path).st_mode & 0o7777 if os.path.exists(path) else 0o644
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix="." + os.path.basename(path) + ".")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
        os.chmod(tmp, mode)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def plan(shell: str):
    """Current and stock text of every touched file."""
    current = {}
    for rel in sorted({op[0] for op in OPS}):
        text = read(os.path.join(shell, rel))
        if text is None:
            raise FileNotFoundError(rel)
        current[rel] = text
    stock = {rel: strip(text) for rel, text in current.items()}
    return current, stock


def main() -> int:
    if len(sys.argv) != 3 or sys.argv[1] not in ("apply", "revert", "status", "watchdog"):
        print(__doc__.strip())
        return 2
    action, shell = sys.argv[1], sys.argv[2]
    heal.hold_shell_lock()  # other plugins patch at the same moment
    try:
        current, stock = plan(shell)
    except FileNotFoundError as e:
        print(f"FAILED: shell file missing: {e}")
        return 1

    def write_stock():
        cur, stk = plan(shell)
        for rel, text in stk.items():
            if text != cur[rel]:
                write_atomic(os.path.join(shell, rel), text)

    guard = heal.Guard(TAG, os.path.abspath(__file__), shell, NAME)
    if action == "watchdog":
        print(guard.watchdog(write_stock))
        return 0

    if action == "status":
        n = sum(len(BLOCK_RE.findall(t)) for t in current.values())
        print("APPLIED" if n == len(OPS) else ("MISSING" if n == 0 else "PARTIAL"))
        return 0

    if action == "revert":
        changed = False
        for rel, text in stock.items():
            if text != current[rel]:
                write_atomic(os.path.join(shell, rel), text)
                changed = True
        print("REVERTED" if changed else "NOTHING")
        return 0

    # apply
    try:
        want, healed = heal.patch_ops(OPS, stock, block, TAG)
        if guard.refused(stock, healed):
            raise ValueError("adapting to this Caelestia failed before, so it stays off until a plugin update")
    except ValueError as e:
        # All or nothing: put everything back to stock so the shell stays sane.
        changed = False
        for rel, text in stock.items():
            if text != current[rel]:
                write_atomic(os.path.join(shell, rel), text)
                changed = True
        print(f"FAILED{'+RELOAD' if changed else ''}: {e}")
        return 1
    touched = [rel for rel, text in want.items() if text != current[rel]]
    for rel in touched:
        write_atomic(os.path.join(shell, rel), want[rel])
    if touched:
        # Watch every file just patched: if Caelestia doesn't come back right, undo.
        guard.record(stock, touched or healed)
        print("PATCHED")
        return 0
    failed = guard.check(write_stock)
    if failed:
        print(failed)
        return 1
    print("OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
