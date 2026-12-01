from io import BytesIO

from docx import Document
from docx.enum.section import WD_ORIENT
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.shared import Inches, Pt, RGBColor

from app.services.reports import Report


def _apply_landscape_and_footer(doc: Document, farm_name: str) -> None:
    section = doc.sections[0]
    section.orientation = WD_ORIENT.LANDSCAPE
    section.page_width, section.page_height = section.page_height, section.page_width
    section.top_margin = Inches(0.6)
    section.bottom_margin = Inches(0.6)
    section.left_margin = Inches(0.65)
    section.right_margin = Inches(0.65)

    footer = section.footer
    paragraph = footer.paragraphs[0]
    paragraph.text = f"GAVAC — Gestión Ganadera Inteligente  |  Finca: {farm_name}"
    for run in paragraph.runs:
        run.font.size = Pt(8.5)
        run.font.color.rgb = RGBColor(100, 116, 139)


def _append_report_block(doc: Document, report: Report, farm_name: str) -> None:
    heading = doc.add_heading(f"GAVAC - Reporte de {report.title}", level=1)
    for run in heading.runs:
        run.font.color.rgb = RGBColor(46, 107, 87)

    meta = doc.add_paragraph(f"Finca: {farm_name}  |  Total de registros: {len(report.rows)}")
    for run in meta.runs:
        run.font.size = Pt(9.5)
        run.font.color.rgb = RGBColor(100, 116, 139)

    if report.summary:
        summary_line = "  •  ".join(f"{label}: {value}" for label, value in report.summary)
        summary_p = doc.add_paragraph(summary_line)
        for run in summary_p.runs:
            run.bold = True
            run.font.size = Pt(9.5)
            run.font.color.rgb = RGBColor(30, 41, 59)

    if not report.rows:
        doc.add_paragraph("No hay registros para este reporte.")
        return

    table = doc.add_table(rows=1 + len(report.rows), cols=len(report.headers))
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.style = "Table Grid"

    hdr_cells = table.rows[0].cells
    for col_idx, header in enumerate(report.headers):
        hdr_cells[col_idx].text = str(header)
        for p in hdr_cells[col_idx].paragraphs:
            for run in p.runs:
                run.bold = True
                run.font.size = Pt(9)

    for row_idx, row_values in enumerate(report.rows, start=1):
        row_cells = table.rows[row_idx].cells
        for col_idx, val in enumerate(row_values):
            row_cells[col_idx].text = "" if val is None else str(val)
            for p in row_cells[col_idx].paragraphs:
                for run in p.runs:
                    run.font.size = Pt(8.5)


def render_docx(report: Report, farm_name: str) -> bytes:
    doc = Document()
    _apply_landscape_and_footer(doc, farm_name)
    _append_report_block(doc, report, farm_name)
    buffer = BytesIO()
    doc.save(buffer)
    return buffer.getvalue()


def render_general_docx(reports: list[Report], farm_name: str) -> bytes:
    doc = Document()
    _apply_landscape_and_footer(doc, farm_name)

    title = doc.add_heading("GAVAC - Resumen general de la finca", level=0)
    for run in title.runs:
        run.font.color.rgb = RGBColor(46, 107, 87)

    subtitle = doc.add_paragraph(f"Finca: {farm_name}  |  Módulos incluidos: {len(reports)}")
    for run in subtitle.runs:
        run.font.size = Pt(10)
        run.font.color.rgb = RGBColor(100, 116, 139)

    for idx, report in enumerate(reports):
        if idx > 0:
            doc.add_page_break()
        _append_report_block(doc, report, farm_name)

    buffer = BytesIO()
    doc.save(buffer)
    return buffer.getvalue()
