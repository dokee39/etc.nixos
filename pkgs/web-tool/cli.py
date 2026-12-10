import argparse
import html
import json
import os
from pathlib import Path
import sys

from filter_utils import filter_and_rank


BRAVE_SEARCH_URL = "https://api.search.brave.com/res/v1/web/search"
BRAVE_MAX_COUNT = 20
MAX_RESPONSE_BYTES = 10 * 1024 * 1024


def fail(args, error_type, reason, **details):
    if args.json:
        print(json.dumps({"type": error_type, "reason": reason, **details}, ensure_ascii=False))
    else:
        print(f"Error: {reason}", file=sys.stderr)
    sys.exit(1)


def cmd_search(args):
    query = args.query.strip()
    if not query:
        fail(args, "invalid_query", "search query must not be empty")
    if args.max_results < 1:
        fail(args, "invalid_argument", f"max-results must be >= 1, got {args.max_results}")

    api_key = os.getenv("BRAVE_API_KEY", "").strip()
    if not api_key:
        key_file = os.getenv("BRAVE_API_KEY_FILE", "").strip()
        if not key_file:
            fail(args, "missing_api_key", "BRAVE_API_KEY or BRAVE_API_KEY_FILE must be set")
        try:
            api_key = Path(key_file).read_text(encoding="utf-8").strip()
        except OSError as e:
            fail(args, "missing_api_key", f"cannot read BRAVE_API_KEY_FILE ({key_file}): {e.strerror or e}")
        if not api_key:
            fail(args, "missing_api_key", f"BRAVE_API_KEY_FILE is empty: {key_file}")

    from curl_cffi import requests

    params = {
        "q": query,
        "count": BRAVE_MAX_COUNT,
        "country": "ALL",
        "safesearch": "moderate",
        "text_decorations": "false",
        "result_filter": "web",
        "extra_snippets": "false",
    }

    try:
        resp = requests.get(
            BRAVE_SEARCH_URL,
            params=params,
            headers={
                "Accept": "application/json",
                "Accept-Encoding": "gzip",
                "X-Subscription-Token": api_key,
            },
            timeout=30,
        )
    except requests.exceptions.Timeout:
        fail(args, "timeout", "search request timed out after 30s")
    except requests.exceptions.ConnectionError:
        fail(args, "connection_error", "cannot connect to Brave Search API")
    except requests.exceptions.RequestException as e:
        fail(args, "request_error", f"search request failed: {e}")

    if not resp.ok:
        fail(args, "http_error", f"HTTP {resp.status_code}", http_code=resp.status_code)

    try:
        payload = resp.json()
    except ValueError:
        fail(args, "invalid_response", "unexpected response from Brave Search API")

    if not isinstance(payload, dict):
        fail(args, "invalid_response", "unexpected response from Brave Search API")
    web = payload.get("web")
    if web is not None and not isinstance(web, dict):
        fail(args, "invalid_response", "unexpected response from Brave Search API")
    raw = web.get("results", []) if web else []
    if not isinstance(raw, list):
        fail(args, "invalid_response", "unexpected response from Brave Search API")

    results = [
        {
            "title": " ".join(html.unescape(item.get("title") or "").split()),
            "link": item["url"].strip(),
            "snippet": " ".join(html.unescape(item.get("description") or "").split()),
            "position": i,
        }
        for i, item in enumerate(raw, start=1)
        if isinstance(item, dict) and isinstance(item.get("url"), str) and item["url"].strip()
    ]
    results = filter_and_rank(results, args.max_results)

    if args.json:
        print(json.dumps({"type": "results", "results": results}, indent=2, ensure_ascii=False))
    elif not results:
        print("No search results found.")
    else:
        lines = [f"Found {len(results)} search results:\n"]
        for r in results:
            lines.append(f"{r['position']}. {r['title']}\n   URL: {r['link']}\n   Summary: {r['snippet']}\n")
        print("\n".join(lines).strip())


def cmd_fetch(args):
    from urllib.parse import urlsplit

    if urlsplit(args.url).scheme not in ("http", "https"):
        fail(args, "bad_scheme", f"unsupported URL scheme: {args.url}")

    from curl_cffi import requests
    from curl_cffi.curl import CURL_WRITEFUNC_ERROR
    import trafilatura

    body = bytearray()
    response_too_large = False

    def receive(chunk):
        nonlocal response_too_large
        if len(body) + len(chunk) > MAX_RESPONSE_BYTES:
            response_too_large = True
            return CURL_WRITEFUNC_ERROR
        body.extend(chunk)
        return len(chunk)

    try:
        resp = requests.get(
            args.url,
            timeout=60,
            impersonate="firefox",
            allow_redirects=True,
            content_callback=receive,
        )
    except requests.exceptions.Timeout:
        fail(args, "timeout", "request timed out after 60s")
    except requests.exceptions.ConnectionError:
        fail(args, "connection_error", f"cannot connect to {args.url}")
    except requests.exceptions.RequestException as e:
        if response_too_large:
            fail(args, "response_too_large", "response exceeds 10 MiB limit")
        fail(args, "request_error", f"fetch request failed: {e}")

    if not resp.ok:
        fail(args, "http_error", f"HTTP {resp.status_code}", http_code=resp.status_code)

    content_type = resp.headers.get("content-type", "").partition(";")[0].strip().lower()
    if (
        content_type.startswith(("image/", "audio/", "video/", "font/", "model/"))
        or content_type == "application/pdf"
    ):
        fail(args, "unsupported_content_type", f"unsupported content type: {content_type}")
    resp.content = bytes(body)
    text = resp.text
    if "\0" in text:
        fail(args, "unsupported_content_type", "binary content")

    if content_type in ("text/html", "application/xhtml+xml"):
        content = trafilatura.extract(
            text,
            url=str(resp.url),
            output_format="markdown",
            include_comments=True,
            include_links=True,
            include_tables=True,
            include_images=False,
            with_metadata=True,
        )
    else:
        content = text
    content = (content or "").strip()
    if not content:
        fail(args, "no_content", "no extractable content found")
    if args.json:
        print(json.dumps({"type": "content", "content": content}, ensure_ascii=False))
    else:
        print(content)


def main():
    parser = argparse.ArgumentParser(prog="web-tool")
    sub = parser.add_subparsers(dest="command")

    sp = sub.add_parser("search", help="Search the web")
    sp.add_argument("query", help="search query string")
    sp.add_argument("-n", "--max-results", type=int, default=15)
    sp.add_argument("--json", action="store_true", help="Output JSON")

    fp = sub.add_parser("fetch", help="Fetch URL content and extract main text")
    fp.add_argument("url", help="URL to fetch (starts with http:// or https://)")
    fp.add_argument("--json", action="store_true", help="Output JSON")

    args = parser.parse_args()

    if args.command == "search":
        cmd_search(args)
    elif args.command == "fetch":
        cmd_fetch(args)
    else:
        parser.print_help()
        sys.exit(1)


if __name__ == "__main__":
    main()
