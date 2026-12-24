"""Turns docs/privacy-policy.md into the web page Firebase Hosting serves.

Handles the small part of Markdown the policy uses: headings, paragraphs,
bullet lists, **bold**, _italics_, `code` and bare links.
Usage: python3 tool/policy_html.py docs/privacy-policy.md OUT.html
"""
import html
import re
import sys


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<!\w)_(.+?)_(?!\w)", r"<em>\1</em>", text)
    text = re.sub(r"`(.+?)`", r"<code>\1</code>", text)
    text = re.sub(r"(https://[^\s<]+[^\s<.,)])", r'<a href="\1">\1</a>', text)
    text = re.sub(
        r"([\w.+-]+@[\w-]+\.[\w.]+)", r'<a href="mailto:\1">\1</a>', text
    )
    return text


def convert(markdown):
    out, para, items = [], [], []

    def flush():
        if para:
            out.append("<p>" + inline(" ".join(para)) + "</p>")
            para.clear()
        if items:
            out.append(
                "<ul>" + "".join(f"<li>{inline(i)}</li>" for i in items) + "</ul>"
            )
            items.clear()

    for line in markdown.splitlines():
        stripped = line.strip()
        if not stripped:
            flush()
        elif stripped.startswith("#"):
            flush()
            level = len(stripped) - len(stripped.lstrip("#"))
            out.append(f"<h{level}>{inline(stripped[level:].strip())}</h{level}>")
        elif stripped.startswith("- "):
            if para:
                flush()
            items.append(stripped[2:])
        elif items and line.startswith("  "):
            items[-1] += " " + stripped
        else:
            if items:
                flush()
            # A line ending in two spaces or a bold label keeps its own line.
            para.append(stripped + ("<br>" if stripped.startswith("**") else ""))
    flush()
    return "\n".join(out).replace("&lt;br&gt;", "<br>")


PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Tap to Freedom: Privacy Policy</title>
<style>
  body {{ font-family: system-ui, -apple-system, sans-serif; line-height: 1.55;
         max-width: 42rem; margin: 2rem auto; padding: 0 1.25rem; color: #1f2937; }}
  h1 {{ font-size: 1.8rem; color: #166534; }}
  h2 {{ font-size: 1.2rem; margin-top: 2rem; }}
  a {{ color: #15803d; word-break: break-word; }}
  @media (prefers-color-scheme: dark) {{
    body {{ background: #111827; color: #e5e7eb; }}
    h1 {{ color: #4ade80; }} a {{ color: #4ade80; }}
  }}
</style>
</head>
<body>
{body}
</body>
</html>
"""

if __name__ == "__main__":
    source, target = sys.argv[1], sys.argv[2]
    with open(source, encoding="utf-8") as f:
        body = convert(f.read())
    with open(target, "w", encoding="utf-8") as f:
        f.write(PAGE.format(body=body))
