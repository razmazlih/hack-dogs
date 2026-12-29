#!/usr/bin/env python3
"""Static checks for the Remote macOS ZIP. Run with Python 3.9 or newer.

    python3 tools/verify_macos.py build/Remote.zip

Reads the archive in place. An ad-hoc signature identifies no Apple developer.
This check cannot establish notarization, Gatekeeper acceptance or launch on macOS.
"""
import argparse
import hashlib
import plistlib
import re
import stat
import struct
import sys
import zipfile
import zlib
from pathlib import Path, PurePosixPath
from xml.parsers.expat import ExpatError

APP = "Remote"
BUNDLE_ID = "com.razmazlih.remote"
PREFIX = f"{APP}.app/Contents/"
CPU = {0x01000007: "x86_64", 0x0100000C: "arm64"}
RESOURCES = {"Resources/icon.icns", "Resources/PrivacyInfo.xcprivacy", f"Resources/{APP}.pck"}
NOTICES = {
    "licenses/Godot-license.txt", "licenses/Godot-third-party.txt", "licenses/CC0-1.0.txt",
    "art/world/market/SOURCES.md", "art/materials/README.md", "art/people/README.md",
    "art/skies/README.md", "art/vehicles/README.md", "art/interiors/README.md",
    "ui/fonts/Heebo-OFL.txt", "ui/fonts/Noto-copyright.txt",
    "ui/fonts/SpaceGrotesk-OFL.txt", "ui/fonts/Symbols-license.txt",
}
CONTENT = {
    "app/remote.tscn.remap", "app/play.gdc", "app/arrival.gdc", "app/control_room.gdc", "ui/control_room.gdc", "world/monitor.gdshader", "world/city.gdc", "ui/phone.gdc", "ui/photo.gdc",
    "controls/input_rig.gdc", "gameplay/signal_grid.gdc", "gameplay/crossings.gdc", "characters/actor.gdc",
    "world/weather.gdc", "world/avenues.gdc", "world/showcases.gdc", "world/workshops.gdc", "world/display_case.gdshader", "world/street_life.gdc", "gameplay/conversations.gdc",
    "coast/sundeck.gdc", "coast/passenger.gdc", "coast/deck_fittings.gdc", "coast/deck_trim.gdshader",
    "coast/ferry.gdc", "coast/deck_camera.gdc", "controls/camera_motion.gdc", "coast/ferry_wake.gdshader", "characters/umbrella.gdc", "characters/umbrella.gdshader",
    "vehicles/tire_wake.gdc", "vehicles/tire_spray.gdshader", "vehicles/road_lighting.gdc", "vehicles/brake_wash.gdshader", "app/render_scale.gdc",
    "world/street_wear.gdc", "world/street_wear.gdshader", "world/pavement_marks.gdshader",
    "coast/light_show.gdc", "coast/light_show.gdshader", "audio/harbour_show.ogg.import",
    "art/skies/kloofendal_48d_partly_cloudy_puresky_2k.hdr.import",
    "coast/port.gdc", "coast/yacht.gdc", "coast/gulls.gdc", "world/beach_props.gdc", "coast/dusk.gdshader", "coast/tide.gdshader", "coast/sea_mesh.gdc", "coast/headland.gdshader",
    "art/skies/evening_road_01_puresky_2k.hdr.import", "art/interiors/comfy_cafe_1k.hdr.import",
    "vehicles/traffic.gdc", "vehicles/cockpit.gdc", "art/vehicles/coupe.res", "art/vehicles/quadcopter.res",
    "art/vehicles/steering.res", "vehicles/nav_screen.gdshader", "vehicles/wipers.gdc", "vehicles/rear_view.gdc",
    "vehicles/boarding.gdc", "vehicles/boarding_pose.gdc", "controls/car_access.gdc",
    "audio/latch.ogg.import", "audio/unlatch.ogg.import",
    *(f"art/vehicles/{car}_{part}.res" for car in ("coupe","hatch","suv") for part in ("cabin","ajar","leaf")),
    "art/people/complexion.png.import", "art/people/grain.png.import",
    "art/world/signs.webp.import", "art/people/courier.glb.import", "audio/mixer.gdc",
    "world/footfalls.gdc", "world/footfalls.gdshader", "audio/gravel.ogg.import",
    "audio/splash.ogg.import", "audio/plank.ogg.import", "audio/motor.ogg.import", "audio/score.ogg.import", "ui/fonts/Heebo.ttf.import",
    *(f"art/people/market_{n:02d}.glb.import" for n in range(42)),
    "ui/chart.gdc", "characters/contact.gdc", "characters/contact.gdshader", "characters/contact.tres.remap",
    "characters/portrait.gdc", "characters/portrait.gdshaderinc", "characters/fabric.gdshader",
    "coast/headland.gdc", "coast/street_probes.gdc", "coast/colour_grade.gdc",
    "coast/sun_lens.gdc", "coast/sun_lens.gdshader",
    "coast/swell.gdc", "coast/swell.gdshaderinc", "coast/swash.gdshaderinc", "coast/moorings.gdshaderinc",
    *(f"art/vehicles/{site}{phase}.res" for site in ("quay", "avenue") for phase in ("", "_night", "_noon")),
    *(f"art/materials/{sand}_{layer}_1k.jpg.import" for sand in ("coast_sand_02", "damp_beach_sand")
      for layer in ("arm", "diff", "nor_gl")),
    "vehicles/cabin_details.gdc", "vehicles/lamps.gdc", "vehicles/suspension.gdc",
    "vehicles/afterglow.gdshader", "vehicles/fascia.gdshader", "vehicles/lamp_lens.gdshader",
    "vehicles/light_guide.gdshader", "vehicles/tire_scuff.gdshader", "vehicles/tire_smoke.gdshader",
    "vehicles/window_finish.gdshaderinc", "vehicles/windscreen.gdshader", "art/vehicles/beads.res",
    "world/bistro.gdc", "world/bougainvillea.gdc", "world/hardware.gdc", "world/light_haze.gdc",
    "world/skyline.gdc", "world/spices.gdc", "world/date_bark.gdshader", "world/keel.gdshader",
    "world/light_haze.gdshader", "world/roller_door.gdshader", "world/skyline.gdshader",
    "world/steam.gdshader", "world/strand.gdshader", "world/weather/puddles.gdshaderinc",
    "world/shop_glass.gdshader", "world/reflection.gdshaderinc",
    "world/gelato.gdc", "art/world/market/prices.webp.import",
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def section(data, start, size, name):
    require(0 <= start <= start + size <= len(data), f"{name} outside container")
    return data[start:start + size]


def signature(image, start, size, arch):
    """Inspect the LC_CODE_SIGNATURE SuperBlob and its SHA-256 CodeDirectory."""
    blob = section(image, start, size, f"{arch} signature")
    magic, length, count = struct.unpack_from(">3I", blob)
    require(magic == 0xFADE0CC0 and 12 + count * 8 <= length <= size,
            f"{arch} invalid embedded signature header")
    blob = blob[:length]
    found = False
    for index in range(count):
        slot, offset = struct.unpack_from(">2I", blob, 12 + 8 * index)
        kind, span = struct.unpack_from(">2I", blob, offset)
        require(offset >= 12 + count * 8 and span >= 8, f"{arch} invalid signature slot")
        record = section(blob, offset, span, f"{arch} slot {slot}")
        if kind != 0xFADE0C02:
            continue
        flags, hashes, label, _, pages, limit = struct.unpack_from(">6I", record, 12)
        width, algorithm, _, exponent = struct.unpack_from(">4B", record, 36)
        require(flags & 2, f"{arch} CodeDirectory is missing the ad-hoc flag")
        expected = BUNDLE_ID.encode() + b"\0"
        require(record[label:label + len(expected)] == expected, f"{arch} signing ID mismatch")
        if algorithm != 2:
            continue
        require(width == 32 and 0 < exponent <= 20 and limit == start,
                f"{arch} unexpected code coverage")
        page = 1 << exponent
        require(pages == (limit + page - 1) // page, f"{arch} wrong code page count")
        table = section(record, hashes, pages * width, "code page hashes")
        for n in range(pages):
            digest = hashlib.sha256(image[n * page:min((n + 1) * page, limit)]).digest()
            require(table[n * width:(n + 1) * width] == digest, f"{arch} damaged page {n}")
        found = True
    require(found, f"{arch} is missing the SHA-256 CodeDirectory")


def universal_macho(executable):
    data = memoryview(executable)
    magic, count = struct.unpack_from(">2I", data)
    require(magic in (0xCAFEBABE, 0xCAFEBABF) and count == 2, "Expected two Mach-O slices")
    fat = struct.Struct(">5I" if magic == 0xCAFEBABE else ">IIQQI4x")
    header_end = 8 + count * fat.size
    spans = []
    seen = set()
    for index in range(count):
        cpu, _, offset, length, align = fat.unpack_from(data, 8 + index * fat.size)
        require(cpu in CPU and cpu not in seen, "Expected arm64 and x86_64 exactly once")
        arch = CPU[cpu]
        seen.add(cpu)
        require(offset >= header_end and align <= 31 and offset % (1 << align) == 0,
                f"{arch} bad slice alignment")
        require(all(offset + length <= lo or offset >= hi for lo, hi in spans), "Overlapping slices")
        spans.append((offset, offset + length))
        image = section(data, offset, length, arch)
        fmt, actual_cpu, _, filetype, commands, total = struct.unpack_from("<6I", image)
        require((fmt, actual_cpu, filetype) == (0xFEEDFACF, cpu, 2), f"{arch} invalid MH_EXECUTE")
        table = section(image, 32, total, f"{arch} load commands")
        pos = 0
        signed = False
        for _ in range(commands):
            cmd, size = struct.unpack_from("<2I", table, pos)
            require(size >= 8 and size % 8 == 0, f"{arch} bad load command size")
            entry = section(table, pos, size, f"{arch} load command")
            if cmd == 0x1D:  # LC_CODE_SIGNATURE
                start, length = struct.unpack_from("<2I", entry, 8)
                require(not signed and start >= 32 + total, f"{arch} misplaced signature")
                signature(image, start, length, arch)
                signed = True
            pos += size
        require(signed and pos == total, f"{arch} missing signature or bad command table")
        print(f"OK  {arch} executable, embedded ad-hoc CodeDirectory and code page hashes")


def pack_index(payload):
    """Read the unencrypted, relative-offset GDPC v4 directory used by Godot 4.7."""
    raw = memoryview(payload)
    magic, version, major, minor, patch, flags, base, directory = struct.unpack_from("<4s5I2Q", raw)
    require((magic, version, major, minor, flags) == (b"GDPC", 4, 4, 7, 2),
            "Expected a Godot 4.7 release PCK with an unencrypted v4 directory")
    require(104 <= base <= directory < len(raw), "Invalid PCK data offsets")
    count, = struct.unpack_from("<I", raw, directory)
    cursor = directory + 4
    entries = {}
    for _ in range(count):
        n, = struct.unpack_from("<I", raw, cursor)
        cursor += 4
        name = bytes(section(raw, cursor, n, "PCK filename")).rstrip(b"\0").decode()
        cursor += n
        path = PurePosixPath(name)
        require(name and not path.is_absolute() and ".." not in path.parts and str(path) == name
                and "\\" not in name and "\0" not in name and name not in entries,
                f"Invalid or duplicate PCK path {name!r}")
        offset, size, checksum, entry_flags = struct.unpack_from("<QQ16sI", raw, cursor)
        cursor += 36
        require(entry_flags == 0 and size > 0, f"Unsupported or empty PCK entry {name}")
        entry = section(raw[base:directory], offset, size, name)
        # GDPC stores MD5 to detect damaged entries.
        require(hashlib.md5(entry, usedforsecurity=False).digest() == checksum,
                f"Bad PCK checksum for {name}")
        entries[name] = entry
    require(cursor == len(raw), "Unexpected trailing data in PCK directory")
    print(f"OK  Godot {major}.{minor}.{patch}, {len(entries)} PCK entries and checksums")
    return entries


def game_content(entries, version):
    project = bytes(entries.get("project.binary", b""))
    require(project.startswith(b"ECFG") and b"res://app/remote.tscn" in project,
            "Missing Remote main scene setting in project.binary")
    require(b"application/config/version" in project and version.encode() in project,
            "Game and application versions disagree")
    for name, data in entries.items():
        if name.endswith((".import", ".remap")):
            targets = re.findall(rb'^path(?:\.[^=\n]+)?="res://([^"]+)"', data, re.M)
            require(any(target.decode() in entries for target in targets),
                    f"Missing imported resource for {name}")
        if name.endswith(".gdc"):
            require(data[:4] == b"GDSC" and name[:-1] + ".remap" in entries,
                    f"Missing bytecode or script remap for {name}")
    problems = []
    for label, required in (("Missing game assets", CONTENT), ("Missing notices", NOTICES)):
        missing = required.difference(entries)
        if missing:
            problems.append(f"{label}: {', '.join(sorted(missing))}")
    dev_dirs = {"tests", "tools", "docs", ".git", "build", "dist"}
    dev = sorted(name for name in entries if dev_dirs.intersection(PurePosixPath(name).parts)
                 or name.endswith((".gd", ".py", ".sh", ".log", ".gdignore")))
    if dev:
        problems.append(f"Development files in PCK: {', '.join(dev)}")
    require(not problems, "\n".join(problems))
    print("OK  Main scene, gameplay, cast, resources, notices and development exclusions")


def check_archive(path):
    expected = RESOURCES | {"Info.plist", "PkgInfo", "_CodeSignature/CodeResources", f"MacOS/{APP}"}
    with zipfile.ZipFile(path) as archive:
        files = [f for f in archive.infolist() if not f.is_dir()]
        require(len(files) == len(expected) and {f.filename for f in files} ==
                {PREFIX + item for item in expected}, "Unexpected or incomplete Remote.app bundle")
        for member in files:
            require(stat.S_ISREG(member.external_attr >> 16), f"Bad ZIP mode for {member.filename}")
        binary = archive.getinfo(PREFIX + f"MacOS/{APP}")
        require((binary.external_attr >> 16) & stat.S_IXUSR, "Remote executable bit missing")
        # Every file below is read to EOF, triggering zipfile's CRC validation.
        def read(name):
            return archive.read(PREFIX + name)

        info = plistlib.loads(read("Info.plist"))
        for key, expected_value in {
            "CFBundleName": APP, "CFBundleExecutable": APP, "CFBundleIdentifier": BUNDLE_ID,
            "CFBundlePackageType": "APPL", "CFBundleIconFile": "icon.icns",
        }.items():
            require(info.get(key) == expected_value, f"Unexpected {key}")
        version = info.get("CFBundleShortVersionString")
        require(version and version == info.get("CFBundleVersion"), "Missing or inconsistent application version")
        source = Path(__file__).resolve().parents[1] / "project.godot"
        if source.is_file():
            require(f'config/version="{version}"' in source.read_text(encoding="utf-8").splitlines(),
                    "Application version does not match project.godot")
        require("MacOSX" in info.get("CFBundleSupportedPlatforms", []), "Missing macOS platform")
        minimum = info.get("LSMinimumSystemVersionByArchitecture", {})
        require(all(minimum.get(arch) for arch in CPU.values()), "Missing deployment targets")
        require(read("PkgInfo").startswith(b"APPL"), "Bad PkgInfo")
        print(f"OK  {APP}.app {version}, executable mode and Info.plist, minimum macOS {minimum}")
        universal_macho(archive.read(binary))
        manifest = plistlib.loads(read("_CodeSignature/CodeResources"))
        resources = {}
        for name in sorted(RESOURCES):
            data = read(name)
            digest = manifest["files2"][name]["hash2"]
            require(hashlib.sha256(data).digest() == digest, f"Resource hash mismatch for {name}")
            resources[name] = data
        icon = resources["Resources/icon.icns"]
        require(struct.unpack_from(">4sI", icon) == (b"icns", len(icon)), "Malformed app icon")
        privacy = plistlib.loads(resources["Resources/PrivacyInfo.xcprivacy"])
        require(privacy.get("NSPrivacyTracking") is False, "Unexpected privacy manifest")
        print("OK  ZIP CRCs, resource hashes, icon and privacy manifest")
        game_content(pack_index(resources[f"Resources/{APP}.pck"]), version)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, help="path to the exported Remote ZIP")
    args = parser.parse_args()
    try:
        check_archive(args.archive)
    except (OSError, ValueError, KeyError, TypeError, AttributeError, EOFError, RuntimeError,
            struct.error, zipfile.BadZipFile, plistlib.InvalidFileException, ExpatError, zlib.error) as exc:
        print(f"FAIL  {exc}", file=sys.stderr)
        return 1
    print("PASS  Static checks only. Apple trust, notarization and launch remain unverified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
