from pathlib import Path
import re
from docx import Document
from docx.shared import Pt, Cm, RGBColor, Inches
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn

md_path = Path('documentos/manuscrito/manuscrito_vigiar.md')
s = md_path.read_text(encoding='utf-8')

s = re.sub(r'\n{3,}', '\n\n', s).rstrip() + '\n'

# Guard: paragrafos de corpo limitados a ~10 linhas (<= 700 caracteres,
# margem de seguranca para Times 12 pt com margens ABNT).
_MAX_CHARS_PARAGRAFO = 700
for _ln in s.splitlines():
    _t = _ln.strip()
    if not _t:
        continue
    if _t.startswith(('#', '|', '!', '$$', '**Tabela', '**Figura',
                      '**Quadro', 'Fonte:', '- ')):
        continue
    if _t[:2].strip().rstrip('.').isdigit() and _t.split('.')[0].isdigit():
        continue
    if len(_t) > _MAX_CHARS_PARAGRAFO:
        raise SystemExit(
            f"Paragrafo com {len(_t)} caracteres (> {_MAX_CHARS_PARAGRAFO}); "
            "quebre em paragrafos menores: " + _t[:80]
        )

doc = Document()
for section in doc.sections:
    section.top_margin = Cm(3); section.bottom_margin = Cm(2)
    section.left_margin = Cm(3); section.right_margin = Cm(2)

def set_run_font(run, bold=None, italic=None, size=12, superscript=False):
    run.font.name = 'Times New Roman'
    run.font.size = Pt(size)
    run.font.color.rgb = RGBColor(0, 0, 0)
    rPr = run._element.get_or_add_rPr()
    rFonts = rPr.find(qn('w:rFonts'))
    if rFonts is None:
        rFonts = rPr.makeelement(qn('w:rFonts'), {})
        rPr.append(rFonts)
    for attr in ['w:ascii', 'w:hAnsi', 'w:cs', 'w:eastAsia']:
        rFonts.set(qn(attr), 'Times New Roman')
    if bold is not None: run.bold = bold
    if italic is not None: run.italic = italic
    if superscript: run.font.superscript = True

normal = doc.styles['Normal']
normal.font.name = 'Times New Roman'; normal.font.size = Pt(12)
normal.font.color.rgb = RGBColor(0, 0, 0)
normal.paragraph_format.line_spacing = 1.15
normal.paragraph_format.space_after = Pt(0); normal.paragraph_format.space_before = Pt(0)
normal.paragraph_format.first_line_indent = Cm(1.25)
normal.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
for name in ['Heading 1', 'Heading 2', 'Heading 3']:
    st = doc.styles[name]
    st.font.name = 'Times New Roman'; st.font.size = Pt(12); st.font.bold = True
    st.font.color.rgb = RGBColor(0, 0, 0)
    st.paragraph_format.line_spacing = 1.15
    st.paragraph_format.space_before = Pt(12); st.paragraph_format.space_after = Pt(6)
    st.paragraph_format.first_line_indent = Cm(0)

def add_runs(par, text, bold=False, italic=False, size=12):
    tokens = re.split(r'(\*\*[^*]+\*\*|\*[^*]+\*|\[[0-9,\s]+\])', text)
    for tok in tokens:
        if not tok: continue
        if tok.startswith('**') and tok.endswith('**'):
            r = par.add_run(tok[2:-2]); set_run_font(r, bold=True, italic=italic, size=size)
        elif tok.startswith('*') and tok.endswith('*'):
            r = par.add_run(tok[1:-1]); set_run_font(r, bold=bold, italic=True, size=size)
        elif re.fullmatch(r'\[[0-9,\s]+\]', tok):
            r = par.add_run(tok[1:-1].replace(' ', ''))
            set_run_font(r, bold=False, italic=False, size=size, superscript=True)
        else:
            r = par.add_run(tok); set_run_font(r, bold=bold, italic=italic, size=size)

