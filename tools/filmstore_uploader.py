#!/usr/bin/env python3
"""Filmstore Hugging Face/Xet uploader.

Uses the official huggingface_hub SDK without transcoding source media.
Install with:
    python -m pip install -U huggingface_hub
"""

from __future__ import annotations

import argparse
import math
import os
import sys
from collections import Counter
from pathlib import Path

from huggingface_hub import HfApi


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="Upload Filmstore media with Hugging Face Xet.")
    sub = parser.add_subparsers(dest="command", required=True)

    upload = sub.add_parser("upload", help="Upload a file or folder in one Hub commit.")
    upload.add_argument("--repo-id", required=True, help="owner/dataset-name")
    upload.add_argument("--local", required=True, type=Path, help="Local file or folder")
    upload.add_argument("--remote", required=True, help="Remote path in the dataset repo")
    upload.add_argument("--revision", default="main")
    upload.add_argument("--token", default=None, help="Prefer HF_TOKEN instead of this flag")
    upload.add_argument("--message", default="Upload Filmstore media")
    upload.add_argument(
        "--max-files-per-folder",
        type=int,
        default=9000,
        help="Refuse folders above this safe per-directory file count (default: 9000)",
    )
    upload.add_argument("--high-performance", action="store_true")

    url = sub.add_parser("url", help="Print a public resolve URL.")
    url.add_argument("--repo-id", required=True)
    url.add_argument("--path", required=True)
    url.add_argument("--revision", default="main")

    return parser


def _validate_folder_limits(root: Path, max_files: int) -> tuple[int, list[tuple[str, int]]]:
    if max_files < 1:
        raise ValueError("--max-files-per-folder must be at least 1")

    counts: Counter[str] = Counter()
    total = 0
    for path in root.rglob("*"):
        if not path.is_file():
            continue
        total += 1
        relative_parent = path.parent.relative_to(root).as_posix()
        counts[relative_parent if relative_parent != "." else "<root>"] += 1

    offenders = sorted(
        ((folder, count) for folder, count in counts.items() if count > max_files),
        key=lambda item: item[1],
        reverse=True,
    )
    return total, offenders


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

    if local.is_dir():
        try:
            total, offenders = _validate_folder_limits(
                local,
                args.max_files_per_folder,
            )
        except ValueError as error:
            print(f"ERROR: {error}", file=sys.stderr)
            return 2

        print(f"Preparing {total} file(s) for one Hugging Face commit.")
        if offenders:
            print(
                "ERROR: one or more folders exceed the safe file-count limit.",
                file=sys.stderr,
            )
            for folder, count in offenders:
                shards = math.ceil(count / args.max_files_per_folder)
                print(
                    f"  {folder}: {count} files; split into at least {shards} shards.",
                    file=sys.stderr,
                )
            print(
                "Use shard folders such as part-001, part-002 before retrying.",
                file=sys.stderr,
            )
            return 2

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
    print(
        f"https://huggingface.co/datasets/{args.repo_id}/resolve/"
        f"{args.revision}/{remote_path}"
    )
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
