#!/usr/bin/env python3
"""Ekspor dokumen SRS IEEE 830 / jam01 SRS-Template TOMUGO dari Markdown menjadi .docx dan .pdf berformat Times New Roman 12pt, spasi 1,5, kertas A4."""

import html
import pathlib
import re
import subprocess
import tempfile


def heading_slug(title: str) -> str:
    clean = re.sub(r"`([^`]+)`", r"\1", title)
    clean = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", clean)
    clean = re.sub(r"[*_~]", "", clean).strip().lower()
    clean = re.sub(r"[^\w\s-]", "", clean)
    clean = re.sub(r"\s+", "-", clean)
    return clean.strip("-")


def clean_latex_expr(expr: str) -> str:
    s = expr
    s = s.replace(r"\rightarrow", "→").replace(r"\implies", "⇒")
    s = s.replace(r"\le", "≤").replace(r"\ge", "≥").replace(r"\in", "∈")
    s = s.replace(r"\dots", "...").replace(r"\;", " ").replace(r"\,", " ")
    s = re.sub(r"\\text\{([^}]*)\}", r"\1", s)
    s = re.sub(r"\\max", "max", s)
    s = re.sub(r"\\round", "round", s)
    s = re.sub(r"\\sum_\{([^}]*)\}\^\{([^}]*)\}", r"Σ(\1..\2)", s)
    s = re.sub(r"\\sum_\{([^}]*)\}", r"Σ(\1)", s)
    s = re.sub(r"\\sum", "Σ", s)
    s = re.sub(r"\\left\(", "(", s).replace(r"\right)", ")")
    s = re.sub(r"\\frac\{([^}]*)\}\{([^}]*)\}", r"(\1) / (\2)", s)
    s = s.replace("{", "").replace("}", "")
    return s.strip()


def inline_format(text: str) -> str:
    text = re.sub(r"\$([^$]+)\$", lambda m: clean_latex_expr(m.group(1)), text)
    escaped = html.escape(text, quote=False)
    escaped = re.sub(r"`([^`]+)`", r"<code>\1</code>", escaped)
    escaped = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", escaped)
    escaped = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", escaped)
    escaped = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r'<a href="\2">\1</a>', escaped)
    escaped = escaped.replace("&lt;br&gt;", "<br/>").replace("&lt;br/&gt;", "<br/>")
    return escaped


def md_to_html(md_text: str) -> str:
    lines = md_text.splitlines()
    out: list[str] = []
    in_code = False
    in_comment = False
    code_buf: list[str] = []
    table_buf: list[str] = []
    list_tag: str | None = None

    def flush_list() -> None:
        nonlocal list_tag
        if list_tag:
            out.append(f"</{list_tag}>")
            list_tag = None

    def flush_table() -> None:
        if not table_buf:
            return
        rows = [
            [cell.strip() for cell in row.strip().strip("|").split("|")]
            for row in table_buf
        ]
        table_buf.clear()
        if len(rows) < 2:
            return
        out.append("<table><thead><tr>")
        for cell in rows[0]:
            out.append(f"<th>{inline_format(cell)}</th>")
        out.append("</tr></thead><tbody>")
        for r in rows[2:]:
            out.append("<tr>")
            for cell in r:
                out.append(f"<td>{inline_format(cell)}</td>")
            out.append("</tr>")
        out.append("</tbody></table>")

    for raw in lines:
        line = raw.rstrip("\r")
        stripped = line.strip()

        if in_comment:
            if "-->" in stripped:
                in_comment = False
            continue
        if stripped.startswith("<!--"):
            if "-->" not in stripped[4:]:
                in_comment = True
            continue

        if stripped.startswith("```"):
            flush_list()
            flush_table()
            if in_code:
                out.append("<pre><code>" + html.escape("\n".join(code_buf)) + "</code></pre>")
                code_buf.clear()
                in_code = False
            else:
                in_code = True
            continue

        if in_code:
            code_buf.append(line)
            continue

        if stripped.startswith("|") and "|" in stripped[1:]:
            flush_list()
            table_buf.append(line)
            continue
        flush_table()

        if not stripped:
            flush_list()
            continue

        if stripped == "---":
            flush_list()
            out.append("<hr/>")
            continue

        if m := re.match(r"^(#{1,4})\s+(.*)$", stripped):
            flush_list()
            lvl = len(m.group(1))
            slug = heading_slug(m.group(2))
            out.append(f'<h{lvl} id="{html.escape(slug, quote=True)}">{inline_format(m.group(2))}</h{lvl}>')
            continue

        if m := re.match(r"^>\s?(.*)$", stripped):
            flush_list()
            out.append(f"<blockquote><p>{inline_format(m.group(1))}</p></blockquote>")
            continue

        if m := re.match(r"^\s*[-*]\s+(.*)$", line):
            if list_tag != "ul":
                flush_list()
                list_tag = "ul"
                out.append("<ul>")
            out.append(f"<li>{inline_format(m.group(1))}</li>")
            continue

        if m := re.match(r"^\s*\d+\.\s+(.*)$", line):
            if list_tag != "ol":
                flush_list()
                list_tag = "ol"
                out.append("<ol>")
            out.append(f"<li>{inline_format(m.group(1))}</li>")
            continue

        flush_list()
        if stripped.startswith("$$") and stripped.endswith("$$"):
            expr = clean_latex_expr(stripped.strip("$"))
            out.append(f'<p class="formula"><code>{html.escape(expr)}</code></p>')
        else:
            out.append(f"<p>{inline_format(stripped)}</p>")

    flush_table()
    flush_list()
    body = "\n".join(out)
    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8"/>
