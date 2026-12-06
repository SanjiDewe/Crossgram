FROM python:3.14-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PROJECT_ENVIRONMENT=/opt/venv

WORKDIR /app

ARG UV_VERSION=0.13.5
RUN pip install --no-cache-dir "uv==${UV_VERSION}" \
    && groupadd --system app \
    && useradd --system --gid app --home-dir /app app

COPY pyproject.toml uv.lock README.md ./
COPY src ./src
COPY migrations ./migrations
COPY alembic.ini ./

RUN uv sync --frozen --no-dev --no-cache \
    && chown -R app:app /app /opt/venv

USER app

EXPOSE 8000

CMD ["sh", "-c", "exec /opt/venv/bin/uvicorn sanovabase.api.app:app --host 0.0.0.0 --port ${PORT:-8000}"]
