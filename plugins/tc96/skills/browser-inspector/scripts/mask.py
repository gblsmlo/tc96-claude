"""Masks secrets in the text of stdin.

    mask.py                     all of it
    mask.py <limit> <file>      at most <limit> characters; a longer text goes whole, masked, to <file>
"""
import re
import sys

text = sys.stdin.buffer.read().decode("utf-8", "replace")
name = (r"(?:[\w-]*(?:token|secret|passw(?:or)?d|pwd|api[-_]?key|access[-_]?key|private[-_]?key|credential|jwt"
        r"|signature|session[-_]?id)[\w-]*|auth|authorization|sid|sig|session|cookie|set-cookie)")
rules = [
    (r"(?im)^(\W*(?:proxy-)?(?:authorization|cookie|set-cookie|x-api-key)\s*:\s*)(?!<redacted>).+$", r"\1<masked>"),
    (r"(?i)((?:^|[?&;\s\"\x27])(?:%s|code)=)[^&\s\"\x27#)]+" % name, r"\1<masked>"),
    (r"(?i)(\\?\"%s\\?\"\s*:\s*\\?\")[^\"\\]+" % name, r"\1<masked>"),
    (r"(?i)\b(bearer\s+)[\w.~+/=-]{6,}", r"\1<masked>"),
    (r"\beyJ[\w-]+\.[\w-]+\.[\w-]*", "<masked>"),
]
text = re.sub(r"(?m)^## (?:Third-party developer|WebMCP) tools\nNo .* available\.\n?", "", text)
for pattern, replacement in rules:
    text = re.sub(pattern, replacement, text)
if len(sys.argv) == 3 and len(text) > int(sys.argv[1]):
    limit, full = int(sys.argv[1]), sys.argv[2]
    with open(full, "w", encoding="utf-8") as out:
        out.write(text)
    text = "%s\n[...] cut at %d of %d characters; all of it: %s\n" % (text[:limit], limit, len(text), full)
sys.stdout.write(text)
