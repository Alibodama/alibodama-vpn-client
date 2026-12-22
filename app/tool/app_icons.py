"""Builds every Alam icon from the geometric route-A artwork.

The source is ``assets/brand/alam.png``, a transparent geometric mark.  The Android launcher, adaptive and
themed icons, the TV banner, the desktop application icons, the tray icons,
the core's web icon, and the documentation artwork are all derived from that
one image.  Tray states keep their meaning with a small status dot instead of
the source project's separate symbol.

Run from ``app/`` (needs Pillow):

    python tool/app_icons.py
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

HERE = Path(__file__).resolve().parent
APP = HERE.parent
ROOT = APP.parent
CORE = ROOT / "core"
RES = APP / "android/app/src/main/res"
SOURCE = APP / "assets/brand/alam.png"

DENSITY = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
WINDOWS_SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
MACOS_SIZES = [16, 32, 64, 128, 256, 512, 1024]
TRAY_SIZES = [16, 20, 24, 32, 48, 64]
WHITE = (255, 255, 255, 255)
TRANSPARENT = (255, 255, 255, 0)

# The artwork's own red, used only for generated backgrounds around it.
BRAND_DARK = (14, 32, 40)
BRAND_DEEP = (7, 14, 22)
BRAND_NIGHT = (11, 20, 27)
BRAND_MIST = (225, 244, 242)

ADAPTIVE = '''<?xml version="1.0" encoding="utf-8"?>
<!-- Alam's launcher icon: the geometric mark over midnight. The
     monochrome layer is its silhouette for themed icons.
     Made by tool/app_icons.py. -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
'''


def source() -> Image.Image:
    return Image.open(SOURCE).convert("RGBA")


def rounded(image: Image.Image, radius_share: float = 0.22) -> Image.Image:
    """The image clipped to a rounded square, on transparency."""
    image = image.convert("RGBA")
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, image.width - 1, image.height - 1],
        radius=round(min(image.size) * radius_share),
        fill=255,
    )
    out = Image.new("RGBA", image.size, TRANSPARENT)
    out.paste(image, (0, 0), mask)
    return out


def fitted(image: Image.Image, size: int, share: float = 1.0,
           radius_share: float = 0.0) -> Image.Image:
    """[image] centered on a transparent square, occupying [share] of it."""
    art = image
    if radius_share:
        art = rounded(art, radius_share)
    w = max(1, round(size * share))
    art = art.resize((w, w), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), TRANSPARENT)
    out.alpha_composite(art, ((size - w) // 2, (size - w) // 2))
    return out


def silhouette(image: Image.Image, size: int, share: float = 1.0) -> Image.Image:
    """The source's alpha as a white silhouette for Android theme icons."""
    alpha = image.getchannel("A")
    mask = Image.new("RGBA", image.size, (255, 255, 255, 0))
    mask.putalpha(alpha)
    return fitted(mask, size, share)


def tile(art: Image.Image, size: int, radius_share: float = 0.20) -> Image.Image:
    """The mark centered on an opaque midnight rounded square."""
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size - 1, size - 1],
        radius=round(size * radius_share), fill=255)
    face = Image.new("RGBA", (size, size), BRAND_NIGHT + (255,))
    out.paste(face, (0, 0), mask)
    out.alpha_composite(fitted(art, size, 0.76))
    return out


def android(art: Image.Image) -> None:
    for dpi, scale in DENSITY.items():
        folder = RES / f"mipmap-{dpi}"
        folder.mkdir(parents=True, exist_ok=True)
        px = round(108 * scale)
        Image.new("RGBA", (px, px), BRAND_NIGHT + (255,)).save(
            folder / "ic_launcher_background.png", optimize=True)
        fitted(art, px, 0.74).save(
            folder / "ic_launcher_foreground.png", optimize=True)
        tile(art, round(48 * scale)).save(
            folder / "ic_launcher.png", optimize=True)
    folder = RES / "mipmap-anydpi-v26"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "ic_launcher.xml").write_text(ADAPTIVE, encoding="utf-8", newline="\n")

    # Android 13+ themed icon and the small white status/Quick Settings icon.
    (RES / "drawable").mkdir(parents=True, exist_ok=True)
    silhouette(art, 432, 0.90).save(
        RES / "drawable/alibodma_monochrome.png", optimize=True)
    silhouette(art, 96, 1.0).save(
        RES / "drawable/alibodma_stat.png", optimize=True)
    fitted(art, 288, 0.86, 0.16).save(
        RES / "drawable/alibodma_launch.png", optimize=True)


