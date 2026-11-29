"""Тесты правил: границы порогов."""
import pytest

from rules import engine


@pytest.mark.parametrize(
    ("temperature", "verdict"),
    [
        (-20.0, "freeze"),
        (5.0, "freeze"),
        (5.1, "ok"),
        (21.0, "ok"),
        (31.9, "ok"),
        (32.0, "warning"),
        (41.9, "warning"),
        (42.0, "critical"),
        (90.0, "critical"),
    ],
)
def test_verdict_boundaries(temperature, verdict):
    assert engine.evaluate(temperature, engine.build_rules(32.0)) == verdict


def test_critical_rule_is_checked_first():
    assert [r.verdict for r in engine.build_rules(32.0)][0] == "critical"
