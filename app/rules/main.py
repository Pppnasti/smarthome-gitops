"""Stateless-сервис правил платформы «СмартДом» (вариант 40)."""
import asyncio
import logging
import socket
import time
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, generate_latest
from pydantic import BaseModel, Field

from . import config, engine
from .logging_setup import log, setup

logger = setup()

POD = socket.gethostname()
EVALUATIONS = Counter("smarthome_evaluations_total", "Оценённые показания", ["verdict"])
HTTP_REQUESTS = Counter("smarthome_http_requests_total", "HTTP-запросы", ["method", "route", "status"])

# Единственное изменяемое состояние процесса: признак готовности принимать трафик.
# Данные между запросами не сохраняются, поэтому реплики взаимозаменяемы.
state = {"ready": False}


class Reading(BaseModel):
    device_id: str = Field(min_length=1, max_length=64)
    temperature_c: float = Field(ge=-100, le=200)


@asynccontextmanager
async def lifespan(app: FastAPI):
    log(logger, logging.INFO, "start",
        STU_ID=config.STU_ID, STU_VARIANT=config.STU_VARIANT, version=config.APP_VERSION,
        port=config.PORT, pod=POD,
        ALERT_THRESHOLD_C=config.ALERT_THRESHOLD_C,
        db_password_present=bool(config.DB_PASSWORD))
    if config.READY_DELAY_SECONDS > 0:
        await asyncio.sleep(config.READY_DELAY_SECONDS)
    state["ready"] = True
    log(logger, logging.INFO, "ready", pod=POD)
    yield
    state["ready"] = False
    log(logger, logging.INFO, "shutdown started", STU_ID=config.STU_ID, STU_VARIANT=config.STU_VARIANT, pod=POD)
    log(logger, logging.INFO, "graceful shutdown complete", STU_ID=config.STU_ID, STU_VARIANT=config.STU_VARIANT)


app = FastAPI(title="СмартДом: сервис правил", version=config.APP_VERSION, lifespan=lifespan)


@app.middleware("http")
async def access_log(request: Request, call_next):
    started = time.perf_counter()
    status = 500
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        route = request.scope.get("route")
        template = getattr(route, "path", "unmatched")
        HTTP_REQUESTS.labels(request.method, template, str(status)).inc()
        if not template.startswith("/health") and template != "/metrics":
            log(logger, logging.INFO, "request", method=request.method, path=request.url.path,
                status=status, duration_ms=round((time.perf_counter() - started) * 1000, 2), pod=POD)


@app.get("/")
async def index():
    return {"service": "smarthome-rules", "version": config.APP_VERSION, "pod": POD,
            "STU_ID": config.STU_ID, "STU_VARIANT": config.STU_VARIANT}


@app.get("/health/live")
async def live():
    # Проверяется только сам процесс: внешние зависимости в liveness не входят.
    return {"status": "alive"}


@app.get("/health/ready")
async def ready(response: Response):
    if not state["ready"]:
        response.status_code = 503
        return {"status": "not ready"}
    return {"status": "ready"}


@app.get("/config")
async def show_config():
    return {"alert_threshold_c": config.ALERT_THRESHOLD_C,
            "db_password_present": bool(config.DB_PASSWORD),
            "version": config.APP_VERSION, "pod": POD,
            "STU_ID": config.STU_ID, "STU_VARIANT": config.STU_VARIANT}


@app.get("/rules", summary="Действующие правила оценки в порядке проверки")
async def list_rules():
    rules = engine.build_rules(config.ALERT_THRESHOLD_C)
    return {"count": len(rules),
            "rules": [{"name": r.name, "verdict": r.verdict, "condition": r.condition} for r in rules],
            "version": config.APP_VERSION, "pod": POD}


@app.post("/evaluate", summary="Оценить показание температуры по действующим правилам")
async def evaluate(reading: Reading):
    threshold = config.ALERT_THRESHOLD_C
    verdict = engine.evaluate(reading.temperature_c, engine.build_rules(threshold))
    EVALUATIONS.labels(verdict).inc()
    return {"device_id": reading.device_id, "temperature_c": reading.temperature_c,
            "threshold_c": threshold, "alert": verdict != "ok", "verdict": verdict,
            "version": config.APP_VERSION, "pod": POD}


@app.get("/metrics")
async def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)
