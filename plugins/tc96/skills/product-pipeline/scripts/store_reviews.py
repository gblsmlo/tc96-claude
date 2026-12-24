#!/usr/bin/env python3
"""Reads the user reviews on the public page of each app. Prints one JSON object per review, without the author.

Usage: store_reviews.py [--country br] [--max-stars 5] <app page link>...
Links: https://apps.apple.com/<country>/app/<name>/id<number>
       https://play.google.com/store/apps/details?id=<package>
"""
import argparse
import json
import re
import sys
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone

LANGUAGES = {"br": "pt_BR", "pt": "pt_PT", "us": "en_US", "gb": "en_GB", "es": "es_ES", "mx": "es_419"}
REVIEW_ID = re.compile(r"[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}")


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(request, timeout=20) as response:
        return response.read().decode("utf-8", errors="replace")


def walk(node):
    yield node
    children = node.values() if isinstance(node, dict) else node if isinstance(node, list) else ()
    for child in children:
        yield from walk(child)


def app_store(link, country):
    ident = re.search(r"/id(\d+)", link).group(1)
    page = f"https://apps.apple.com/{country}/app/id{ident}?see-all=reviews&platform=iphone"
    data = re.search(r'<script[^>]*id="serialized-server-data"[^>]*>(.*?)</script>', fetch(page), re.S)
    reviews = {}
    for node in walk(json.loads(data.group(1)) if data else None):
        if isinstance(node, dict) and node.get("$kind") == "Review":
            reviews[node["id"]] = {
                "stars": node["rating"],
                "date": node["date"][:10],
                "helpful": None,
                "text": f"{node.get('title', '')}. {node.get('contents', '')}",
            }
    return page, list(reviews.values())


def google_play(link, country):
    package = urllib.parse.parse_qs(urllib.parse.urlparse(link).query)["id"][0]
    query = urllib.parse.urlencode({"id": package, "hl": LANGUAGES.get(country, "en"), "gl": country.upper()})
    page = f"https://play.google.com/store/apps/details?{query}"
    reviews = {}
    for block in re.findall(r"AF_initDataCallback\(\{.*?data:(.*?), sideChannel: \{\}\}\);</script>", fetch(page), re.S):
        for node in walk(json.loads(block)):
            if isinstance(node, list) and len(node) > 6 and isinstance(node[0], str) and REVIEW_ID.fullmatch(node[0]):
                reviews[node[0]] = {
                    "stars": node[2],
                    "date": datetime.fromtimestamp(node[5][0], timezone.utc).strftime("%Y-%m-%d"),
                    "helpful": node[6],
                    "text": node[4],
                }
    return page, list(reviews.values())


def read(link, country):
    host = urllib.parse.urlparse(link).hostname
    reader = {"apps.apple.com": app_store, "play.google.com": google_play}.get(host)
    if reader is None:
        return link, [], "not an App Store or Google Play link"
    try:
        page, reviews = reader(link, country)
    except Exception as error:
        return link, [], f"{type(error).__name__}: {error}"
    return page, reviews, None if reviews else "the page shows no review, or its format changed"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--country", default="br", type=str.lower)
    parser.add_argument("--max-stars", default=5, type=int)
    parser.add_argument("links", nargs="+")
    args = parser.parse_args()
    if not re.fullmatch(r"[a-z]{2}", args.country):
        parser.error("country is a two-letter code")
    with ThreadPoolExecutor(max_workers=3) as pool:
        results = list(pool.map(lambda link: read(link, args.country), args.links))
    for page, reviews, error in results:
        for review in sorted(reviews, key=lambda r: r["date"], reverse=True):
            if review["stars"] <= args.max_stars:
                print(json.dumps({"page": page, **review}, ensure_ascii=False))
        dates = sorted(r["date"] for r in reviews)
        found = error or f"{len(reviews)} reviews, {dates[0]} to {dates[-1]}"
        print(f"store_reviews: {page}: {found}", file=sys.stderr)
    sys.exit(1 if any(error for _, _, error in results) else 0)


if __name__ == "__main__":
    main()
