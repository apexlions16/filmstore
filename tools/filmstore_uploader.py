#!/usr/bin/env python3
"""Filmstore Hugging Face/Xet uploader.

Uses the official huggingface_hub SDK. Install with:
    python -m pip install -U huggingface_hub
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

from huggingface_hub import HfApi


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Upload Filmstore media with Hugging Face Xet.")
    sub = parser.add_subparsers(dest="command", required=True)

    upload = sub.add_parser("upload", help="Upload a file or folder.")
    upload.add_argument("--repo-id", required=True, help="owner/dataset-name")
    upload.add_argument("--local", required=True, type=Path, help="Local file or folder")
    upload.add_argument("--remote", required=True, help="Remote path in the dataset repo")
    upload.add_argument("--revision", default="main")
    upload.add_argument("--token", default=None, help="Prefer HF_TOKEN instead of this flag")
    upload.add_argument("--message", default="Upload Filmstore media")
    upload.add_argument("--high-performance", action="store_true")

    url = sub.add_parser("url", help="Print a public resolve URL.")
    url.add_argument("--repo-id", required=True)
    url.add_argument("--path", required=True)
    url.add_argument("--revision", default="main")

    return parser


def upload(args: argparse.Namespace) -> int:
    local: Path = args.local.expanduser().resolve()
    if not local.exists():
        print(f"ERROR: local path does not exist: {local}", file=sys.stderr)
        return 2

    token = args.token or os.environ.get("HF_TOKEN")
    if not token:
        print("ERROR: set HF_TOKEN or pass --token.", file=sys.stderr)
        return 2

    if args.high_performance:
        os.environ["HF_XET_HIGH_PERFORMANCE"] = "1"

    api = HfApi(token=token)
    if local.is_dir():
        result = api.upload_folder(
            repo_id=args.repo_id,
            repo_type="dataset",
            folder_path=str(local),
            path_in_repo=args.remote.strip("/"),
            revision=args.revision,
            commit_message=args.message,
        )
    else:
        remote = args.remote.strip("/")
        if remote.endswith("/"):
            remote += local.name
        elif Path(remote).suffix == "":
            remote = f"{remote}/{local.name}"
        result = api.upload_file(
            repo_id=args.repo_id,
            repo_type="dataset",
            path_or_fileobj=str(local),
            path_in_repo=remote,
            revision=args.revision,
            commit_message=args.message,
        )

    print(result)
    print("\nResolve URL template:")
    remote_path = args.remote.strip("/")
    if local.is_file() and Path(remote_path).suffix == "":
        remote_path = f"{remote_path}/{local.name}"
    print(f"https://huggingface.co/datasets/{args.repo_id}/resolve/{args.revision}/{remote_path}")
    return 0


def print_url(args: argparse.Namespace) -> int:
    print(
        f"https://huggingface.co/datasets/{args.repo_id}/resolve/"
        f"{args.revision}/{args.path.lstrip('/')}"
    )
    return 0


def main() -> int:
    args = build_parser().parse_args()
    if args.command == "upload":
        return upload(args)
    if args.command == "url":
        return print_url(args)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
