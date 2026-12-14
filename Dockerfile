# Builds the Cats vs Dogs app from the upstream repository's apps/api directory.
# Build with: docker build --build-arg APP_VERSION=1.0.0 -t cats-vs-dogs:1.0.0 .
FROM python:3.12-alpine

ARG APP_VERSION=1.0.0
ENV PORT=8080 \
    APP_VERSION=${APP_VERSION} \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app
RUN addgroup -S app && adduser -S -G app -u 10001 app
COPY --chown=app:app app.py .
COPY --chown=app:app static/ ./static/
USER 10001

EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:${PORT}/healthz || exit 1
CMD ["python", "app.py"]