<title>SRS IEEE 830 / MSRS - TOMUGO</title>
<style>
  @page {{ size: A4; margin: 2.5cm 2.5cm 2.5cm 2.5cm; }}
  body {{
    font-family: "Times New Roman", "Liberation Serif", serif;
    font-size: 12pt;
    line-height: 1.5;
    color: #111111;
  }}
  h1 {{ font-size: 16pt; margin-top: 18pt; page-break-after: avoid; }}
  h2 {{ font-size: 14pt; margin-top: 16pt; border-bottom: 1px solid #888; padding-bottom: 3pt; page-break-after: avoid; }}
  h3 {{ font-size: 12.5pt; margin-top: 12pt; page-break-after: avoid; }}
  h4 {{ font-size: 12pt; margin-top: 10pt; font-weight: bold; page-break-after: avoid; }}
  p, li {{ text-align: justify; margin: 4pt 0; }}
  blockquote {{ border-left: 3pt solid #777; padding-left: 10pt; margin: 8pt 0; color: #333; font-style: italic; }}
  table {{ width: 100%; border-collapse: collapse; margin: 8pt 0; font-size: 10.5pt; line-height: 1.35; }}
  th, td {{ border: 1px solid #444; padding: 4pt 6pt; vertical-align: top; text-align: left; }}
  th {{ background-color: #efefef; font-weight: bold; }}
  code {{ font-family: "Courier New", monospace; font-size: 10pt; background-color: #f6f6f6; padding: 1pt 3pt; }}
  pre {{ background-color: #f6f6f6; border: 1px solid #ccc; padding: 8pt; font-size: 9pt; line-height: 1.25; white-space: pre-wrap; }}
  .formula {{ text-align: center; margin: 6pt 0; }}
</style>
</head>
<body>
{body}
</body>
</html>
"""


def main() -> None:
    root = pathlib.Path(__file__).resolve().parent.parent
    srs_md = root / "docs" / "architecture" / "srs.md"
    out_dir = srs_md.parent
    html_content = md_to_html(srs_md.read_text(encoding="utf-8"))

    with tempfile.TemporaryDirectory() as tmp:
        tmp_dir = pathlib.Path(tmp)
        html_file = tmp_dir / "TOMUGO-SRS-IEEE830.html"
        html_file.write_text(html_content, encoding="utf-8")

        subprocess.run(
            ["libreoffice", "--headless", "--convert-to", "pdf", "--outdir", str(out_dir), str(html_file)],
            check=True,
        )
        subprocess.run(
            ["libreoffice", "--headless", "--convert-to", "odt", "--outdir", str(tmp_dir), str(html_file)],
            check=True,
        )
        odt_file = tmp_dir / "TOMUGO-SRS-IEEE830.odt"
        subprocess.run(
            ["libreoffice", "--headless", "--convert-to", "docx", "--outdir", str(out_dir), str(odt_file)],
            check=True,
        )

    pdf_out = out_dir / "TOMUGO-SRS-IEEE830.pdf"
    docx_out = out_dir / "TOMUGO-SRS-IEEE830.docx"
    print(f"Generated {pdf_out} ({pdf_out.stat().st_size} bytes)")
    print(f"Generated {docx_out} ({docx_out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
