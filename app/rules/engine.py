"""Правила оценки показаний температуры.

Правила проверяются по порядку: вердикт задаёт первое сработавшее правило.
"""
from collections.abc import Callable
from dataclasses import dataclass

# Превышение порога на эту величину переводит тревогу в критическую.
CRITICAL_DELTA_C = 10.0


@dataclass(frozen=True)
class Rule:
    name: str
    verdict: str
    condition: str
    matches: Callable[[float], bool]


def build_rules(threshold_c: float) -> list[Rule]:
    critical_c = threshold_c + CRITICAL_DELTA_C
    return [
        Rule("overheat", "critical", f"temperature_c >= {critical_c:g}", lambda t: t >= critical_c),
        Rule("high-temperature", "warning", f"temperature_c >= {threshold_c:g}", lambda t: t >= threshold_c),
    ]


def evaluate(temperature_c: float, rules: list[Rule]) -> str:
    for rule in rules:
        if rule.matches(temperature_c):
            return rule.verdict
    return "ok"
