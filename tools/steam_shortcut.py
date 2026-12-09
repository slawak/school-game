"""Install or remove the shortcut for the local After Class desktop export."""

import argparse
from io import BytesIO
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile
from zipfile import BadZipFile, ZipFile
from zlib import crc32


NAME = b"After Class"
LAUNCH_OPTIONS = b"-- --fullscreen --sound"
OBJECT, STRING, INT32, END = 0, 1, 2, 8
EMPTY = b"\x00shortcuts\x00\x08\x08"


def read_exact(stream, size):
    value = stream.read(size)
    if len(value) != size:
        raise ValueError("Truncated Steam shortcuts.vdf")
    return value


def read_cstring(stream):
    data = stream.getvalue()
    start = stream.tell()
    end = data.find(b"\0", start)
    if end == -1:
        raise ValueError("Unterminated string in Steam shortcuts.vdf")
    stream.seek(end + 1)
    return data[start:end]


def read_fields(stream):
    # Keep the original order, casing and bytes of fields we don't manage.
    fields = []
    while (kind := read_exact(stream, 1)[0]) != END:
        name = read_cstring(stream)
        if kind == OBJECT:
            value = read_fields(stream)
        elif kind == STRING:
            value = read_cstring(stream)
        elif kind in (INT32, 3, 4, 6, 7, 10):  # Fixed-width KeyValues types.
            value = read_exact(stream, 8 if kind in (7, 10) else 4)
        else:
            raise ValueError(f"Unsupported field type {kind} in Steam shortcuts.vdf")
        fields.append((kind, name, value))
    return fields


def write_fields(fields):
    out = bytearray()
    for kind, name, value in fields:
        out.extend(bytes((kind,)) + name + b"\0")
        out.extend(write_fields(value) if kind == OBJECT else value)
        if kind == STRING:
            out.append(0)
    out.append(END)
    return bytes(out)


def field(fields, kind, name, default=None):
    return next(
        (v for k, n, v in fields if k == kind and n.lower() == name.lower()),
        default,
    )


def set_string(fields, name, value):
    for index, (_, key, _) in enumerate(fields):
        if key.lower() == name.lower():
            fields[index] = (STRING, key, value)
            return
    fields.append((STRING, name, value))


def edit_shortcuts(original, exe, add, *, name=NAME, launch_options=LAUNCH_OPTIONS):
    stream = BytesIO(original)
    root = read_fields(stream)
    shortcuts = field(root, OBJECT, b"shortcuts")
    if shortcuts is None or stream.read(1):
        raise ValueError("Unexpected Steam shortcuts.vdf structure")

    def normalized(path):
        return os.path.normcase(os.path.normpath(path.strip(b'"')))

    exe_bytes = str(exe).encode("utf-8")
    matches = [
        i for i, (kind, _, values) in enumerate(shortcuts)
        if kind == OBJECT and normalized(field(values, STRING, b"Exe", b"")) == normalized(exe_bytes)
    ]
    if not add:
        for i in reversed(matches):
            del shortcuts[i]
        # Steam numbers shortcuts consecutively. Keep the remaining entries' data intact.
        if matches:
            for i, (kind, _, values) in enumerate(shortcuts):
                shortcuts[i] = (kind, str(i).encode("ascii"), values)
        return write_fields(root)

    quoted_exe = b'"' + exe_bytes + b'"'
    if matches:
        entry = shortcuts[matches[0]][2]
    else:
        appid = crc32(quoted_exe + name) | 0x80000000
        entry = [(INT32, b"appid", struct.pack("<I", appid))]
        for key, value in (
            (b"IsHidden", 0), (b"AllowDesktopConfig", 1), (b"AllowOverlay", 1),
            (b"OpenVR", 0), (b"LastPlayTime", 0),
        ):
            entry.append((INT32, key, struct.pack("<I", value)))
        entry.extend(((STRING, b"ShortcutPath", b""), (OBJECT, b"tags", [])))
        used = {key for _, key, _ in shortcuts}
        keys = (str(i).encode("ascii") for i in range(len(used) + 1))
        index = next(key for key in keys if key not in used)
        shortcuts.append((OBJECT, index, entry))

    workdir = str(exe.parent).encode("utf-8")
    if os.name == "nt":
        workdir = b'"' + workdir + b'"'
    icon = exe if os.name == "nt" else exe.with_name("after-class.png")
    for key, value in (
        (b"AppName", name), (b"Exe", quoted_exe), (b"StartDir", workdir),
        (b"icon", str(icon).encode("utf-8") if icon.is_file() else b""),
        (b"LaunchOptions", launch_options),
    ):
        set_string(entry, key, value)
    return write_fields(root)


def install_package(archive, exe):
    exe.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=exe.parent) as tmp, ZipFile(archive) as package:
        # Stage the whole package before replacing any installed files. Both OSes
        # need the .pck by the executable, and zipfile doesn't preserve Unix modes.
        names = package.namelist()
        if exe.name not in names or exe.with_suffix(".pck").name not in names:
            raise ValueError(f"{archive} does not contain the expected executable and .pck")
        if len(set(names)) != len(names):
            raise ValueError(f"{archive} contains duplicate members")
        for name in names:
            if "/" in name or "\\" in name or ":" in name or name in (".", ".."):
                raise ValueError(f"Unexpected path in desktop ZIP: {name!r}")
            with package.open(name) as src, (Path(tmp) / name).open("wb") as dst:
                shutil.copyfileobj(src, dst)
        if os.name != "nt":
            (Path(tmp) / exe.name).chmod(0o755)
        for name in sorted(names, key=lambda n: n == exe.name):
            (Path(tmp) / name).replace(exe.parent / name)


