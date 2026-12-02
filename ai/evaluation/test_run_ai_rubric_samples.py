from ai.evaluation.run_ai_rubric_samples import TARGETS
from backend.app.core.config import Settings
from backend.app.services.dictionary import DictionaryRepository


def test_rubric_targets_are_30_unique_exact_corpus_headwords() -> None:
    assert len(TARGETS) == 30
    assert len(set(TARGETS)) == 30
    corpus = DictionaryRepository(Settings(_env_file=None).dictionary_db_path)
    for target in TARGETS:
        assert any(
            item.hanzi == target for item in corpus.search(target, limit=10).items
        )
