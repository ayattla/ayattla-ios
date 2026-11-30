#!/usr/bin/env python3
"""App Store screenshots: right-aligned Arabic caption, the real screen as a card that
bleeds off the bottom, and a hard accent slab behind it. Output size = input size.
usage: compose.py <brand> <raw_dir> <out_dir>"""
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageStat

F = "/home/claude/muyassir-android/app/src/main/res/font/plex_{}.ttf"
BRANDS = {
    "ayattla": dict(bg=(246, 242, 233), ink=(16, 45, 39), accent=(66, 126, 69), slab=(66, 126, 69)),
    "muyassir": dict(bg=(243, 244, 251), ink=(20, 26, 46), accent=(51, 70, 211), slab=(51, 70, 211)),
}
CAPS = {
    "ayattla": [
        ("home", "آيات تتلى", "القرآن والأذكار ومواقيت الصلاة في مكان واحد"),
        ("reader-playing", "اسمع وتابع كلمة بكلمة", "تظليل الكلمة مع التلاوة وتكرار الآية"),
        ("card", "بطاقة آية جاهزة للمشاركة", "خطوط وخلفيات عربية أنيقة"),
        ("clip", "مقطع تلاوة لحالتك", "تظليل الكلمات لواتساب والستوري"),
        ("azkar-session", "أذكارك بلمسة", "الصباح والمساء مع العداد"),
        ("khatma", "تابع ختمتك وحفظك", "خطة يومية ومراجعة"),
        ("prayer", "مواقيت الصلاة والقبلة", "حسب موقعك بدون تسجيل"),
        ("tools", "كل أدوات الموقع على جوالك", "تعمل بدون إنترنت بعد التحميل"),
    ],
    "muyassir": [
        ("home", "ميسر", "أدواتك اليومية في شاشة وحدة"),
        ("study", "كل ما يحتاجه الطالب", "جدول وواجبات ومعدل ومراجعة"),
        ("quiz_maker", "اختبار لطلابك في دقائق", "شاركه برابط أو رمز QR"),
        ("attendance", "كشف الحضور للمعلم", "سجل الحضور والغياب بلمسة"),
        ("files", "ملفاتك كلها هنا", "PDF وWord والصور مجانا"),
        ("pdf_merge", "ادمج ملفات PDF", "على جوالك بدون رفع لأي خادم"),
        ("img_convert", "حول صيغ الصور", "وغير المقاس واضغط الحجم"),
        ("ocr", "استخرج النص من الصورة", "انسخه وعدله بسهولة"),
    ],
}


def splash(src):
    st = ImageStat.Stat(Image.open(src).convert('L').resize((200, 400)))
    return st.stddev[0] < 22 or (st.mean[0] < 90 and st.stddev[0] < 45)


def font(w, s):
    return ImageFont.truetype(F.format(w), s)


def rtl_text(d, right, y, text, f, fill):
    w = d.textlength(text, font=f, direction="rtl")
    d.text((right - w, y), text, font=f, fill=fill, direction="rtl")


def fit(d, text, weight, size, maxw):
    while size > 20:
        f = font(weight, size)
        if d.textlength(text, font=f, direction="rtl") <= maxw:
            return f
        size -= 4
    return font(weight, size)


def compose(brand, src, title, sub, out):
    b = BRANDS[brand]
    shot = Image.open(src).convert("RGB")
    W, H = shot.size
    ipad = W / H > 0.6
    c = Image.new("RGB", (W, H), b["bg"])
    d = ImageDraw.Draw(c)
    m = int(W * 0.08)
    right = W - m
    top = int(H * (0.065 if ipad else 0.075))
    ft = fit(d, title, "bold", int(W * (0.058 if ipad else 0.084)), W - 2 * m)
    rtl_text(d, right, top, title, ft, b["ink"])
    ty = top + int(ft.size * 1.45)
    fs = fit(d, sub, "medium", int(W * (0.03 if ipad else 0.043)), W - 2 * m)
    rtl_text(d, right, ty, sub, fs, b["accent"])
    # the real screen, scaled, bleeding off the bottom
    y0 = ty + int(fs.size * 2.2)
    sw = int(W * (0.74 if ipad else 0.80))
    sw = max(sw, int((H - y0) * W / H * 1.04))
    sh = int(H * sw / W)
    x0 = (W - sw) // 2
    r = int(sw * 0.07)
    off = int(W * 0.022)
    d.rounded_rectangle([x0 + off, y0 + off, x0 + sw + off, H + r], r, fill=b["slab"])
    bez = int(W * 0.012)
    d.rounded_rectangle([x0 - bez, y0 - bez, x0 + sw + bez, H + r], r + bez, fill=b["ink"])
    scr = shot.resize((sw, sh), Image.LANCZOS)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw, sh + r], r, fill=255)
    c.paste(scr, (x0, y0), mask)
    c.save(out, optimize=True)


if __name__ == "__main__":
    brand, raw, out = sys.argv[1:4]
    os.makedirs(out, exist_ok=True)
    n = 0
    for dev in ("iphone", "ipad"):
        i = 0
        for key, t, s in CAPS[brand]:
            src = os.path.join(raw, f"{dev}-{key}.png")
            if os.path.exists(src) and not splash(src):
                i += 1
                compose(brand, src, t, s, os.path.join(out, f"{dev}-{i:02d}-{key}.png"))
                n += 1
    print("made", n)
