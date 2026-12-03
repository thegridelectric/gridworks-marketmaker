# syntax=docker/dockerfile:1
#
# The MarketMaker as a container. The build context is this checkout; the
# image has the locked environment, the gwmm entry point and the maker's
# dev-universe identity (dev-universe/, a copy of the registry's export),
# which GWMM_G_NODE_PATH names, so a d1 run sets nothing for identity.
# Every other setting is a GWMM_ environment variable from the run; another
# universe mounts its own g.node.gt file and points GWMM_G_NODE_PATH at it.
#
# CI publishes it as ghcr.io/thegridelectric/gwmm:<YYYYMMDD>__<short sha>
# (image.yml); a local build takes the same tag with a __dirty suffix.
#
#     podman build -t gwmm:<YYYYMMDD>__<short sha>__dirty .
#     podman run --rm --env-file .env gwmm:<tag>

FROM docker.io/library/python:3.12-slim-bookworm AS build
COPY --from=ghcr.io/astral-sh/uv:0.12.23 /uv /usr/local/bin/uv
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never
WORKDIR /app
COPY pyproject.toml uv.lock README.md LICENSE ./
COPY src/ src/
RUN uv sync --locked --no-dev && rm -rf /root/.cache/uv

FROM docker.io/library/python:3.12-slim-bookworm
WORKDIR /app
COPY --from=build /app /app
COPY dev-universe/d1.isone.me.versant.keene-g.node.gt-006.json /mm/g.node.gt.json
RUN groupadd --gid 1000 mm \
    && useradd --uid 1000 --gid 1000 --create-home mm
USER mm
ENV PATH="/app/.venv/bin:$PATH" \
    GWMM_G_NODE_PATH=/mm/g.node.gt.json
ENTRYPOINT ["gwmm"]
CMD ["rabbit"]
