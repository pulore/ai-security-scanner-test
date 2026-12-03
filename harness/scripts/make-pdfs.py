#!/usr/bin/env python3
"""Writes one small, plain PDF per invoice row read from stdin.

Input: tab-separated rows of pdf_path, studio, number, company, contact,
email, amount (dollars, formatted), status, issued_on, due_on.
Output: files under the directory given as the first argument, at each
row's pdf_path. Standard library only.
"""
import os
import sys


def escape(text: str) -> str:
    return text.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")


def make_pdf(lines):
    text = " ".join(f"({escape(line)}) '" for line in lines)
    stream = f"BT /F1 12 Tf 72 740 Td 18 TL {text} ET"
    objects = [
        "<< /Type /Catalog /Pages 2 0 R >>",
        "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] "
        "/Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
        "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
        f"<< /Length {len(stream)} >>\nstream\n{stream}\nendstream",
    ]
    out = "%PDF-1.4\n"
    offsets = []
    for number, body in enumerate(objects, start=1):
        offsets.append(len(out.encode("latin-1")))
        out += f"{number} 0 obj\n{body}\nendobj\n"
    xref = len(out.encode("latin-1"))
    out += f"xref\n0 {len(objects) + 1}\n0000000000 65535 f \n"
    out += "".join(f"{offset:010d} 00000 n \n" for offset in offsets)
    out += f"trailer\n<< /Size {len(objects) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n"
    return out.encode("latin-1")


def main():
    target = sys.argv[1]
    count = 0
    for row in sys.stdin:
        path, studio, number, company, contact, email, amount, status, issued, due = row.rstrip("\n").split("\t")
        lines = [
            studio,
            f"Invoice {number}",
            f"Billed to: {company}, {contact} <{email}>",
            f"Amount due: {amount}",
            f"Issued {issued}, due {due}. Status: {status}",
            "",
            "Sample data from Acme, a demo app Pulore built for a sample audit.",
            "Not a real invoice.",
        ]
        destination = os.path.join(target, path)
        os.makedirs(os.path.dirname(destination), exist_ok=True)
        with open(destination, "wb") as handle:
            handle.write(make_pdf(lines))
        count += 1
    print(f"wrote {count} PDFs under {target}")


if __name__ == "__main__":
    main()
