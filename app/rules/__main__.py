"""Точка входа: uvicorn с собственной обработкой SIGTERM/SIGINT (код выхода 0)."""
import asyncio
import logging
import signal
import sys
from contextlib import contextmanager

import uvicorn

from . import config
from .logging_setup import log
from .main import app, logger, state


@contextmanager
def _no_signal_capture():
    # uvicorn повторно поднимает полученный сигнал после остановки (код 143);
    # сигналы обрабатываются ниже, поэтому штатный перехват отключён.
    yield


async def serve() -> None:
    server = uvicorn.Server(uvicorn.Config(app, host="0.0.0.0", port=config.PORT, log_config=None, access_log=False))
    server.capture_signals = _no_signal_capture
    loop = asyncio.get_running_loop()

    def request_stop(sig: signal.Signals) -> None:
        log(logger, logging.INFO, "signal received, shutting down", signal=sig.name)
        state["ready"] = False
        server.should_exit = True

    for sig in (signal.SIGTERM, signal.SIGINT):
        loop.add_signal_handler(sig, request_stop, sig)
    await server.serve()
    sys.stdout.flush()


if __name__ == "__main__":
    asyncio.run(serve())
