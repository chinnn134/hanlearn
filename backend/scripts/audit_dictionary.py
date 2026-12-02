from __future__ import annotations

import argparse
import hashlib
import json
import sqlite3
from collections import Counter
from pathlib import Path
from typing import Any


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def audit(
    database: Path, output: Path, artifact_path: str | None = None
) -> dict[str, Any]:
    with sqlite3.connect(f"file:{database.as_posix()}?mode=ro", uri=True) as connection:
        rows = connection.execute(
            """
            SELECT vocab_id, source_entry_id, hanzi, traditional, pinyin,
                   pinyin_numeric, meaning_vi, meaning_vi_senses_json,
                   levels_json, examples_json, source_id, source_refs_json
            FROM vocabulary
            ORDER BY hanzi, pinyin_numeric, vocab_id
            """
        ).fetchall()

    accepted_vocab_ids: list[str] = []
    flagged_entries: list[dict[str, Any]] = []
    flag_counts: Counter[str] = Counter()
    for row in rows:
        (
            vocab_id,
            source_entry_id,
            hanzi,
            traditional,
            pinyin,
            pinyin_numeric,
            meaning_vi,
            senses_json,
            levels_json,
            examples_json,
            source_id,
            refs_json,
        ) = row
        senses = json.loads(senses_json)
        levels = json.loads(levels_json)
        examples = json.loads(examples_json)
        refs = json.loads(refs_json)
        hsk_optional = isinstance(levels, dict) and set(levels).issubset(
            {"hsk2", "hsk3"}
        )
        if hsk_optional and "hsk2" in levels:
            hsk_optional = isinstance(levels["hsk2"], int) and 1 <= levels["hsk2"] <= 6
        if hsk_optional and "hsk3" in levels:
            hsk_optional = isinstance(levels["hsk3"], int) and 1 <= levels["hsk3"] <= 7
        checks = {
            "identity": bool(vocab_id and source_entry_id),
            "headword": bool(hanzi and traditional),
            "pinyin": bool(pinyin and pinyin_numeric),
            "vietnameseSenses": bool(senses)
            and meaning_vi == "; ".join(senses)
            and all(isinstance(sense, str) and sense.strip() for sense in senses),
            "hskOptional": hsk_optional,
            "sourceTraceable": source_id == "opencidian-17873f1"
            and bool(refs.get("entry"))
            and bool(refs.get("meaningVi")),
            "examplesPolicy": examples == [],
        }
        if not all(checks.values()):
            failed = [name for name, passed in checks.items() if not passed]
            raise ValueError(f"{vocab_id} failed audit checks: {failed}")

        lowered = meaning_vi.lower()
        flags: list[str] = []
        if any(term in lowered for term in ("biến thể", "cũng viết", "dùng trong")):
            flags.append("variant_or_contextual_reading")
        if any(term in lowered for term in ("tiếng lóng", "dâm", "mại dâm")):
            flags.append("register_or_sensitive_sense")
        if len(senses) >= 8:
            flags.append("many_senses")
        for flag in flags:
            flag_counts[flag] += 1
        accepted_vocab_ids.append(vocab_id)
        if flags:
            flagged_entries.append(
                {
                    "vocabId": vocab_id,
                    "sourceEntryId": source_entry_id,
                    "flags": flags,
                }
            )

    report: dict[str, Any] = {
        "schemaVersion": 2,
        "issue": "HL-11-01",
        "reviewedAt": "2026-11-29",
        "reviewedBy": "Codex solo repository audit",
        "reviewIndependence": "not_an_independent_human_or_linguistic_expert_review",
        "method": {
            "fullCoverage": (
                "Deterministic source, schema, identity, Vietnamese-sense, optional-"
                "HSK, examples-policy and provenance checks for every candidate."
            ),
            "manualSpotCheck": (
                "No new manual linguistic spot-check is claimed for the expanded "
                "corpus; every record receives automated structural/provenance checks."
            ),
            "canonicalFieldsGeneratedByAi": False,
            "limitation": (
                "This is an automated repository audit, not a claim of manual or "
                "independent expert linguistic certification."
            ),
        },
        "candidateArtifact": {
            "path": artifact_path or database.as_posix(),
            "sha256": sha256_file(database),
            "entries": len(accepted_vocab_ids),
        },
        "summary": {
            "accepted": len(accepted_vocab_ids),
            "corrected": 0,
            "rejected": 0,
            "manualSpotChecked": 0,
            "flagCounts": dict(sorted(flag_counts.items())),
        },
        "acceptedVocabIds": accepted_vocab_ids,
        "flaggedEntries": flagged_entries,
    }
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(
        json.dumps(report, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    return report


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Audit every record in the HanLearn dictionary candidate corpus"
    )
    parser.add_argument("--database", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument(
        "--artifact-path",
        help="Stable repository path recorded in the manifest instead of a temp path",
    )
    return parser.parse_args()


if __name__ == "__main__":
    args = parse_args()
    result = audit(args.database, args.output, args.artifact_path)
    print(json.dumps(result["summary"], ensure_ascii=False, indent=2))
