#!/usr/bin/env python3
"""Search Elasticsearch for one exact request ID in one index."""

import argparse
import json
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


def search(index, request_id):
    query = {
        "query": {"term": {"request_id": request_id}},
        "size": 10,
        "sort": [{"@timestamp": "desc"}],
    }
    request = Request(
        f"http://127.0.0.1:9200/{index}/_search",
        data=json.dumps(query).encode(),
        headers={"Content-Type": "application/json"},
    )
    with urlopen(request, timeout=5) as response:
        return json.load(response)["hits"]["hits"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("index", help="Elasticsearch index name")
    parser.add_argument("request_id", help="Exact request ID")
    parser.add_argument("--wait", type=int, default=0, help="Seconds to wait for ingestion")
    args = parser.parse_args()
    deadline = time.monotonic() + args.wait
    while True:
        try:
            hits = search(args.index, args.request_id)
        except HTTPError as exc:
            if exc.code == 404:
                hits = []
            else:
                raise
        except URLError as exc:
            print(f"Elasticsearch unavailable: {exc}", file=sys.stderr)
            return 2
        if hits:
            for hit in hits:
                print(json.dumps({"index": hit["_index"], **hit["_source"]}, indent=2))
            return 0
        if time.monotonic() >= deadline:
            print(f"No log for {args.request_id} in {args.index}")
            return 1
        time.sleep(1)


if __name__ == "__main__":
    raise SystemExit(main())
