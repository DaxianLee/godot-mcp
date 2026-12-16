"""Offline checks for the add-on's public links, translations and documentation examples."""
import csv
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ADDON = ROOT / "addons/godot_mcp"
REPOSITORY = "https://github.com/DaxianLee/godot-mcp"
STUDIO = "https://www.vberai.com/zh-CN/studio"
WEBSITE = "https://vberai.com/"
UPDATE_API = "https://api.vberai.com/api/v1/products/godot-mcp/"
DOWNLOAD_SITE = "https://www.vberai.com/"
LOBBIES = ("lobby-original.webp", "lobby-tropical.webp")
EMAIL = "Aaron@vberai.com"
ENDPOINT = "http://127.0.0.1:2000/mcp"


def read(path):
    return path.read_text(encoding="utf-8")


def check_readmes():
    names = {"README.md"} | {f"README.{locale}.md" for locale in "EN zh-TW ja ko es pt fr de ru vi".split()}
    assert {p.name for p in ROOT.glob("README*.md")} == names
    for name in sorted(names):
        doc = read(ROOT / name)
        links = re.findall(r'\]\(([^)]+)\)|(?:src|href)="([^"]+)"', doc)
        targets = {a or b for a, b in links}
        assert names - {name} <= targets, name
        assert {STUDIO, f"mailto:{EMAIL}", REPOSITORY + "/issues", "docs/TOOLS.md",
                "tests/ACTION_REPORT.md", "addons/godot_mcp/ui/wechat.jpg"} <= targets, name
        for target in targets:
            if target.startswith(("https://", "mailto:")):
                continue
            if target.startswith("#"):
                headings = {h.lower().replace(" ", "-") for h in re.findall(r"^## (.+)$", doc, re.M)}
                assert target[1:] in headings or f'id="{target[1:]}"' in doc, (name, target)
            else:
                assert (ROOT / target).exists(), (name, target)
        blocks = [json.loads(block) for block in re.findall(r"```json\n(.*?)\n```", doc, re.S)]
        assert blocks[0]["mcpServers"]["godot-mcp"]["url"] == ENDPOINT, name
        assert f'[mcp_servers.godot-mcp]\nurl = "{ENDPOINT}"' in doc, name
        urls = set(re.findall(r'https?://(?:[\w.-]+\.)?vberai\.com[^\s")]*', doc))
        assert urls == {STUDIO, WEBSITE}, (name, urls)
        assert doc.count("## vberAI Studio") == 1, name
        example = doc.split("## vberAI Studio", 1)[1].split("\n## ", 1)[0]
        assert "Godot MCP" in example and "pressed" in example, name
        assert f"]({WEBSITE})" in example, name
        assert re.search(r'^\*\*\[.+?\]\(' + re.escape(STUDIO) + r'\)\*\*$', example, re.M), name
        for image in LOBBIES:
            assert example.count(f"](addons/godot_mcp/ui/{image})]({STUDIO})") == 1, (name, image)
    print(f"PASS  {len(names)} README languages, Studio examples, links, assets, JSON and TOML examples")


def check_overview():
    assert "](PRODUCT_PAGE.md)" in read(ROOT / "README.md")
    doc = read(ROOT / "PRODUCT_PAGE.md")
    with (ROOT / "tests/action_results.csv").open(encoding="utf-8", newline="") as results:
        actions = {(row["工具"], row["动作"]) for row in csv.DictReader(results)}
    mentioned = set(re.findall(r"`(\w+_\w+)\.(\w+)`", doc))
    assert mentioned and mentioned <= actions, mentioned - actions
    example = json.loads(re.search(r"```json\n(.*?)\n```", doc, re.S)[1])
    assert (example["name"], example["arguments"]["action"]) in actions
    print(f"PASS  Product overview, {len(mentioned)} action references and texture example")


def check_panel():
    plugin = read(ADDON / "plugin.gd")
    assert f'const STUDIO_URL := "{STUDIO}"' in plugin
    assert f'const EMAIL := "{EMAIL}"' in plugin
    assert f'const REPOSITORY := "{REPOSITORY}"' in plugin
    urls = {url for file in ADDON.rglob("*.gd") for url in re.findall(r'https://[^"\s]+', read(file))}
    assert urls == {REPOSITORY, STUDIO, UPDATE_API, DOWNLOAD_SITE}, urls
    dock = read(ADDON / "ui/dock.gd")
    for image in LOBBIES:
        assert f'v.asset("{image}")' in dock, image
        assert (ADDON / "ui" / image).read_bytes()[8:12] == b"WEBP", image
    locales = json.loads(re.search(r"const LOCALES := (\[.*?\])", plugin, re.S)[1].replace(",\n]", "]"))
    assert {p.stem for p in (ADDON / "i18n").glob("*.po")} == set(locales)
    required = {"open_studio", "contact_title", "contact_note", "contact_qr", "debug_help", "startup_help"}
    required |= {"studio_title", "studio_summary", "studio_action"}
    required |= {"update_auto", "update_installed", "update_retry", "check_for_updates", "update_checking", "update_available_title",
                 "update_changelog", "update_changelog_empty", "update_skip_version",
                 "update_download", "update_close", "update_no_update", "update_failed"}
    required |= {prefix + name for prefix in ("tab_", "short_") for name in ("server", "tools", "config", "contact")}
    for locale in locales:
        entries = re.findall(r'^msgid "([^"]+)"\nmsgstr "(.*)"$', read(ADDON / "i18n" / (locale + ".po")), re.M)
        values = dict(entries)
        assert len(values) == len(entries), locale
        assert all(values.get(k) for k in required), locale
        assert values["update_skip_version"].count("{0}") == 1, locale
        assert "Godot" in values["contact_note"], locale
        assert "vberAI" in values["open_studio"], locale
        assert "Studio" in values["studio_action"] and "Godot" in values["studio_summary"], locale
    print(f"PASS  {len(locales)} panel languages and public destinations")


if __name__ == "__main__":
    check_readmes()
    check_overview()
    check_panel()