def font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    name = "Inter-Bold.ttf" if bold else "Inter-Regular.ttf"
    return ImageFont.truetype(str(APP / "assets/fonts/Inter" / name), size)


def tv_banner(art: Image.Image) -> None:
    w, h = 320, 180
    out = Image.new("RGBA", (w, h))
    for y in range(h):
        t = y / (h - 1)
        out.paste(tuple(round(a + (b - a) * t) for a, b in
                        zip(BRAND_DARK, BRAND_DEEP)) + (255,),
                  (0, y, w, y + 1))
    logo = tile(art, 104)
    out.alpha_composite(logo, (22, (h - 104) // 2))
    draw = ImageDraw.Draw(out)
    title = font(30)
    subtitle = font(13, False)
    draw.text((144, 58), "ALAM", font=title, fill=WHITE)
    draw.text((146, 101), "Private network, reimagined.", font=subtitle,
              fill=BRAND_MIST)
    folder = RES / "drawable-xhdpi"
    folder.mkdir(parents=True, exist_ok=True)
    out.convert("RGB").save(folder / "banner.png", optimize=True)


def macos_icon(art: Image.Image) -> Image.Image:
    size, body = 1024, 824
    off = (size - body) // 2
    mask = Image.new("L", (body, body), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, body - 1, body - 1], radius=round(body * 0.225), fill=255)
    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    shadow.paste((60, 0, 0, 100), (off, off + 14), mask)
    out = shadow.filter(ImageFilter.GaussianBlur(16))
    face = Image.new("RGBA", (body, body), BRAND_NIGHT + (255,))
    art_layer = fitted(art, body, 0.76)
    face.alpha_composite(art_layer)
    out.paste(face, (off, off), mask)
    return out


def macos(art: Image.Image) -> None:
    folder = APP / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    folder.mkdir(parents=True, exist_ok=True)
    big = macos_icon(art)
    for n in MACOS_SIZES:
        big.resize((n, n), Image.LANCZOS).save(
            folder / f"app_icon_{n}.png", optimize=True)


def write_ico(path: Path, art: Image.Image) -> None:
    images = []
    for n in WINDOWS_SIZES:
        im = art.resize((n, n), Image.LANCZOS)
        if n <= 48:
            alpha = im.getchannel("A")
            rgb = im.convert("RGB").filter(
                ImageFilter.UnsharpMask(radius=0.7, percent=115, threshold=0))
            rgb = ImageEnhance.Contrast(rgb).enhance(1.04)
            im = rgb.convert("RGBA")
            im.putalpha(alpha)
        images.append(im)
    path.parent.mkdir(parents=True, exist_ok=True)
    images[-1].save(path, format="ICO",
                    sizes=[(n, n) for n in WINDOWS_SIZES],
                    append_images=images[:-1])


def windows(art: Image.Image) -> None:
    write_ico(APP / "windows/runner/resources/app_icon.ico", art)


def core(art: Image.Image) -> None:
    desktop = CORE / "internal/desktop"
    write_ico(desktop / "appicon.ico", art)
    fitted(art, 192, 1.0, 0.18).save(
        CORE / "internal/service/web/icon.png", optimize=True)


def app_logo(art: Image.Image) -> None:
    tile(art, 1024).save(APP / "assets/logo.png", optimize=True)


def tray_icon(art: Image.Image, dot=None, grey: bool = False,
              busy: int = 0) -> Image.Image:
    """The supplied artwork as a small tile, with a state indicator."""
    n = 320
    tile = fitted(art, n, 0.88)
    if grey:
        alpha = tile.getchannel("A")
        tile = ImageOps.grayscale(tile.convert("RGB")).convert("RGBA")
        tile.putalpha(alpha)
        tile = ImageEnhance.Brightness(tile).enhance(0.82)
    out = Image.new("RGBA", (n, n), TRANSPARENT)
    out.alpha_composite(tile)
    d = ImageDraw.Draw(out)
    if busy:
        # Four visible positions around the lower right corner.
        positions = [(250, 250), (220, 268), (250, 286), (280, 268)]
        x, y = positions[(busy - 1) % 4]
        r = 32
        d.ellipse([x - r - 8, y - r - 8, x + r + 8, y + r + 8],
                  fill=(255, 255, 255, 255))
        d.ellipse([x - r, y - r, x + r, y + r], fill=(226, 154, 24, 255))
    elif dot:
        x = y = 254
        r = 38
        d.ellipse([x - r - 9, y - r - 9, x + r + 9, y + r + 9],
                  fill=(255, 255, 255, 255))
        d.ellipse([x - r, y - r, x + r, y + r], fill=dot + (255,))
    return out.resize((80, 80), Image.LANCZOS)


def save_ico(path: Path, big: Image.Image) -> None:
    images = [big.resize((n, n), Image.LANCZOS) for n in TRAY_SIZES]
    path.parent.mkdir(parents=True, exist_ok=True)
    images[-1].save(path, format="ICO",
                    sizes=[(n, n) for n in TRAY_SIZES],
                    append_images=images[:-1])


def tray(art: Image.Image) -> None:
    good = (34, 160, 107)
    bad = (226, 40, 80)
    app = APP / "assets/tray"
    app.mkdir(parents=True, exist_ok=True)
    for old in app.iterdir():
        if old.is_file():
            old.unlink()
    icons = {
        "off": tray_icon(art, grey=True),
        "on": tray_icon(art, dot=good),
        "idle": tray_icon(art, dot=good),
        "error": tray_icon(art, dot=bad),
    }
    for frame in range(1, 5):
        icons[f"busy{frame}"] = tray_icon(art, busy=frame)
    for name, big in icons.items():
        save_ico(app / f"{name}.ico", big)
        big.resize((64, 64), Image.LANCZOS).save(
            app / f"{name}.png", optimize=True)

    folder = CORE / "internal/desktop/tray"
    folder.mkdir(parents=True, exist_ok=True)
    states = {
        "running": tray_icon(art, dot=good),
        "set": tray_icon(art, dot=(70, 130, 220)),
        "running-asleep": tray_icon(art, dot=(120, 150, 140)),
        "set-asleep": tray_icon(art, dot=(130, 150, 180)),
        "waiting": tray_icon(art, busy=1),
        "error": tray_icon(art, dot=bad),
        "off": tray_icon(art, grey=True),
    }
    for name, big in states.items():
        save_ico(folder / f"{name}.ico", big)
        big.resize((32, 32), Image.LANCZOS).save(
            folder / f"{name}.png", optimize=True)


def docs(art: Image.Image) -> None:
    images = ROOT / "docs/images"
    images.mkdir(parents=True, exist_ok=True)
    tile(art, 256).save(images / "logo.png", optimize=True)

    # The old screenshots showed the source application's UI.  The docs now
    # carry neutral Alibodma cards made from the supplied artwork; replace
    # them with real captures when a new release is built.
    sizes = {
        "main.webp": (1472, 920),
        "phone_01.webp": (540, 1075),
        "phone_02.webp": (540, 1075),
        "phone_03.webp": (540, 1075),
        "web.webp": (1340, 595),
    }
    folder = ROOT / "docs/screenshots"
    folder.mkdir(parents=True, exist_ok=True)
    for name, (w, h) in sizes.items():
        out = Image.new("RGBA", (w, h))
        for y in range(h):
            t = y / max(1, h - 1)
            out.paste(tuple(round(a + (b - a) * t) for a, b in
                            zip(BRAND_DARK, BRAND_DEEP)) + (255,),
                      (0, y, w, y + 1))
        side = min(w, h)
        logo = tile(art, round(side * 0.42))
        out.alpha_composite(logo, ((w - logo.width) // 2,
                                   round(h * 0.20)))
        draw = ImageDraw.Draw(out)
        title_size = max(28, round(side * 0.07))
        title = font(title_size)
        text = "ALAM"
        box = draw.textbbox((0, 0), text, font=title)
        draw.text(((w - (box[2] - box[0])) / 2,
                   round(h * 0.20) + logo.height + round(side * 0.06)),
                  text, font=title, fill=WHITE)
        out.convert("RGB").save(folder / name, "WEBP", quality=90, method=6)


def main() -> None:
    art = source()
    android(art)
    tv_banner(art)
    macos(art)
    windows(tile(art, 1024))
    core(tile(art, 1024))
    app_logo(art)
    tray(art)
    docs(art)


if __name__ == "__main__":
    main()