def steam_roots():
    if os.name == "nt":
        import winreg

        for hive, key, value in (
            (winreg.HKEY_CURRENT_USER, r"Software\Valve\Steam", "SteamPath"),
            (winreg.HKEY_LOCAL_MACHINE, r"Software\WOW6432Node\Valve\Steam", "InstallPath"),
            (winreg.HKEY_LOCAL_MACHINE, r"Software\Valve\Steam", "InstallPath"),
        ):
            try:
                with winreg.OpenKey(hive, key) as handle:
                    yield Path(winreg.QueryValueEx(handle, value)[0])
            except FileNotFoundError:
                pass
        for var in ("ProgramFiles(x86)", "ProgramFiles"):
            if os.environ.get(var):
                yield Path(os.environ[var]) / "Steam"
    else:
        for path in (".steam/steam", ".steam/root", ".local/share/Steam",
                     ".var/app/com.valvesoftware.Steam/.local/share/Steam"):
            yield Path.home() / path


def steam_profiles(root):
    userdata = next(
        (p / "userdata" for p in ([Path(root)] if root else steam_roots())
         if (p / "userdata").is_dir()), None,
    )
    if userdata is None:
        raise ValueError("Steam userdata not found. Set STEAM_ROOT to your Steam installation.")
    profiles = {
        p.name: p / "config" / "shortcuts.vdf" for p in sorted(userdata.iterdir())
        if p.name.isascii() and p.name.isdecimal() and p.name != "0" and (p / "config").is_dir()
    }
    if not profiles:
        raise ValueError("No Steam profile found. Sign in to Steam once and exit it.")
    return profiles


def shortcuts_path(root, account):
    profiles = steam_profiles(root)
    if not account and len(profiles) == 1:
        account = next(iter(profiles))
    if account not in profiles:
        raise ValueError(f"Select a Steam profile with STEAM_USER_ID. Available: {', '.join(profiles)}")
    return profiles[account]


class SteamRunning(ValueError):
    """Steam is using its library. Wait before editing shortcuts.vdf."""


def check_steam_closed():
    if os.name == "nt":
        result = subprocess.check_output(["tasklist.exe", "/FI", "IMAGENAME eq steam.exe", "/FO", "CSV", "/NH"])
        running = b'"steam.exe",' in result.lower()
    elif sys.platform == "linux":
        running = False
        for comm in Path("/proc").glob("[0-9]*/comm"):
            try:
                if comm.read_bytes().strip() in (b"steam", b"steam.exe"):
                    running = True
                    break
            except (FileNotFoundError, ProcessLookupError, PermissionError):
                pass
    else:
        raise ValueError("Use Linux or native Windows Python to manage Steam shortcuts.")
    if running:
        raise SteamRunning("Exit Steam completely (Steam > Exit), then rerun the command.")


def replace_file(path, data):
    with tempfile.TemporaryDirectory(dir=path.parent) as tmp:
        staged = Path(tmp) / path.name
        staged.write_bytes(data)
        staged.replace(path)


def write_shortcut(path, exe, add, *, name=NAME, launch_options=LAUNCH_OPTIONS):
    check_steam_closed()
    original = path.read_bytes() if path.exists() else None
    before = EMPTY if original is None else original
    updated = edit_shortcuts(before, exe, add, name=name, launch_options=launch_options)
    if updated != before:
        check_steam_closed()
        if (path.read_bytes() if path.exists() else None) != original:
            raise ValueError("Steam shortcuts.vdf changed during the update. Rerun the command.")
        if original is not None:
            replace_file(path.with_name("shortcuts.vdf.after-class.bak"), original)
        replace_file(path, updated)
    return updated != before


def update_shortcut(path, exe, archive=None):
    if archive is not None:
        check_steam_closed()
        install_package(archive, exe)
    return write_shortcut(path, exe, archive is not None)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("add", "remove"))
    parser.add_argument("--exe", required=True, type=Path)
    parser.add_argument("--archive", type=Path)
    parser.add_argument("--steam-root")
    parser.add_argument("--steam-user-id")
    args = parser.parse_args()
    if (args.action == "add") != (args.archive is not None):
        parser.error("--archive is required for add and not used for remove")
    try:
        path = shortcuts_path(args.steam_root, args.steam_user_id)
        changed = update_shortcut(path, args.exe.resolve(), args.archive)
    except (OSError, ValueError, BadZipFile, RecursionError, subprocess.SubprocessError) as error:
        parser.exit(1, f"Steam shortcut: {error}\n")
    if args.action == "add":
        print("After Class is ready in Steam. Start Steam to play in fullscreen with sound.")
    elif changed:
        print("Removed the After Class shortcut. The desktop build and saves are unchanged.")
    else:
        print("No After Class shortcut for this build.")


if __name__ == "__main__":
    main()
