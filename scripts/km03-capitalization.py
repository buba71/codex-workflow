#!/usr/bin/env python3
"""KM-03: prepare and validate local knowledge candidates only.

This module intentionally has no network, Wiki, subprocess, or Git integration.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path


EMAIL_RE = re.compile(r"\b[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}\b")
UUID_RE = re.compile(
    r"\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}\b"
)
ABS_PATH_RE = re.compile(r"(?<!\w)/(?:[A-Za-z0-9._-]+/)+[A-Za-z0-9._-]+")
SECRET_RE = re.compile(
    r"\b(?:api[_-]?key|token|secret|password|sk|ghp)[=: _-]+[A-Za-z0-9+/._-]{8,}\b",
    re.IGNORECASE,
)


class Km03Error(Exception):
    pass


def fail(message: str) -> None:
    raise Km03Error(message)


def redact(text: str) -> str:
    text = EMAIL_RE.sub("[REDACTED_EMAIL]", text)
    text = UUID_RE.sub("[REDACTED_UUID]", text)
    text = SECRET_RE.sub("[REDACTED_SECRET]", text)
    return ABS_PATH_RE.sub("[REDACTED_PATH]", text)


def normalise(text: str) -> str:
    return re.sub(r"\s+", " ", text.strip()).casefold()


def source_path(root: Path, raw: str) -> Path:
    root = root.resolve()
    path = Path(raw)
    if not path.is_absolute():
        path = root / path
    resolved = path.resolve(strict=False)
    if ".wiki" in resolved.parts or "agent-memory" in resolved.parts:
        fail(f"source is not locally attested: {raw}")
    try:
        resolved.relative_to(root)
    except ValueError:
        fail(f"source is outside source root: {raw}")
    if not resolved.is_file():
        fail(f"source does not exist: {raw}")
    return resolved


def read_manifest(path: Path, root: Path) -> list[dict[str, str]]:
    records: list[dict[str, str]] = []
    for line_no, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        fields = line.split("\t")
        if len(fields) != 6:
            fail(f"manifest line {line_no} must contain 6 tab-separated fields")
        source_id, raw_path, scope, authorization, confidentiality, attestation = fields
        if authorization != "AUTHORIZED":
            fail(f"source {source_id} is not authorized")
        if confidentiality not in {"PUBLIC", "ANONYMIZED"}:
            fail(f"source {source_id} has unsupported confidentiality")
        if attestation != "LOCAL_EXPORT":
            fail(f"source {source_id} is not locally attested")
        records.append(
            {
                "source_id": source_id,
                "path": str(source_path(root, raw_path)),
                "source_ref": str(source_path(root, raw_path).relative_to(root)),
                "scope": scope,
                "confidentiality": confidentiality,
            }
        )
    if not records:
        fail("manifest contains no authorized sources")
    return records


def extract_candidates(record: dict[str, str]) -> list[dict[str, object]]:
    path = Path(record["path"])
    lines = path.read_text(encoding="utf-8").splitlines()
    source_hash = hashlib.sha256(path.read_bytes()).hexdigest()
    found: list[dict[str, object]] = []
    current: dict[str, object] | None = None
    for number, line in enumerate(lines, 1):
        match = re.match(r"^## Candidate:\s*(.+?)\s*$", line)
        if match:
            if current is not None:
                found.append(current)
            current = {
                "title": match.group(1),
                "start_line": number,
                "body": [],
            }
        elif current is not None:
            current["body"].append(line)  # type: ignore[union-attr]
    if current is not None:
        found.append(current)
    prepared: list[dict[str, object]] = []
    for item in found:
        body = redact("\n".join(item["body"]).strip())  # type: ignore[arg-type]
        if not body:
            fail(f"empty candidate at {path}:{item['start_line']}")
        # Titles are editorial labels; identical lessons with different labels
        # must still collapse to one candidate.
        fingerprint = hashlib.sha256(normalise(body).encode()).hexdigest()
        prepared.append(
            {
                "title": redact(str(item["title"])),
                "content": body,
                "fingerprint": fingerprint,
                "status": "PENDING",
                "scope": record["scope"],
                "provenance": {
                    "source_id": record["source_id"],
                    "source_path": record["source_ref"],
                    "source_sha256": source_hash,
                    "start_line": item["start_line"],
                    "confidentiality": record["confidentiality"],
                },
            }
        )
    return prepared


def candidate_files(out: Path) -> list[Path]:
    directory = out / "candidates"
    if not directory.is_dir():
        fail(f"candidate directory is missing: {directory}")
    return sorted(directory.glob("*.json"))


def load_candidate(path: Path) -> dict[str, object]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        fail(f"invalid candidate {path}: {exc}")
    if not isinstance(value, dict):
        fail(f"candidate is not an object: {path}")
    return value


def lint_candidate(path: Path, value: dict[str, object]) -> None:
    for field in ("title", "content", "fingerprint", "status", "scope", "provenance"):
        if not value.get(field):
            fail(f"candidate missing field {field}: {path}")
    if value["status"] not in {"PENDING", "APPROVED"}:
        fail(f"invalid candidate status: {path}")
    content = str(value["title"]) + "\n" + str(value["content"])
    if EMAIL_RE.search(content) or UUID_RE.search(content) or ABS_PATH_RE.search(content) or SECRET_RE.search(content):
        fail(f"candidate contains sensitive data: {path}")
    if value["status"] == "APPROVED":
        validation = value.get("validation")
        if not isinstance(validation, dict) or not validation.get("reviewer_hash") or not validation.get("timestamp"):
            fail(f"approved candidate lacks human validation: {path}")


def prepare(args: argparse.Namespace) -> None:
    root = Path(args.source_root).resolve()
    out = Path(args.out).resolve()
    records = read_manifest(Path(args.manifest).resolve(), root)
    (out / "candidates").mkdir(parents=True, exist_ok=True)
    seen: set[str] = set()
    for record in records:
        for candidate in extract_candidates(record):
            fingerprint = str(candidate["fingerprint"])
            if fingerprint in seen:
                continue
            seen.add(fingerprint)
            target = out / "candidates" / f"{fingerprint[:16]}.json"
            target.write_text(json.dumps(candidate, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"prepared={len(seen)} output={out}")


def validate(args: argparse.Namespace) -> None:
    path = Path(args.candidate).resolve()
    candidate = load_candidate(path)
    if args.decision != "APPROVED":
        fail("only APPROVED is accepted for human validation")
    if not args.reviewer or not args.scope or not args.timestamp:
        fail("reviewer, scope and timestamp are required")
    if candidate.get("scope") != args.scope:
        fail("validation scope does not match candidate scope")
    candidate["status"] = "APPROVED"
    candidate["validation"] = {
        "reviewer_hash": hashlib.sha256(args.reviewer.encode()).hexdigest(),
        "timestamp": args.timestamp,
        "decision": args.decision,
    }
    path.write_text(json.dumps(candidate, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"validated={path}")


def lint(args: argparse.Namespace) -> None:
    out = Path(args.out).resolve()
    if (out / "published").exists():
        fail("publication directory is forbidden")
    files = candidate_files(out)
    if not files:
        fail("no candidates found")
    for path in files:
        lint_candidate(path, load_candidate(path))
    print(f"lint=PASS candidates={len(files)}")


def checkpoint(args: argparse.Namespace) -> None:
    out = Path(args.out).resolve()
    lint(argparse.Namespace(out=str(out)))
    files = candidate_files(out)
    entries = []
    for path in files:
        candidate = load_candidate(path)
        if candidate.get("status") != "APPROVED":
            fail("checkpoint refused: pending candidates remain")
        entries.append({"file": path.name, "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
    checkpoint_data = {
        "checkpoint_version": 1,
        "status": "SEALED",
        "created_at": datetime.now(timezone.utc).isoformat(),
        "output": str(out),
        "candidates": entries,
        "publication": "FORBIDDEN",
    }
    Path(args.file).resolve().write_text(json.dumps(checkpoint_data, indent=2) + "\n", encoding="utf-8")
    print(f"checkpoint=SEALED file={Path(args.file).resolve()}")


def slugify(title: str) -> str:
    slug = re.sub(r"[^a-z0-9]+", "-", title.casefold()).strip("-")
    if not slug:
        fail("candidate title has no usable slug")
    return slug


def frontmatter_value(path: Path, key: str) -> str:
    prefix = f"{key}: "
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith(prefix):
            return line[len(prefix):].strip()
        if line == "---" and prefix != "title: ":
            continue
    return ""


def wiki_articles(wiki: Path) -> list[Path]:
    return sorted((wiki / "wiki").rglob("*.md")) if (wiki / "wiki").is_dir() else []


def promote(args: argparse.Namespace) -> None:
    checkpoint_path = Path(args.checkpoint).resolve()
    candidates_root = Path(args.candidates).resolve()
    wiki = Path(args.wiki).resolve()
    if not checkpoint_path.is_file():
        fail(f"checkpoint does not exist: {checkpoint_path}")
    if not candidates_root.is_dir():
        fail(f"candidate directory does not exist: {candidates_root}")
    try:
        checkpoint_data = json.loads(checkpoint_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        fail(f"invalid checkpoint: {exc}")
    if checkpoint_data.get("status") != "SEALED":
        fail("checkpoint is not SEALED")
    if checkpoint_data.get("publication") != "FORBIDDEN":
        fail("checkpoint publication must remain FORBIDDEN")
    if not args.g5_proof or not args.write_auth:
        fail("promotion requires G5 proof and scoped write authorization evidence")
    g5_proof = Path(args.g5_proof).resolve()
    write_auth = Path(args.write_auth).resolve()
    if not g5_proof.is_file() or not write_auth.is_file():
        fail("promotion proof or write authorization does not exist")
    g5_lines = g5_proof.read_text(encoding="utf-8").splitlines()
    auth_lines = write_auth.read_text(encoding="utf-8").splitlines()
    if "gate=G5" not in g5_lines or "result=PASS" not in g5_lines or "human_validation=APPROVED" not in g5_lines or "g5_final_status=PASS" not in g5_lines:
        fail("G5 proof is not a final PASS")
    checkpoint_digest = hashlib.sha256(checkpoint_path.read_bytes()).hexdigest()
    if f"checkpoint_sha256={checkpoint_digest}" not in g5_lines:
        fail("G5 proof is not bound to this checkpoint")
    proof = dict(line.split("=", 1) for line in g5_lines if "=" in line)
    auth = dict(line.split("=", 1) for line in auth_lines if "=" in line)
    if auth.get("status") != "APPROVED" or auth.get("scope") not in {"engineering", "agentic-engineering"} or not auth.get("approved_by") or not auth.get("approved_at"):
        fail("write authorization is not approved for an allowlisted scope")
    identity_fields = ("task_id", "repo_root", "mission", "checkpoint_sha256")
    if any(not proof.get(field) or not auth.get(field) or proof.get(field) != auth.get(field) for field in identity_fields):
        fail("G5 proof and write authorization identities do not match")
    if auth.get("checkpoint_sha256") != checkpoint_digest or not auth.get("mission"):
        fail("write authorization is not bound to this checkpoint and mission")
    if not proof.get("task_id") or not proof.get("repo_root"):
        fail("G5 proof lacks task and repository identity")
    entries = checkpoint_data.get("candidates")
    if not isinstance(entries, list) or not entries:
        fail("SEALED checkpoint has no candidates")
    checkpoint_id = args.checkpoint_id or checkpoint_path.parent.name.upper()
    if not checkpoint_id:
        fail("promotion requires a checkpoint identifier")

    existing: dict[str, Path] = {}
    for article in wiki_articles(wiki):
        fingerprint = frontmatter_value(article, "fingerprint")
        if fingerprint:
            if fingerprint in existing:
                fail(f"duplicate fingerprint already exists: {fingerprint}")
            existing[fingerprint] = article

    # Validate every entry and all output paths before creating any Wiki file.
    planned_paths: set[Path] = set()
    checkpoint_fingerprints: set[str] = set()
    for entry in entries:
        if not isinstance(entry, dict) or not entry.get("file") or not entry.get("sha256"):
            fail("checkpoint candidate entry is incomplete")
        candidate_path = (candidates_root / str(entry["file"])).resolve()
        try:
            candidate_path.relative_to(candidates_root)
        except ValueError:
            fail(f"candidate escapes checkpoint directory: {entry['file']}")
        if not candidate_path.is_file() or hashlib.sha256(candidate_path.read_bytes()).hexdigest() != entry["sha256"]:
            fail(f"checkpoint candidate hash or file mismatch: {entry['file']}")
        candidate = load_candidate(candidate_path)
        lint_candidate(candidate_path, candidate)
        if candidate.get("status") != "APPROVED":
            fail(f"checkpoint candidate is not APPROVED: {entry['file']}")
        scope = str(candidate.get("scope", ""))
        if scope not in {"engineering", "agentic-engineering"} or auth.get("scope") != scope:
            fail("candidate scope does not match scoped write authorization")
        provenance = candidate.get("provenance")
        if not isinstance(provenance, dict):
            fail(f"candidate provenance is invalid: {entry['file']}")
        fingerprint = str(candidate["fingerprint"])
        if fingerprint in checkpoint_fingerprints:
            fail(f"duplicate fingerprint in checkpoint: {entry['file']}")
        checkpoint_fingerprints.add(fingerprint)
        if fingerprint in existing:
            continue
        article_path = wiki / "wiki" / "concepts" / f"{slugify(str(candidate['title']))}.md"
        raw_path = wiki / "raw" / "notes" / f"{slugify(str(candidate['title']))}.md"
        if article_path.exists() or raw_path.exists() or article_path in planned_paths or raw_path in planned_paths:
            fail(f"article path collision: {article_path}")
        planned_paths.update((article_path, raw_path))

    compiled = wiki / "wiki" / "concepts"
    compiled.mkdir(parents=True, exist_ok=True)
    raw_notes = wiki / "raw" / "notes"
    raw_notes.mkdir(parents=True, exist_ok=True)

    checkpoint_sha256 = checkpoint_digest
    promoted = 0
    deduplicated = 0
    for entry in entries:
        if not isinstance(entry, dict) or not entry.get("file") or not entry.get("sha256"):
            fail("checkpoint candidate entry is incomplete")
        candidate_path = (candidates_root / str(entry["file"])).resolve()
        try:
            candidate_path.relative_to(candidates_root)
        except ValueError:
            fail(f"candidate escapes checkpoint directory: {entry['file']}")
        if not candidate_path.is_file():
            fail(f"checkpoint candidate is missing: {entry['file']}")
        actual_hash = hashlib.sha256(candidate_path.read_bytes()).hexdigest()
        if actual_hash != entry["sha256"]:
            fail(f"checkpoint hash mismatch: {entry['file']}")
        candidate = load_candidate(candidate_path)
        lint_candidate(candidate_path, candidate)
        if candidate.get("status") != "APPROVED":
            fail(f"checkpoint candidate is not APPROVED: {entry['file']}")
        scope = str(candidate.get("scope", ""))
        if scope not in {"engineering", "agentic-engineering"}:
            fail(f"candidate scope is not an allowlisted global topic: {scope}")
        if auth.get("scope") != scope:
            fail("write authorization scope does not match candidate scope")
        fingerprint = str(candidate["fingerprint"])
        if fingerprint in existing:
            print(f"DEDUPLICATED: {entry['file']}")
            deduplicated += 1
            continue
        article = compiled / f"{slugify(str(candidate['title']))}.md"
        if article.exists():
            fail(f"article path collision: {article}")
        provenance = candidate["provenance"]
        if not isinstance(provenance, dict):
            fail(f"candidate provenance is invalid: {entry['file']}")
        today = datetime.now(timezone.utc).date().isoformat()
        raw_note = raw_notes / f"{slugify(str(candidate['title']))}.md"
        raw_note.write_text(
            "---\n"
            f"title: {candidate['title']}\n"
            "summary: Redacted approved candidate retained as immutable test input\n"
            "type: notes\n"
            f"tags: [{scope}, approved-candidate]\n"
            f"ingested: {today}\n"
            f"source: raw/notes/{raw_note.name}\n"
            "kind: approved-candidate\n"
            f"candidate_file: {entry['file']}\n"
            f"source_path: {provenance.get('source_path', '')}\n"
            f"source_sha256: {provenance.get('source_sha256', '')}\n"
            "---\n\n"
            f"{candidate['content']}\n",
            encoding="utf-8",
        )
        article.write_text(
            "---\n"
            f"title: {candidate['title']}\n"
            f"summary: Approved {scope} knowledge for supervised reuse\n"
            "category: concept\n"
            f"created: {today}\n"
            f"updated: {today}\n"
            f"tags: [{scope}, supervised-promotion]\n"
            "confidence: medium\n"
            "volatility: warm\n"
            f"checkpoint: {checkpoint_id}\n"
            "checkpoint_status: SEALED\n"
            f"checkpoint_sha256: {checkpoint_sha256}\n"
            f"candidate_file: {entry['file']}\n"
            f"candidate_sha256: {actual_hash}\n"
            f"fingerprint: {fingerprint}\n"
            f"source_id: {provenance.get('source_id', '')}\n"
            f"source_path: {provenance.get('source_path', '')}\n"
            f"source_sha256: {provenance.get('source_sha256', '')}\n"
            f"source_line: {provenance.get('start_line', '')}\n"
            f"scope: {candidate['scope']}\n"
            "sources:\n"
            f"  - raw/notes/{raw_note.name}\n"
            "provenance: supervised-promotion\n"
            "---\n\n"
            f"# {candidate['title']}\n\n"
            f"{candidate['content']}\n\n"
            "## Sources\n\n"
            f"- [Approved candidate](../../raw/notes/{raw_note.name})\n\n"
            "## Reuse\n\n"
            "This article is advisory knowledge. Project evidence and gates remain authoritative.\n",
            encoding="utf-8",
        )
        existing[fingerprint] = article
        print(f"PROMOTED: {entry['file']}")
        promoted += 1
    print(f"promotion=PASS checkpoint={checkpoint_id} promoted={promoted} deduplicated={deduplicated}")


def query(args: argparse.Namespace) -> None:
    wiki = Path(args.wiki).resolve()
    terms = [term.casefold() for term in args.query.split() if term.strip()]
    if not terms:
        fail("query is empty")
    matches = 0
    for article in wiki_articles(wiki):
        text = article.read_text(encoding="utf-8")
        haystack = text.casefold()
        if not all(term in haystack for term in terms):
            continue
        title = frontmatter_value(article, "title") or article.stem
        source_path = frontmatter_value(article, "source_path") or "unknown"
        print(f"title={title} source_path={source_path} article={article.relative_to(wiki)}")
        matches += 1
    if matches == 0:
        fail("no matching knowledge")


def parser() -> argparse.ArgumentParser:
    command = argparse.ArgumentParser(description="KM-03 local supervised capitalization")
    sub = command.add_subparsers(dest="command", required=True)
    p = sub.add_parser("prepare")
    p.add_argument("--manifest", required=True)
    p.add_argument("--source-root", required=True)
    p.add_argument("--out", required=True)
    p.set_defaults(function=prepare)
    p = sub.add_parser("validate")
    p.add_argument("--candidate", required=True)
    p.add_argument("--reviewer", required=True)
    p.add_argument("--scope", required=True)
    p.add_argument("--decision", required=True)
    p.add_argument("--timestamp", required=True)
    p.set_defaults(function=validate)
    p = sub.add_parser("lint")
    p.add_argument("--out", required=True)
    p.set_defaults(function=lint)
    p = sub.add_parser("checkpoint")
    p.add_argument("--out", required=True)
    p.add_argument("--file", required=True)
    p.set_defaults(function=checkpoint)
    p = sub.add_parser("promote")
    p.add_argument("--checkpoint", required=True)
    p.add_argument("--candidates", required=True)
    p.add_argument("--wiki", required=True)
    p.add_argument("--checkpoint-id")
    p.add_argument("--g5-proof")
    p.add_argument("--write-auth")
    p.set_defaults(function=promote)
    p = sub.add_parser("query")
    p.add_argument("--wiki", required=True)
    p.add_argument("--query", required=True)
    p.set_defaults(function=query)
    return command


def main() -> int:
    try:
        args = parser().parse_args()
        args.function(args)
        return 0
    except Km03Error as exc:
        print(f"BLOCKED: {exc}", file=sys.stderr)
        return 1
    except OSError as exc:
        print(f"BLOCKED: filesystem error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
