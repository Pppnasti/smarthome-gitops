"""Конфигурация сервиса: только переменные окружения."""
import os

PORT = int(os.getenv("PORT", "8120"))
# Значение из ConfigMap: порог температуры, при достижении которого фиксируется тревога.
ALERT_THRESHOLD_C = float(os.getenv("ALERT_THRESHOLD_C", "30"))
# Значение из Secret: в журнал и в ответы сервиса не выводится, фиксируется лишь наличие.
DB_PASSWORD = os.getenv("DB_PASSWORD", "")
# Задержка перехода в состояние готовности после старта процесса, секунды.
READY_DELAY_SECONDS = float(os.getenv("READY_DELAY_SECONDS", "0"))

STU_ID = os.getenv("STU_ID", "unknown")
STU_VARIANT = os.getenv("STU_VARIANT", "unknown")
# Версия задаётся при сборке образа: в конвейере это SHA коммита.
APP_VERSION = os.getenv("APP_VERSION", "dev")
