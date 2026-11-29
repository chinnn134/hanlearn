from __future__ import annotations

import argparse
import asyncio
import json
import time
from dataclasses import asdict
from pathlib import Path

from backend.app.core.config import Settings
from backend.app.services.ai import AiExplainInput
from backend.app.services.dictionary import DictionaryRepository
from backend.app.services.gemini import GeminiAiProvider

TARGETS = (
    "一",
    "上课",
    "不对",
    "书店",
    "休息",
    "再",
    "前天",
    "南",
    "后天",
    "哪儿",
    "国",
    "块",
    "女生",
    "子",
    "小姐",
    "常常",
    "忘记",
    "打球",
    "早",
    "最",
    "来",
    "没关系",
    "球",
    "看",
    "累",
    "要",
    "课",
    "还是",
    "间",
    "鸡蛋",
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Run the fixed HL-10-05 AI sample set")
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("ai/evaluation/runs/gemini-3.5-flash-lite-v1"),
    )
    return parser.parse_args()


async def run(output_dir: Path) -> None:
    settings = Settings()
    provider = GeminiAiProvider(settings)
    corpus = DictionaryRepository(settings.dictionary_db_path)
    output_dir.mkdir(parents=True, exist_ok=True)
    output_path = output_dir / "raw_outputs.jsonl"
    existing: dict[str, dict[str, object]] = {}
    if output_path.exists():
        for line in output_path.read_text(encoding="utf-8").splitlines():
            row = json.loads(line)
            if row.get("status") == "ok":
                existing[str(row["hanzi"])] = row

    rows: list[dict[str, object]] = []

    def save_rows() -> None:
        output_path.write_text(
            "".join(json.dumps(row, ensure_ascii=False) + "\n" for row in rows),
            encoding="utf-8",
        )

    for index, target in enumerate(TARGETS, start=1):
        if target in existing:
            rows.append(existing[target])
            print(f"{index:02d}/{len(TARGETS)} cached", flush=True)
            save_rows()
            continue
        matches = corpus.search(target, limit=10).items
        match = next((item for item in matches if item.hanzi == target), None)
        if match is None:
            rows.append({"index": index, "hanzi": target, "status": "missing"})
            print(f"{index:02d}/{len(TARGETS)} missing", flush=True)
            save_rows()
            continue
        started = time.perf_counter()
        try:
            result = await provider.explain(
                AiExplainInput(
                    uid="evaluation-not-sent",
                    vocab_id=match.vocab_id,
                    hanzi=match.hanzi,
                    pinyin=match.pinyin,
                    meaning_vi=match.meaning_vi,
                    context_zh=None,
                )
            )
            rows.append(
                {
                    "index": index,
                    "status": "ok",
                    "vocab_id": match.vocab_id,
                    "hanzi": match.hanzi,
                    "canonical_pinyin": match.pinyin,
                    "canonical_meaning_vi": match.meaning_vi,
                    "explanation_vi": result.explanation_vi,
                    "examples": [asdict(example) for example in result.examples],
                    "radical_note_vi": result.radical_note_vi,
                    "provider_version": result.provider_version,
                    "latency_ms": round((time.perf_counter() - started) * 1000),
                }
            )
            print(f"{index:02d}/{len(TARGETS)} ok", flush=True)
        except Exception as error:  # noqa: BLE001 - evaluation must preserve failures
            rows.append(
                {
                    "index": index,
                    "hanzi": target,
                    "status": "error",
                    "error_type": type(error).__name__,
                }
            )
            print(
                f"{index:02d}/{len(TARGETS)} error={type(error).__name__}",
                flush=True,
            )
        save_rows()
        await asyncio.sleep(2.0)

    metadata = {
        "run_id": "gemini-3.5-flash-lite-v1",
        "date": "2026-11-28",
        "timezone": "Asia/Saigon",
        "selection": "30 deterministic headwords distributed across 426 unique corpus Hanzi; exact match",
        "sample_count": len(TARGETS),
        "success_count": sum(row.get("status") == "ok" for row in rows),
        "failure_count": sum(row.get("status") != "ok" for row in rows),
        "model": settings.ai_model,
        "contains_secret_or_uid": False,
    }
    (output_dir / "run_metadata.json").write_text(
        json.dumps(metadata, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    asyncio.run(run(parse_args().output_dir))
