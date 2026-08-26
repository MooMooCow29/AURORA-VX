#!/usr/bin/env python3
"""Public-repository audit for AURORA-VX."""
from __future__ import annotations
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
EXCLUDED = {'.git', '.venv', 'build', 'slprj', 'codegen', '__pycache__'}
FORBIDDEN_NAMES = {'.env', 'id_rsa', 'id_ed25519'}
FORBIDDEN_SUFFIXES = {'.pyc', '.pyo', '.asv', '.slxc', '.zip', '.7z'}
PATTERNS = {
    'possible secret': re.compile(r'(?i)(api[_-]?key|password|secret|private[_-]?key)\s*[:=]\s*[^\s<]+'),
    'personal Windows path': re.compile(r'(?i)[A-Z]:\\Users\\[^\\\s]+'),
    'personal Linux home': re.compile(r'/home/(?!runner|oai|matlab)[^/\s]+'),
    'employer reference': re.compile(r'(?i)\bMBDA\b'),
}

def files():
    for path in ROOT.rglob('*'):
        if any(part in EXCLUDED for part in path.parts):
            continue
        if path.is_file():
            yield path

def main() -> int:
    issues: list[str] = []
    for path in files():
        rel = path.relative_to(ROOT)
        if path.name in FORBIDDEN_NAMES or path.suffix.lower() in FORBIDDEN_SUFFIXES:
            issues.append(f'forbidden generated or sensitive file: {rel}')
            continue
        if path.stat().st_size > 5_000_000:
            issues.append(f'large file above 5 MB: {rel}')
        if path.suffix.lower() in {'.png', '.jpg', '.jpeg', '.docx', '.mat', '.slx', '.sldd'}:
            continue
        try:
            text = path.read_text(encoding='utf-8')
        except UnicodeDecodeError:
            continue
        for label, pattern in PATTERNS.items():
            if pattern.search(text):
                # Documentation may name the employer term only inside this audit rule.
                if rel.as_posix() == 'tools/repository_audit.py':
                    continue
                issues.append(f'{label}: {rel}')
    markdown = list(ROOT.rglob('*.md'))
    for path in markdown:
        text = path.read_text(encoding='utf-8')
        in_fence = False
        for line_number, line in enumerate(text.splitlines(), start=1):
            stripped = line.lstrip()
            if stripped.startswith(('```', '~~~')):
                in_fence = not in_fence
                continue
            if not in_fence and re.match(r'^#{1,6}\s+', line):
                if '**<u>' not in line or '</u>**' not in line:
                    issues.append(
                        f'uncontrolled Markdown heading in {path.relative_to(ROOT)}:'
                        f'{line_number}'
                    )
        for match in re.finditer(r'\[[^\]]+\]\(([^)]+)\)', text):
            target = match.group(1)
            if target.startswith(('http://', 'https://', '#', 'mailto:')):
                continue
            resolved = (path.parent / target.split('#')[0]).resolve()
            if not resolved.exists():
                issues.append(f'broken relative link in {path.relative_to(ROOT)}: {target}')
    if issues:
        print('Repository audit: FAIL')
        for issue in sorted(set(issues)):
            print(f' - {issue}')
        return 1
    print('Repository audit: PASS')
    print(f'Files checked: {sum(1 for _ in files())}')
    print(f'Markdown documents checked: {len(markdown)}')
    return 0

if __name__ == '__main__':
    sys.exit(main())