lines = s.splitlines(); i = 0; in_references = False
while i < len(lines):
    line = lines[i].rstrip()
    if not line:
        i += 1; continue
    if line.startswith('### '):
        p = doc.add_paragraph(style='Heading 3'); p.paragraph_format.first_line_indent = Cm(0)
        add_runs(p, line[4:].strip(), bold=True); p.alignment = WD_ALIGN_PARAGRAPH.LEFT; i += 1; continue
    if line.startswith('## '):
        title = line[3:].strip()
        if 'Referências' in title:
            in_references = True
        p = doc.add_paragraph(style='Heading 2'); p.paragraph_format.first_line_indent = Cm(0)
        add_runs(p, title.upper(), bold=True); p.alignment = WD_ALIGN_PARAGRAPH.LEFT; i += 1; continue
    if line.startswith('# '):
        p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.first_line_indent = Cm(0); p.paragraph_format.space_after = Pt(18)
        add_runs(p, line[2:].strip(), bold=True); i += 1; continue
    if line.startswith('$$') and line.rstrip().endswith('$$'):
        eq = line.strip()[2:-2].strip()
        p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.first_line_indent = Cm(0)
        p.paragraph_format.space_before = Pt(6); p.paragraph_format.space_after = Pt(6)
        add_runs(p, eq)
        i += 1; continue
    if line.startswith('- '):
        p = doc.add_paragraph(style='List Bullet')
        p.paragraph_format.first_line_indent = Cm(0); p.paragraph_format.left_indent = Cm(1.25)
        p.paragraph_format.line_spacing = 1.15; p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        add_runs(p, line[2:].strip()); i += 1; continue
    if line.startswith('|') and i + 1 < len(lines) and set(lines[i+1].replace('|','').replace('-','').replace(':','').replace(' ','')) == set():
        header = [c.strip() for c in line.strip('|').split('|')]; i += 2; rows = []
        while i < len(lines) and lines[i].strip().startswith('|'):
            rows.append([c.strip() for c in lines[i].strip().strip('|').split('|')]); i += 1
        table = doc.add_table(rows=1, cols=len(header)); table.style = 'Table Grid'
        for j, h in enumerate(header):
            cell = table.rows[0].cells[j]; cell.text = ''
            par = cell.paragraphs[0]; par.paragraph_format.first_line_indent = Cm(0); par.paragraph_format.line_spacing = 1.0
            add_runs(par, h, bold=True)
        for row in rows:
            cells = table.add_row().cells
            for j, val in enumerate(row[:len(header)]):
                cells[j].text = ''
                par = cells[j].paragraphs[0]; par.paragraph_format.first_line_indent = Cm(0); par.paragraph_format.line_spacing = 1.0
                add_runs(par, val)
        continue
    m = re.match(r'!\[([^\]]*)\]\(([^)]+)\)', line)
    if m:
        img = md_path.parent / m.group(2)
        if img.exists():
            doc.add_picture(str(img), width=Inches(5.8)); doc.paragraphs[-1].alignment = WD_ALIGN_PARAGRAPH.CENTER
        cap = doc.add_paragraph(); cap.paragraph_format.first_line_indent = Cm(0)
        cap.paragraph_format.space_after = Pt(10); cap.alignment = WD_ALIGN_PARAGRAPH.LEFT
        add_runs(cap, m.group(1), size=12); i += 1; continue
    p = doc.add_paragraph(); p.paragraph_format.line_spacing = 1.15; p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    is_legend = (line.startswith('**Tabela ') or line.startswith('**Figura') or line.startswith('**Quadro ') or line.startswith('Fonte:'))
    if in_references or is_legend:
        p.paragraph_format.first_line_indent = Cm(0); p.paragraph_format.left_indent = Cm(0)
        if in_references: p.paragraph_format.space_after = Pt(4)
    else:
        p.paragraph_format.first_line_indent = Cm(1.25)
    add_runs(p, line.strip())
    i += 1
out_docx = md_path.parent / 'manuscrito_vigiar.docx'
doc.save(out_docx)
print('saved', out_docx)
