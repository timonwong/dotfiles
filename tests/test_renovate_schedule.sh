#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"

python3 - "$ROOT" <<'PY'
from pathlib import Path
import json
import sys

root = Path(sys.argv[1])
config = json.loads((root / ".github/renovate.json").read_text())

timezone = config.get("timezone")
if timezone != "Asia/Tokyo":
    raise SystemExit(f"expected timezone Asia/Tokyo, got {timezone!r}")

schedule = config.get("schedule")
if schedule != ["after 12am and before 7am"]:
    raise SystemExit(
        "expected renovate schedule after 12am and before 7am Asia/Tokyo, "
        f"got {schedule!r}"
    )

hourly = config.get("prHourlyLimit")
if hourly != 0:
    raise SystemExit(f"expected prHourlyLimit 0 to disable the hourly cap, got {hourly!r}")

concurrent = config.get("prConcurrentLimit")
if concurrent != 0:
    raise SystemExit(
        f"expected prConcurrentLimit 0 to disable the open-PR cap, got {concurrent!r}"
    )

rules = config.get("packageRules", [])
group_index = next(
    (
        index
        for index, rule in enumerate(rules)
        if rule.get("groupName") == "mise managed tools non-major"
    ),
    None,
)
if group_index is None:
    raise SystemExit("missing mise managed tools non-major group rule")

tekton_index = next(
    (
        index
        for index, rule in enumerate(rules)
        if rule.get("matchManagers") == ["mise"]
        and "aqua:tektoncd/cli" in rule.get("matchDepNames", [])
    ),
    None,
)
if tekton_index is None:
    raise SystemExit("missing tektoncd/cli renovate rule")

tekton_rule = rules[tekton_index]
if tekton_rule.get("overrideDatasource") != "github-releases":
    raise SystemExit(
        "tektoncd/cli must use GitHub Releases so tag-only versions are ignored"
    )

jiro_index = next(
    (
        index
        for index, rule in enumerate(rules)
        if rule.get("matchManagers") == ["mise"]
        and "github:timonwong/jiro" in rule.get("matchDepNames", [])
    ),
    None,
)
if jiro_index is None:
    raise SystemExit("missing jiro-specific renovate rule")
if jiro_index <= group_index:
    raise SystemExit("jiro rule must come after the mise group rule to override it")

jiro_rule = rules[jiro_index]
if jiro_rule.get("schedule") != ["at any time"]:
    raise SystemExit(
        f"expected jiro schedule at any time, got {jiro_rule.get('schedule')!r}"
    )
if jiro_rule.get("groupName") in (None, "", "mise managed tools non-major"):
    raise SystemExit(
        "expected jiro to use its own group so it can bypass the group schedule"
    )
PY

echo "test_renovate_schedule: OK"
