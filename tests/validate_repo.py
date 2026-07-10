from __future__ import annotations

import re
import sys
from pathlib import Path
from urllib.parse import unquote


ROOT = Path(__file__).resolve().parents[1]
ERRORS: list[str] = []


def fail(message: str) -> None:
    ERRORS.append(message)


skill_dirs = sorted(
    path for path in ROOT.glob("kicad-*") if path.is_dir() and (path / "SKILL.md").is_file()
)
if len(skill_dirs) != 11:
    fail(f"expected 11 skill directories, found {len(skill_dirs)}")

for skill_dir in skill_dirs:
    skill_path = skill_dir / "SKILL.md"
    text = skill_path.read_text(encoding="utf-8-sig")
    parts = text.split("---", 2)
    if len(parts) != 3 or parts[0].strip():
        fail(f"{skill_path.relative_to(ROOT)}: invalid YAML frontmatter delimiters")
        continue

    frontmatter = parts[1]
    fields: dict[str, str] = {}
    for line in frontmatter.splitlines():
        match = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
        if match:
            fields[match.group(1)] = match.group(2).strip().strip('"')

    if set(fields) != {"name", "description"}:
        fail(f"{skill_path.relative_to(ROOT)}: frontmatter must contain only name and description")
    if fields.get("name") != skill_dir.name:
        fail(f"{skill_path.relative_to(ROOT)}: name does not match directory")
    if not fields.get("description"):
        fail(f"{skill_path.relative_to(ROOT)}: description is empty")

    metadata_path = skill_dir / "agents" / "openai.yaml"
    if not metadata_path.is_file():
        fail(f"{metadata_path.relative_to(ROOT)}: missing UI metadata")
        continue
    metadata = metadata_path.read_text(encoding="utf-8-sig")
    display = re.search(r'^\s*display_name:\s*"([^"]+)"\s*$', metadata, re.MULTILINE)
    short = re.search(r'^\s*short_description:\s*"([^"]+)"\s*$', metadata, re.MULTILINE)
    prompt = re.search(r'^\s*default_prompt:\s*"([^"]+)"\s*$', metadata, re.MULTILINE)
    if not display:
        fail(f"{metadata_path.relative_to(ROOT)}: missing quoted display_name")
    if not short or not 25 <= len(short.group(1)) <= 64:
        fail(f"{metadata_path.relative_to(ROOT)}: short_description must be 25-64 characters")
    if not prompt or f"${skill_dir.name}" not in prompt.group(1):
        fail(f"{metadata_path.relative_to(ROOT)}: default_prompt must mention ${skill_dir.name}")

markdown_files = sorted(ROOT.rglob("*.md"))
stale_tokens = ("`docs/", "`official-libs/", "`examples/", "`automation/")
link_pattern = re.compile(r"\[[^\]]*\]\(([^)]+)\)")

for markdown_path in markdown_files:
    text = markdown_path.read_text(encoding="utf-8-sig")
    for token in stale_tokens:
        if token in text:
            fail(f"{markdown_path.relative_to(ROOT)}: stale bundled-evidence path {token}")
    for target in link_pattern.findall(text):
        target = target.strip().strip("<>")
        if re.match(r"^(?:https?://|mailto:|#)", target, re.IGNORECASE):
            continue
        local_part = unquote(target.split("#", 1)[0])
        if not local_part:
            continue
        resolved = (markdown_path.parent / local_part).resolve()
        if not resolved.exists():
            fail(f"{markdown_path.relative_to(ROOT)}: broken local link {target}")

readme = (ROOT / "README.md").read_text(encoding="utf-8-sig")
if "## Source Index" in readme:
    fail("README.md still contains the removed bundled Source Index")

source_map = ROOT / "kicad-pcba-engineering-suite" / "references" / "source-map.md"
if not source_map.is_file():
    fail("missing versioned source map")
else:
    source_text = source_map.read_text(encoding="utf-8-sig")
    for required in ("docs.kicad.org/10.0", "dev-docs.kicad.org", "klc.kicad.org", "jlcpcb.com/help"):
        if required not in source_text:
            fail(f"source map is missing authoritative source family: {required}")

status_rules = (ROOT / "kicad-senior-review-board" / "references" / "senior-review-rules.md").read_text(
    encoding="utf-8-sig"
)
for status in ("PASS", "PASS_WITH_CONDITIONS", "FAIL", "NOT_READY_FOR_PCBA_UPLOAD"):
    if status not in status_rules:
        fail(f"senior review rules are missing status {status}")

if ERRORS:
    for error in ERRORS:
        print(f"ERROR: {error}")
    print(f"FAIL: {len(ERRORS)} repository validation error(s)")
    sys.exit(1)

print(f"PASS: validated {len(skill_dirs)} skills, {len(markdown_files)} Markdown files, and all UI metadata")
