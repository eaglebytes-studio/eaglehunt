"""Run the API with uvicorn.

    uv run python -m eaglehunt.scripts.serve                 # http://127.0.0.1:8100
    uv run python -m eaglehunt.scripts.serve --port 8101 --reload

Equivalent to `uv run uvicorn eaglehunt.main:create_app --factory --port 8100`, plus a bounded
graceful shutdown so Ctrl+C and reloads do not wait on open event streams.
"""

from __future__ import annotations

import argparse

import uvicorn

from eaglehunt.config import API_DIR, get_settings


def main(argv: list[str] | None = None) -> None:
    parser = argparse.ArgumentParser(prog="eaglehunt.scripts.serve", description="Run the Eaglehunt API.")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8100)
    parser.add_argument("--reload", action="store_true", help="restart when files under api/eaglehunt change")
    args = parser.parse_args(argv)
    try:
        get_settings().validate_exposure(args.host)
    except ValueError as exc:
        parser.error(str(exc))
    uvicorn.run(
        "eaglehunt.main:create_app",
        factory=True,
        host=args.host,
        proxy_headers=False,
        access_log=False,  # OAuth callbacks and screen capability URLs contain credentials.
        port=args.port,
        reload=args.reload,
        reload_dirs=[str(API_DIR / "eaglehunt")] if args.reload else None,
        timeout_graceful_shutdown=5,
    )


if __name__ == "__main__":
    main()
