# syntax=docker/dockerfile:1
ARG BASE_IMAGE=python:3.12-alpine

# ---- Стадия 1: сборка зависимостей ----
FROM ${BASE_IMAGE} AS builder
WORKDIR /build
# Файл зависимостей копируется до исходников: слой установки берётся из кэша,
# пока requirements.txt не изменён.
COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# ---- Стадия 2: финальный образ ----
FROM ${BASE_IMAGE}
ARG APP_VERSION=dev
LABEL org.bstu.student.id="230247" \
      org.bstu.variant="40" \
      org.bstu.course="RSIOT" \
      org.bstu.slug="230247-v40" \
      org.opencontainers.image.source="https://github.com/Pppnasti/smarthome-gitops" \
      org.opencontainers.image.revision="${APP_VERSION}"
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PORT=8120 \
    APP_VERSION=${APP_VERSION}
WORKDIR /srv
# Менеджер пакетов нужен только на стадии сборки; в финальном образе он удалён.
RUN pip uninstall -y pip
COPY --from=builder /install /usr/local
COPY rules ./rules
USER 10001:10001
EXPOSE 8120
# Exec-форма: процесс становится PID 1 и получает SIGTERM напрямую.
CMD ["python", "-m", "rules"]
