import sys, pypdfium2 as pdfium
from reportlab.pdfgen import canvas
from reportlab.lib.units import mm
from reportlab.lib.utils import ImageReader
src, out = sys.argv[1], sys.argv[2]
DPI = 300
pdf = pdfium.PdfDocument(src); pg = pdf[0]
W_pt, H_pt = pg.get_size(); W, H = W_pt/72*25.4, H_pt/72*25.4          # mm (400 x 400)
img = pg.render(scale=DPI/72).to_pil().convert("RGB")
pxmm = img.width / W
COLS, ROWS, OV = 3, 2, 10.0                                            # 3 x 2 sheets, 10 mm glue flap
cw, rh = W/COLS, H/ROWS
A4w, A4h = 210, 297
c = canvas.Canvas(out, pagesize=(A4w*mm, A4h*mm))
c.setTitle("Archery target 40 cm - 6 A4 sheets")
for r in range(ROWS):
    for k in range(COLS):
        name = "ABCDEFG"[r] + str(k+1)
        x0, y0 = k*cw, r*rh
        x1 = min(x0 + cw + (OV if k < COLS-1 else 0), W)
        y1 = min(y0 + rh + (OV if r < ROWS-1 else 0), H)
        tile = img.crop((round(x0*pxmm), round(y0*pxmm), round(x1*pxmm), round(y1*pxmm)))
        tw, th = x1-x0, y1-y0
        ox = (A4w - (cw+OV))/2; oy_top = 42                             # same spot on every sheet
        px, py = ox, A4h - oy_top - th                                  # bottom-left of image (mm)
        c.drawImage(ImageReader(tile), px*mm, py*mm, tw*mm, th*mm)
        c.setLineWidth(0.3); c.setStrokeGray(0.35)
        c.rect(px*mm, py*mm, tw*mm, th*mm)                              # image outline = cut line
        # glue flaps: dashed line where the neighbour's edge goes, light hatch label
        c.setDash(3, 2); c.setStrokeColorRGB(0.85, 0.1, 0.1); c.setLineWidth(0.6)
        c.setFont("Helvetica", 7); c.setFillColorRGB(0.85, 0.1, 0.1)
        if k < COLS-1:
            xb = px + cw
            c.line(xb*mm, py*mm, xb*mm, (py+th)*mm)
            c.saveState(); c.translate((xb+OV/2+1.2)*mm, (py+th/2)*mm); c.rotate(90)
            c.drawCentredString(0, 0, f"GLUE: sheet {name[0]}{k+2} goes over here"); c.restoreState()
        if r < ROWS-1:
            yb = py + th - rh
            c.line(px*mm, yb*mm, (px+tw)*mm, yb*mm)
            c.drawCentredString((px+cw/2)*mm, (yb-OV/2-1.2)*mm, f"GLUE: sheet {'ABCDEFG'[r+1]}{k+1} goes over here")
        c.setDash()
        # header
        c.setFillGray(0); c.setFont("Helvetica-Bold", 22); c.drawString(15*mm, (A4h-20)*mm, f"Sheet {name}")
        c.setFont("Helvetica", 9)
        c.drawString(15*mm, (A4h-27)*mm, "Archery target, 40 cm diameter. Print at 100 % / Actual size (NOT 'Fit to page').")
        c.drawString(15*mm, (A4h-32)*mm, "Cut along the grey edge of the picture on the sides with no red glue line.")
        # layout map
        mx, my, s = 160, A4h-34, 9
        c.setFont("Helvetica", 7)
        for rr in range(ROWS):
            for kk in range(COLS):
                me = (rr, kk) == (r, k)
                c.setFillColorRGB(*((0.1, 0.45, 0.9) if me else (0.92, 0.92, 0.92))); c.setStrokeGray(0.4); c.setLineWidth(0.4)
                c.rect((mx+kk*s)*mm, (my-rr*s*1.5)*mm, s*mm, s*1.5*mm, fill=1)
                c.setFillGray(1 if me else 0.3)
                c.drawCentredString((mx+kk*s+s/2)*mm, (my-rr*s*1.5+s*0.6)*mm, "ABCDEFG"[rr]+str(kk+1))
        # 100 mm scale check
        bx, by = 15, 18
        c.setStrokeGray(0); c.setLineWidth(0.8); c.line(bx*mm, by*mm, (bx+100)*mm, by*mm)
        for t in range(0, 101, 10):
            c.line((bx+t)*mm, by*mm, (bx+t)*mm, (by+(3 if t % 50 else 5))*mm)
        c.setFont("Helvetica", 8); c.setFillGray(0)
        c.drawString(bx*mm, (by-5)*mm, "Check with a ruler: this line must be exactly 100 mm. If not, the printer scaled the page.")
        c.showPage()
c.save()
print(W, H, cw, rh, img.size)
