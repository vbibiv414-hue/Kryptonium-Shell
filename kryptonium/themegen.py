# Kryptonium themegen - sinh palette kiểu Material You từ wallpaper (hoặc 1 màu hex) rồi render template ra file cho từng app.
# Không cần matugen. Cú pháp template tương thích matugen: {{colors.primary.default.hex}}
import sys, os, re, json, math, zlib, struct, subprocess, tempfile, shutil, warnings, glob
warnings.simplefilter('ignore')

NL = chr(10)

# ============================== ảnh -> màu nguồn ==============================

def png_rows(path):
    d = open(path, 'rb').read()
    if d[:8] != bytes([137, 80, 78, 71, 13, 10, 26, 10]):
        return None
    pos, idat, plte = 8, [], None
    w = h = bd = ct = il = 0
    while pos + 8 <= len(d):
        ln, typ = struct.unpack('>I4s', d[pos:pos + 8])
        body = d[pos + 8:pos + 8 + ln]
        pos += 12 + ln
        if typ == b'IHDR':
            w, h, bd, ct, _, _, il = struct.unpack('>IIBBBBB', body)
        elif typ == b'PLTE':
            plte = body
        elif typ == b'IDAT':
            idat.append(body)
        elif typ == b'IEND':
            break
    if il != 0 or w == 0:
        return None
    ch = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}.get(ct)
    if ch is None or bd not in (8, 16) or (ct == 3 and bd != 8):
        return None
    bpp = ch * (bd // 8)
    stride = w * bpp
    raw = zlib.decompress(b''.join(idat))
    rows = []
    prev = bytearray(stride)
    p = 0
    for y in range(h):
        f = raw[p]
        line = bytearray(raw[p + 1:p + 1 + stride])
        p += 1 + stride
        if f == 1:
            for i in range(bpp, stride):
                line[i] = (line[i] + line[i - bpp]) & 255
        elif f == 2:
            for i in range(stride):
                line[i] = (line[i] + prev[i]) & 255
        elif f == 3:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                line[i] = (line[i] + ((a + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(stride):
                a = line[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                pa = abs(b - c)
                pb = abs(a - c)
                pc = abs(a + b - 2 * c)
                if pa <= pb and pa <= pc:
                    pr = a
                elif pb <= pc:
                    pr = b
                else:
                    pr = c
                line[i] = (line[i] + pr) & 255
        rows.append(line)
        prev = line
    return w, h, bd, ct, bpp, plte, rows

def samples_png(path):
    img = png_rows(path)
    if not img:
        return None
    w, h, bd, ct, bpp, plte, rows = img
    sx, sy = max(1, w // 64), max(1, h // 40)
    st = 2 if bd == 16 else 1
    out = []
    total = 0
    for y in range(0, h, sy):
        r = rows[y]
        for x in range(0, w, sx):
            o = x * bpp
            A = 255
            if ct == 0:
                R = G = B = r[o]
            elif ct == 4:
                R = G = B = r[o]
                A = r[o + st]
            elif ct == 2:
                R, G, B = r[o], r[o + st], r[o + 2 * st]
            elif ct == 6:
                R, G, B, A = r[o], r[o + st], r[o + 2 * st], r[o + 3 * st]
            else:
                k = r[o] * 3
                R, G, B = plte[k], plte[k + 1], plte[k + 2]
            total += 1
            if A >= 128:
                out.append((R, G, B))
    return out, total

def samples_pil(path):
    from PIL import Image
    im = Image.open(path).convert('RGBA')
    im.thumbnail((128, 128))
    raw = im.tobytes()
    out = [(raw[i], raw[i + 1], raw[i + 2]) for i in range(0, len(raw), 4) if raw[i + 3] >= 128]
    return out, len(raw) // 4

def samples_any(path):
    # 1) Pillow nếu có (đọc được mọi định dạng)  2) tự đọc PNG  3) nhờ ImageMagick / ffmpeg đổi sang PNG rồi đọc
    try:
        return samples_pil(path)
    except Exception:
        pass
    try:
        res = samples_png(path)
        if res:
            return res
    except Exception:
        pass
    tmp = tempfile.mkdtemp()
    try:
        out = os.path.join(tmp, 'w.png')
        for cmd in (['magick', path, '-alpha', 'off', '-resize', '512x512>', out],
                    ['convert', path, '-alpha', 'off', '-resize', '512x512>', out],
                    ['ffmpeg', '-loglevel', 'error', '-y', '-i', path, '-vf', 'scale=512:-2', '-pix_fmt', 'rgb24', out]):
            if shutil.which(cmd[0]):
                try:
                    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
                    res = samples_png(out)
                    if res:
                        return res
                except Exception:
                    pass
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    return None

# ============================== màu: sRGB <-> CIE Lab (tone = L*) ==============================

WHITE = (0.95047, 1.0, 1.08883)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def delin(c):
    c = 0.0 if c < 0 else (1.0 if c > 1 else c)
    return 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055

def rgb_to_lab(r, g, b):
    r, g, b = lin(r), lin(g), lin(b)
    x = 0.4124564 * r + 0.3575761 * g + 0.1804375 * b
    y = 0.2126729 * r + 0.7151522 * g + 0.0721750 * b
    z = 0.0193339 * r + 0.1191920 * g + 0.9503041 * b

    def f(t):
        return t ** (1 / 3) if t > 216 / 24389 else (24389 / 27 * t + 16) / 116
    fx, fy, fz = f(x / WHITE[0]), f(y / WHITE[1]), f(z / WHITE[2])
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)

def lab_to_lin(L, a, b):
    fy = (L + 16) / 116
    fx, fz = fy + a / 500, fy - b / 200

    def finv(t):
        return t ** 3 if t ** 3 > 216 / 24389 else (116 * t - 16) / (24389 / 27)
    x, y, z = finv(fx) * WHITE[0], (L / (24389 / 27) if L <= 8 else fy ** 3) * WHITE[1], finv(fz) * WHITE[2]
    r = 3.2404542 * x - 1.5371385 * y - 0.4985314 * z
    g = -0.9692660 * x + 1.8760108 * y + 0.0415560 * z
    bl = 0.0556434 * x - 0.2040259 * y + 1.0572252 * z
    return r, g, bl

def lch_to_rgb(L, C, h):
    # giảm chroma dần cho tới khi màu nằm trong gamut sRGB (giữ nguyên tone và hue)
    if L <= 0.5:
        return (0, 0, 0)
    if L >= 99.5:
        return (255, 255, 255)
    hr = math.radians(h)
    lo, hi = 0.0, C
    def inside(c):
        r, g, b = lab_to_lin(L, c * math.cos(hr), c * math.sin(hr))
        return min(r, g, b) >= -0.0005 and max(r, g, b) <= 1.0005
    if inside(C):
        lo = C
    else:
        for _ in range(24):
            mid = (lo + hi) / 2
            if inside(mid):
                lo = mid
            else:
                hi = mid
    r, g, b = lab_to_lin(L, lo * math.cos(hr), lo * math.sin(hr))
    return tuple(int(round(delin(v) * 255)) for v in (r, g, b))

def hexs(rgb):
    return '#%02x%02x%02x' % rgb

def pick_source(samples):
    # chia ô 4 bit/kênh, điểm = số pixel x (0.25 + độ rực) -> ưu tiên màu chiếm nhiều nhưng không bỏ qua màu rực
    buckets = {}
    for R, G, B in samples:
        acc = buckets.setdefault((R >> 4, G >> 4, B >> 4), [0, 0, 0, 0])
        acc[0] += 1
        acc[1] += R
        acc[2] += G
        acc[3] += B
    best, best_score = None, -1.0
    for n, sr, sg, sb in buckets.values():
        R, G, B = sr // n, sg // n, sb // n
        L, a, b = rgb_to_lab(R, G, B)
        chroma = math.hypot(a, b)
        score = n * (0.25 + chroma / 100.0)
        if L < 8 or L > 97:
            score *= 0.2
        if score > best_score:
            best, best_score = (R, G, B), score
    return best

# ============================== palette Material You (xấp xỉ, dựng trên CIE LCh) ==============================

def scheme_params(name, hue, chroma):
    # (hue, chroma) cho 5 palette: primary, secondary, tertiary, neutral, neutral variant
    n = name.replace('scheme-', '').replace('_', '-')
    if n == 'content':
        return ((hue, chroma), (hue, max(chroma - 32, chroma * 0.5)), (hue + 60, max(chroma - 16, chroma * 0.6)),
                (hue, chroma / 8), (hue, chroma / 8 + 4))
    if n == 'fidelity':
        return ((hue, chroma), (hue, max(chroma - 32, chroma * 0.5)), (hue + 180, chroma * 0.8),
                (hue, chroma / 8), (hue, chroma / 8 + 4))
    if n == 'vibrant':
        return ((hue, 100), (hue + 18, 24), (hue + 35, 32), (hue, 10), (hue, 12))
    if n == 'expressive':
        return ((hue + 240, 40), (hue + 45, 24), (hue + 120, 32), (hue + 15, 8), (hue + 15, 12))
    if n == 'neutral':
        return ((hue, 12), (hue, 8), (hue + 60, 16), (hue, 2), (hue, 2))
    if n == 'monochrome':
        return ((hue, 0), (hue, 0), (hue, 0), (hue, 0), (hue, 0))
    if n == 'rainbow':
        return ((hue, 48), (hue, 16), (hue + 60, 24), (hue, 0), (hue, 0))
    if n == 'fruit-salad':
        return ((hue - 50, 48), (hue - 50, 36), (hue, 36), (hue, 10), (hue, 16))
    return ((hue, 36), (hue, 16), (hue + 60, 24), (hue, 6), (hue, 8))   # tonal-spot (mặc định)

# role -> (palette, tone khi dark, tone khi light)
ROLES = {
    'primary': ('p', 80, 40), 'on_primary': ('p', 20, 100), 'primary_container': ('p', 30, 90), 'on_primary_container': ('p', 90, 10),
    'primary_fixed': ('p', 90, 90), 'primary_fixed_dim': ('p', 80, 80), 'on_primary_fixed': ('p', 10, 10), 'on_primary_fixed_variant': ('p', 30, 30),
    'secondary': ('s', 80, 40), 'on_secondary': ('s', 20, 100), 'secondary_container': ('s', 30, 90), 'on_secondary_container': ('s', 90, 10),
    'secondary_fixed': ('s', 90, 90), 'secondary_fixed_dim': ('s', 80, 80), 'on_secondary_fixed': ('s', 10, 10), 'on_secondary_fixed_variant': ('s', 30, 30),
    'tertiary': ('t', 80, 40), 'on_tertiary': ('t', 20, 100), 'tertiary_container': ('t', 30, 90), 'on_tertiary_container': ('t', 90, 10),
    'tertiary_fixed': ('t', 90, 90), 'tertiary_fixed_dim': ('t', 80, 80), 'on_tertiary_fixed': ('t', 10, 10), 'on_tertiary_fixed_variant': ('t', 30, 30),
    'error': ('e', 80, 40), 'on_error': ('e', 20, 100), 'error_container': ('e', 30, 90), 'on_error_container': ('e', 80, 10),
    'background': ('n', 6, 98), 'on_background': ('n', 90, 10),
    'surface': ('n', 6, 98), 'on_surface': ('n', 90, 10), 'surface_variant': ('v', 30, 90), 'on_surface_variant': ('v', 80, 30),
    'surface_dim': ('n', 6, 87), 'surface_bright': ('n', 24, 98), 'surface_tint': ('p', 80, 40),
    'surface_container_lowest': ('n', 4, 100), 'surface_container_low': ('n', 10, 96), 'surface_container': ('n', 12, 94),
    'surface_container_high': ('n', 17, 92), 'surface_container_highest': ('n', 22, 90),
    'outline': ('v', 60, 50), 'outline_variant': ('v', 30, 80),
    'inverse_surface': ('n', 90, 20), 'inverse_on_surface': ('n', 20, 95), 'inverse_primary': ('p', 40, 80),
    'shadow': ('n', 0, 0), 'scrim': ('n', 0, 0),
}

def build_colors(src_rgb, scheme, mode):
    L, a, b = rgb_to_lab(*src_rgb)
    chroma = math.hypot(a, b)
    hue = math.degrees(math.atan2(b, a)) % 360
    if chroma < 6:                      # ảnh gần như xám: không có hue -> lấy xanh dương làm gốc
        hue, chroma = 265.0, 6.0
    (ph, pc), (sh, sc), (th, tc), (nh, nc), (vh, vc) = scheme_params(scheme, hue, chroma)
    pal = {'p': (ph, pc), 's': (sh, sc), 't': (th, tc), 'e': (25.0, 84.0), 'n': (nh, nc), 'v': (vh, vc)}
    colors = {}
    for role, (p, td, tl) in ROLES.items():
        h, c = pal[p]
        dark = hexs(lch_to_rgb(td, c, h % 360))
        light = hexs(lch_to_rgb(tl, c, h % 360))
        colors[role] = {'dark': dark, 'light': light, 'default': dark if mode == 'dark' else light}
    return colors

# ============================== render template ==============================

def fmt_color(hexcol, f):
    r, g, b = int(hexcol[1:3], 16), int(hexcol[3:5], 16), int(hexcol[5:7], 16)
    if f == 'hex':
        return hexcol
    if f == 'hex_stripped':
        return hexcol[1:]
    if f == 'rgb':
        return 'rgb(%d, %d, %d)' % (r, g, b)
    if f == 'rgba':
        return 'rgba(%d, %d, %d, 1.0)' % (r, g, b)
    if f == 'red':
        return str(r)
    if f == 'green':
        return str(g)
    if f == 'blue':
        return str(b)
    return None

def render(text, colors, warn):
    out, i = [], 0
    while True:
        j = text.find('{{', i)
        if j < 0:
            out.append(text[i:])
            break
        k = text.find('}}', j)
        if k < 0:
            out.append(text[i:])
            break
        out.append(text[i:j])
        token = text[j + 2:k].strip()
        parts = token.split('.')
        val = None
        if len(parts) == 4 and parts[0] == 'colors' and parts[1] in colors and parts[2] in ('default', 'dark', 'light'):
            val = fmt_color(colors[parts[1]][parts[2]], parts[3])
        if val is None:
            warn.append(token)
            out.append(text[j:k + 2])
        else:
            out.append(val)
        i = k + 2
    return ''.join(out)

# ============================== catalog app (tự phát hiện app đã cài) ==============================
APPS = []

FIXED = {'black': '#45475a', 'red': '#f38ba8', 'green': '#a6e3a1', 'yellow': '#f9e2af', 'orange': '#fab387',
         'white': '#bac2de', 'bblack': '#585b70', 'bwhite': '#a6adc8'}
# 16 màu ANSI: red/green/yellow cố định cho dễ đọc, blue/magenta/cyan lấy theo theme
ANSI = ['#45475a', '#f38ba8', '#a6e3a1', '#f9e2af', 'primary', 'tertiary', 'secondary', '#bac2de',
        '#585b70', '#f38ba8', '#a6e3a1', '#f9e2af', 'primary', 'tertiary', 'secondary', '#a6adc8']
ANSI_NAMES = ['black', 'red', 'green', 'yellow', 'blue', 'magenta', 'cyan', 'white']

def tok(role, f='hex'):
    return '{{colors.%s.default.%s}}' % (role, f)

def hx(spec, stripped=False):
    # spec: tên role Material ('primary') hoặc màu cố định ('#f38ba8')
    if spec.startswith('#'):
        return spec[1:] if stripped else spec
    return tok(spec, 'hex_stripped' if stripped else 'hex')

def rgbcsv(spec):
    if spec.startswith('#'):
        return '%d,%d,%d' % (int(spec[1:3], 16), int(spec[3:5], 16), int(spec[5:7], 16))
    return '%s,%s,%s' % (tok(spec, 'red'), tok(spec, 'green'), tok(spec, 'blue'))

def T(*lines):
    return NL.join(lines) + NL

def add(id, name, cat, out, tpl, hook='', hint='', bins=(), dirs=(), globs=(), inc=None, extra=()):
    APPS.append({'id': id, 'name': name, 'category': cat, 'out': out, 'tpl': tpl, 'hook': hook, 'hint': hint,
                 'bins': list(bins), 'dirs': list(dirs), 'globs': list(globs), 'inc': inc, 'extra': list(extra)})

HEAD = '# Kryptonium - generated by themegen, do not edit'

# Màu sống cho MỌI terminal đang mở (kiểu pywal / Noctalia): ghi chuỗi OSC 4/10/11/12 vào các pty của mình,
# terminal nào hiểu thì đổi màu ngay, kể cả chữ đã in ra bằng màu ANSI (vd fastfetch). Không cần đóng mở lại.
add('livepty', 'All open terminals (live)', 'terminal', '', '',
    hint='Recolors every terminal you already have open, instantly (no restart). Works with kitty, foot, alacritty, ghostty, wezterm...',
    bins=['sh'])

# ---------------- terminals ----------------
add('kitty', 'Kitty', 'terminal', '.config/kitty/kryptonium-colors.conf', T(
    HEAD,
    'foreground              ' + hx('on_surface'), 'background              ' + hx('surface'),
    'selection_foreground    ' + hx('on_primary_container'), 'selection_background    ' + hx('primary_container'),
    'cursor                  ' + hx('primary'), 'cursor_text_color       ' + hx('on_primary'),
    'url_color               ' + hx('tertiary'),
    'transparent_background_colors ' + hx(ANSI[0]),
    'active_border_color     ' + hx('primary'), 'inactive_border_color   ' + hx('outline_variant'),
    'active_tab_foreground   ' + hx('on_primary'), 'active_tab_background   ' + hx('primary'),
    'inactive_tab_foreground ' + hx('on_surface_variant'), 'inactive_tab_background ' + hx('surface_container'),
    'tab_bar_background      ' + hx('surface_container_lowest'),
    *['color%-2d %s' % (i, hx(ANSI[i])) for i in range(16)]),
    hook='pkill -USR1 kitty || true', hint='# ~/.config/kitty/kitty.conf (Kryptonium adds this line for you)' + NL + 'include kryptonium-colors.conf',
    inc=('.config/kitty/kitty.conf', 'include kryptonium-colors.conf', '#', True),
    bins=['kitty'], dirs=['.config/kitty'])

add('alacritty', 'Alacritty', 'terminal', '.config/alacritty/kryptonium-colors.toml', T(
    HEAD, '[colors.primary]', 'background = "%s"' % hx('surface'), 'foreground = "%s"' % hx('on_surface'), '',
    '[colors.cursor]', 'text = "%s"' % hx('on_primary'), 'cursor = "%s"' % hx('primary'), '',
    '[colors.selection]', 'text = "%s"' % hx('on_primary_container'), 'background = "%s"' % hx('primary_container'), '',
    '[colors.normal]', *['%s = "%s"' % (ANSI_NAMES[i], hx(ANSI[i])) for i in range(8)], '',
    '[colors.bright]', *['%s = "%s"' % (ANSI_NAMES[i], hx(ANSI[i + 8])) for i in range(8)]),
    hint='# ~/.config/alacritty/alacritty.toml' + NL + '[general]' + NL + 'import = ["~/.config/alacritty/kryptonium-colors.toml"]',
    bins=['alacritty'], dirs=['.config/alacritty'])

add('foot', 'Foot', 'terminal', '.config/foot/kryptonium-colors.ini', T(
    HEAD, '[colors]', 'alpha-mode=all', 'background=' + hx('surface', True), 'foreground=' + hx('on_surface', True),
    'selection-foreground=' + hx('on_primary_container', True), 'selection-background=' + hx('primary_container', True),
    *['regular%d=%s' % (i, hx(ANSI[i], True)) for i in range(8)], *['bright%d=%s' % (i, hx(ANSI[i + 8], True)) for i in range(8)]),
    hint='# ~/.config/foot/foot.ini' + NL + 'include=~/.config/foot/kryptonium-colors.ini',
    bins=['foot', 'footclient'], dirs=['.config/foot'])

add('ghostty', 'Ghostty', 'terminal', '.config/ghostty/kryptonium-colors', T(
    HEAD, 'background = ' + hx('surface'), 'foreground = ' + hx('on_surface'), 'background-opacity-cells = true',
    'cursor-color = ' + hx('primary'), 'cursor-text = ' + hx('on_primary'),
    'selection-background = ' + hx('primary_container'), 'selection-foreground = ' + hx('on_primary_container'),
    *['palette = %d=%s' % (i, hx(ANSI[i])) for i in range(16)]),
    hint='# ~/.config/ghostty/config' + NL + 'config-file = kryptonium-colors', bins=['ghostty'], dirs=['.config/ghostty'])

add('wezterm', 'WezTerm', 'terminal', '.config/wezterm/colors/kryptonium.toml', T(
    HEAD, '[colors]', 'foreground = "%s"' % hx('on_surface'), 'background = "%s"' % hx('surface'),
    'cursor_bg = "%s"' % hx('primary'), 'cursor_fg = "%s"' % hx('on_primary'), 'cursor_border = "%s"' % hx('primary'),
    'selection_fg = "%s"' % hx('on_primary_container'), 'selection_bg = "%s"' % hx('primary_container'),
    'scrollbar_thumb = "%s"' % hx('outline_variant'), 'split = "%s"' % hx('outline_variant'),
    'ansi = [' + ', '.join('"%s"' % hx(c) for c in ANSI[:8]) + ']',
    'brights = [' + ', '.join('"%s"' % hx(c) for c in ANSI[8:]) + ']', '',
    '[colors.tab_bar]', 'background = "%s"' % hx('surface_container_lowest'), '',
    '[colors.tab_bar.active_tab]', 'bg_color = "%s"' % hx('primary'), 'fg_color = "%s"' % hx('on_primary'), '',
    '[colors.tab_bar.inactive_tab]', 'bg_color = "%s"' % hx('surface_container'), 'fg_color = "%s"' % hx('on_surface_variant'), '',
    '[metadata]', 'name = "Kryptonium"'),
    hint='-- ~/.config/wezterm/wezterm.lua' + NL + "config.color_scheme_dirs = { wezterm.config_dir .. '/colors' }" + NL + "config.color_scheme = 'Kryptonium'",
    bins=['wezterm'], dirs=['.config/wezterm'])

def konsole():
    L = [HEAD.replace('# ', '; ')]
    def sec(name, spec):
        L.extend(['[%s]' % name, 'Color=' + rgbcsv(spec), ''])
    sec('Background', 'surface'); sec('BackgroundIntense', 'surface_container')
    sec('Foreground', 'on_surface'); sec('ForegroundIntense', 'on_surface')
    for i in range(8):
        sec('Color%d' % i, ANSI[i]); sec('Color%dIntense' % i, ANSI[i + 8])
    L.extend(['[General]', 'Description=Kryptonium', 'Opacity=1'])
    return T(*L)
add('konsole', 'Konsole', 'terminal', '.local/share/konsole/Kryptonium.colorscheme', konsole(),
    hint='Konsole > Settings > Edit Current Profile > Appearance > pick "Kryptonium"', bins=['konsole'])

# ---------------- editors / cli ----------------
add('btop', 'Btop', 'misc', '.config/btop/themes/kryptonium.theme', T(
    HEAD,
    *['theme[%s]="%s"' % (k, tok(r)) for k, r in [
        ('main_bg', 'surface'), ('main_fg', 'on_surface'), ('title', 'on_surface'), ('hi_fg', 'primary'),
        ('selected_bg', 'primary_container'), ('selected_fg', 'on_primary_container'), ('inactive_fg', 'outline'),
        ('graph_text', 'on_surface_variant'), ('meter_bg', 'surface_container_high'), ('proc_misc', 'tertiary'),
        ('cpu_box', 'primary'), ('mem_box', 'secondary'), ('net_box', 'tertiary'), ('proc_box', 'primary'), ('div_line', 'outline_variant')]],
    *['theme[%s_%s]="%s"' % (p, s, tok(r)) for p, trio in [
        ('temp', ('secondary', 'tertiary', 'error')), ('cpu', ('primary', 'tertiary', 'error')),
        ('free', ('secondary', 'primary', 'tertiary')), ('cached', ('secondary', 'primary', 'tertiary')),
        ('available', ('secondary', 'primary', 'tertiary')), ('used', ('primary', 'tertiary', 'error')),
        ('download', ('secondary', 'primary', 'tertiary')), ('upload', ('secondary', 'primary', 'tertiary')),
        ('process', ('secondary', 'primary', 'tertiary'))] for s, r in zip(('start', 'mid', 'end'), trio)]),
    hint='# ~/.config/btop/btop.conf' + NL + 'color_theme = "kryptonium"', bins=['btop'], dirs=['.config/btop'])

add('helix', 'Helix', 'editor', '.config/helix/themes/kryptonium.toml', T(
    HEAD,
    '"ui.background" = { bg = "bg" }', '"ui.text" = "fg"', '"ui.text.focus" = { fg = "primary" }',
    '"ui.cursor" = { fg = "on_primary", bg = "primary" }', '"ui.cursor.primary" = { fg = "on_primary", bg = "primary" }',
    '"ui.selection" = { bg = "sel" }', '"ui.linenr" = { fg = "dim" }', '"ui.linenr.selected" = { fg = "primary" }',
    '"ui.cursorline.primary" = { bg = "bg2" }', '"ui.statusline" = { fg = "fg", bg = "bg2" }',
    '"ui.statusline.inactive" = { fg = "dim", bg = "bg2" }', '"ui.popup" = { bg = "bg3" }',
    '"ui.menu" = { fg = "fg", bg = "bg3" }', '"ui.menu.selected" = { fg = "on_sel", bg = "sel" }',
    '"ui.help" = { fg = "fg", bg = "bg3" }', '"ui.window" = { fg = "line" }',
    '"ui.virtual.whitespace" = { fg = "line" }', '"ui.virtual.ruler" = { bg = "bg2" }',
    '"comment" = { fg = "dim", modifiers = ["italic"] }', '"keyword" = "primary"', '"type" = "secondary"',
    '"constant" = "tertiary"', '"constant.numeric" = "tertiary"', '"string" = "green"', '"function" = "primary"',
    '"variable" = "fg"', '"operator" = "fg2"', '"punctuation" = "fg2"', '"namespace" = "secondary"',
    '"special" = "tertiary"', '"label" = "primary"', '"tag" = "primary"', '"attribute" = "tertiary"',
    '"constructor" = "secondary"', '"markup.heading" = { fg = "primary", modifiers = ["bold"] }',
    '"markup.bold" = { modifiers = ["bold"] }', '"markup.italic" = { modifiers = ["italic"] }',
    '"markup.link.url" = { fg = "tertiary", modifiers = ["underlined"] }',
    '"diff.plus" = "green"', '"diff.minus" = "error"', '"diff.delta" = "yellow"',
    '"error" = "error"', '"warning" = "yellow"', '"info" = "secondary"', '"hint" = "tertiary"',
    '"diagnostic.error" = { underline = { color = "error", style = "curl" } }',
    '"diagnostic.warning" = { underline = { color = "yellow", style = "curl" } }', '',
    '[palette]',
    'bg = "%s"' % hx('surface'), 'bg2 = "%s"' % hx('surface_container'), 'bg3 = "%s"' % hx('surface_container_high'),
    'fg = "%s"' % hx('on_surface'), 'fg2 = "%s"' % hx('on_surface_variant'), 'dim = "%s"' % hx('outline'),
    'line = "%s"' % hx('outline_variant'), 'sel = "%s"' % hx('primary_container'), 'on_sel = "%s"' % hx('on_primary_container'),
    'primary = "%s"' % hx('primary'), 'on_primary = "%s"' % hx('on_primary'), 'secondary = "%s"' % hx('secondary'),
    'tertiary = "%s"' % hx('tertiary'), 'error = "%s"' % hx('error'),
    'green = "%s"' % FIXED['green'], 'yellow = "%s"' % FIXED['yellow']),
    hint='# ~/.config/helix/config.toml' + NL + 'theme = "kryptonium"', bins=['hx', 'helix'], dirs=['.config/helix'])

add('neovim', 'Neovim', 'editor', '.config/nvim/lua/kryptonium.lua', T(
    '-- Kryptonium - generated by themegen, do not edit', 'return {',
    *['  base%02X = "%s",' % (i, hx(c)) for i, c in enumerate([
        'surface', 'surface_container', 'surface_container_high', 'outline', 'on_surface_variant', 'on_surface',
        'on_surface', 'on_background', '#f38ba8', '#fab387', '#f9e2af', '#a6e3a1', 'secondary', 'primary', 'tertiary', '#f2cdcd'])],
    '}'),
    hint='-- needs the plugin RRethy/base16-nvim' + NL + "require('base16-colorscheme').setup(require('kryptonium'))",
    bins=['nvim'], dirs=['.config/nvim'])

add('cava', 'Cava', 'audio', '.config/cava/themes/kryptonium', T(
    HEAD.replace('# ', '; '), '[color]',
    "background = '%s'" % hx('surface'), "foreground = '%s'" % hx('primary'), 'gradient = 1',
    *["gradient_color_%d = '%s'" % (i + 1, hx(r)) for i, r in enumerate([
        'secondary', 'primary', 'tertiary', 'secondary_fixed_dim', 'primary_fixed_dim', 'tertiary_fixed_dim', 'primary_fixed', 'tertiary_fixed'])]),
    hint="; ~/.config/cava/config, inside [color]" + NL + "theme = 'kryptonium'" + NL + "; needs a cava version with theme support",
    bins=['cava'], dirs=['.config/cava'])

add('fzf', 'fzf', 'terminal', '.config/fzf/kryptonium.sh', T(
    HEAD,
    'export FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --color=bg:%s,bg+:%s,fg:%s,fg+:%s,hl:%s,hl+:%s,info:%s,prompt:%s,pointer:%s,marker:%s,spinner:%s,header:%s,border:%s"' % tuple(
        hx(r) for r in ['surface', 'surface_container', 'on_surface', 'on_surface', 'primary', 'primary', 'tertiary',
                        'primary', 'primary', 'tertiary', 'tertiary', 'secondary', 'outline_variant'])),
    hint='# ~/.bashrc or ~/.zshrc' + NL + 'source ~/.config/fzf/kryptonium.sh', bins=['fzf'])

add('tmux', 'tmux', 'terminal', '.config/tmux/kryptonium.conf', T(
    HEAD,
    'set -g status-style "bg=%s,fg=%s"' % (hx('surface_container'), hx('on_surface')),
    'set -g window-status-style "fg=%s"' % hx('on_surface_variant'),
    'set -g window-status-current-style "fg=%s,bold"' % hx('primary'),
    'set -g pane-border-style "fg=%s"' % hx('outline_variant'),
    'set -g pane-active-border-style "fg=%s"' % hx('primary'),
    'set -g message-style "bg=%s,fg=%s"' % (hx('primary_container'), hx('on_primary_container')),
    'set -g message-command-style "bg=%s,fg=%s"' % (hx('primary_container'), hx('on_primary_container')),
    'set -g mode-style "bg=%s,fg=%s"' % (hx('primary_container'), hx('on_primary_container'))),
    hook='tmux source-file ~/.config/tmux/kryptonium.conf >/dev/null 2>&1 || true',
    hint='# ~/.config/tmux/tmux.conf' + NL + 'source-file ~/.config/tmux/kryptonium.conf', bins=['tmux'])

add('zathura', 'Zathura', 'misc', '.config/zathura/kryptonium', T(
    HEAD.replace('# ', '" '),
    *['set %s "%s"' % (k, hx(r)) for k, r in [
        ('default-bg', 'surface'), ('default-fg', 'on_surface'), ('statusbar-bg', 'surface_container'), ('statusbar-fg', 'on_surface'),
        ('inputbar-bg', 'surface_container'), ('inputbar-fg', 'on_surface'), ('notification-bg', 'surface_container_high'),
        ('notification-fg', 'on_surface'), ('notification-error-bg', 'error_container'), ('notification-error-fg', 'on_error_container'),
        ('notification-warning-bg', 'tertiary_container'), ('notification-warning-fg', 'on_tertiary_container'),
        ('highlight-color', 'tertiary'), ('highlight-active-color', 'primary'), ('completion-bg', 'surface_container'),
        ('completion-fg', 'on_surface'), ('completion-highlight-bg', 'primary_container'), ('completion-highlight-fg', 'on_primary_container'),
        ('index-bg', 'surface'), ('index-fg', 'on_surface'), ('index-active-bg', 'primary_container'), ('index-active-fg', 'on_primary_container'),
        ('recolor-lightcolor', 'surface'), ('recolor-darkcolor', 'on_surface')]]),
    hint='" ~/.config/zathura/zathurarc' + NL + 'include kryptonium', bins=['zathura'], dirs=['.config/zathura'])

# ---------------- launcher / notifications / bar ----------------
add('rofi', 'Rofi', 'launcher', '.config/rofi/kryptonium.rasi', T(
    '/* Kryptonium - generated by themegen, do not edit */', '* {',
    *['    %s: %s;' % (k, hx(r)) for k, r in [
        ('bg', 'surface'), ('bg-alt', 'surface_container'), ('bg-sel', 'primary_container'), ('fg', 'on_surface'),
        ('fg-alt', 'on_surface_variant'), ('fg-sel', 'on_primary_container'), ('accent', 'primary'), ('urgent', 'error'), ('border', 'outline_variant')]],
    '}'),
    hint='/* ~/.config/rofi/config.rasi (or your theme) */' + NL + '@import "kryptonium"' + NL + '/* then use bg, fg, accent... as variables */',
    bins=['rofi'], dirs=['.config/rofi'])

add('fuzzel', 'Fuzzel', 'launcher', '.config/fuzzel/kryptonium.ini', T(
    HEAD, '[colors]',
    'background=' + hx('surface_container', True) + 'ee', 'text=' + hx('on_surface', True) + 'ff',
    'match=' + hx('primary', True) + 'ff', 'selection=' + hx('primary_container', True) + 'ff',
    'selection-text=' + hx('on_primary_container', True) + 'ff', 'selection-match=' + hx('primary', True) + 'ff',
    'border=' + hx('primary', True) + 'ff'),
    hint='# ~/.config/fuzzel/fuzzel.ini' + NL + 'include=~/.config/fuzzel/kryptonium.ini', bins=['fuzzel'], dirs=['.config/fuzzel'])

add('dunst', 'Dunst', 'notification', '.config/dunst/dunstrc.d/50-kryptonium.conf', T(
    HEAD, '[urgency_low]', 'background = "%s"' % hx('surface_container'), 'foreground = "%s"' % hx('on_surface'),
    'frame_color = "%s"' % hx('outline_variant'), '',
    '[urgency_normal]', 'background = "%s"' % hx('surface_container'), 'foreground = "%s"' % hx('on_surface'),
    'frame_color = "%s"' % hx('primary'), '',
    '[urgency_critical]', 'background = "%s"' % hx('error_container'), 'foreground = "%s"' % hx('on_error_container'),
    'frame_color = "%s"' % hx('error')),
    hook='dunstctl reload >/dev/null 2>&1 || true',
    hint='# nothing to add on dunst 1.9+ (it reads ~/.config/dunst/dunstrc.d/*.conf)', bins=['dunst'], dirs=['.config/dunst'])

add('mako', 'Mako', 'notification', '.config/mako/kryptonium', T(
    HEAD, 'background-color=' + hx('surface_container'), 'text-color=' + hx('on_surface'), 'border-color=' + hx('primary'),
    'progress-color=over ' + hx('primary_container'), '', '[urgency=high]', 'border-color=' + hx('error'),
    'background-color=' + hx('error_container'), 'text-color=' + hx('on_error_container')),
    hook='makoctl reload >/dev/null 2>&1 || true',
    hint='# ~/.config/mako/config (put it at the top)' + NL + 'include=~/.config/mako/kryptonium', bins=['mako'], dirs=['.config/mako'])

add('waybar', 'Waybar', 'bar', '.config/waybar/kryptonium-colors.css', T(
    '/* Kryptonium - generated by themegen, do not edit */',
    *['@define-color %s %s;' % (k.replace('_', '-'), hx(k)) for k in [
        'primary', 'on_primary', 'primary_container', 'on_primary_container', 'secondary', 'tertiary', 'error', 'on_error',
        'surface', 'on_surface', 'on_surface_variant', 'surface_container', 'surface_container_high', 'outline', 'outline_variant']]),
    hook='pkill -SIGUSR2 waybar || true',
    hint="/* ~/.config/waybar/style.css, at the top */" + NL + '@import "kryptonium-colors.css";' + NL + '/* then use @primary, @surface... */',
    bins=['waybar'], dirs=['.config/waybar'])

add('sway', 'Sway', 'compositor', '.config/sway/kryptonium-colors', T(
    HEAD,
    'client.focused          %s %s %s %s %s' % tuple(hx(r) for r in ['primary', 'primary_container', 'on_primary_container', 'primary', 'primary']),
    'client.focused_inactive %s %s %s %s %s' % tuple(hx(r) for r in ['outline_variant', 'surface_container', 'on_surface_variant', 'outline_variant', 'outline_variant']),
    'client.unfocused        %s %s %s %s %s' % tuple(hx(r) for r in ['outline_variant', 'surface', 'on_surface_variant', 'outline_variant', 'outline_variant']),
    'client.urgent           %s %s %s %s %s' % tuple(hx(r) for r in ['error', 'error_container', 'on_error_container', 'error', 'error']),
    'client.placeholder      %s %s %s %s %s' % tuple(hx(r) for r in ['outline_variant', 'surface', 'on_surface', 'outline_variant', 'outline_variant']),
    'client.background       ' + hx('surface')),
    hook='swaymsg reload >/dev/null 2>&1 || true',
    hint='# ~/.config/sway/config' + NL + 'include ~/.config/sway/kryptonium-colors', bins=['sway'], dirs=['.config/sway'])

# ---------------- toolkits ----------------
GTK_LINES = [('accent_color', 'primary'), ('accent_bg_color', 'primary'), ('accent_fg_color', 'on_primary'),
             ('destructive_color', 'error'), ('destructive_bg_color', 'error'), ('destructive_fg_color', 'on_error'),
             ('error_color', 'error'), ('error_bg_color', 'error'), ('error_fg_color', 'on_error'),
             ('window_bg_color', 'surface'), ('window_fg_color', 'on_surface'),
             ('view_bg_color', 'surface_container_low'), ('view_fg_color', 'on_surface'),
             ('headerbar_bg_color', 'surface_container'), ('headerbar_fg_color', 'on_surface'),
             ('headerbar_border_color', 'outline_variant'), ('headerbar_backdrop_color', 'surface'),
             ('card_bg_color', 'surface_container'), ('card_fg_color', 'on_surface'),
             ('dialog_bg_color', 'surface_container_high'), ('dialog_fg_color', 'on_surface'),
             ('popover_bg_color', 'surface_container_high'), ('popover_fg_color', 'on_surface'),
             ('sidebar_bg_color', 'surface_container_low'), ('sidebar_fg_color', 'on_surface'),
             ('sidebar_backdrop_color', 'surface'), ('sidebar_shade_color', 'surface_container_lowest')]
GTK = T('/* Kryptonium - generated by themegen, do not edit */', *['@define-color %s %s;' % (n, hx(r)) for n, r in GTK_LINES])
add('gtk3', 'GTK 3', 'system', '.config/gtk-3.0/kryptonium-colors.css', GTK,
    hint="/* ~/.config/gtk-3.0/gtk.css */" + NL + "@import 'kryptonium-colors.css';",
    dirs=['.config/gtk-3.0'], globs=['/usr/lib/libgtk-3.so*', '/usr/lib64/libgtk-3.so*', '/usr/lib/*/libgtk-3.so*'])
add('gtk4', 'GTK 4', 'system', '.config/gtk-4.0/kryptonium-colors.css', GTK,
    hint="/* ~/.config/gtk-4.0/gtk.css */" + NL + "@import 'kryptonium-colors.css';",
    dirs=['.config/gtk-4.0'], globs=['/usr/lib/libgtk-4.so*', '/usr/lib64/libgtk-4.so*', '/usr/lib/*/libgtk-4.so*'])

def qtct():
    # 21 vai trò QPalette theo thứ tự: WindowText Button Light Midlight Dark Mid Text BrightText ButtonText Base Window Shadow
    # Highlight HighlightedText Link LinkVisited AlternateBase NoRole ToolTipBase ToolTipText PlaceholderText
    roles = ['on_surface', 'surface_container', 'surface_container_highest', 'surface_container_high', 'surface_container_lowest',
             'outline_variant', 'on_surface', 'on_surface', 'on_surface', 'surface_container_low', 'surface', 'shadow',
             'primary', 'on_primary', 'primary', 'tertiary', 'surface_container', 'surface', 'surface_container_high',
             'on_surface', 'on_surface_variant']
    def row(rs):
        return ', '.join('#ff' + tok(r, 'hex_stripped') for r in rs)
    disabled = list(roles)
    for i in (0, 6, 8, 13):          # chữ ở trạng thái disabled mờ đi
        disabled[i] = 'outline'
    return T('[ColorScheme]', 'active_colors=' + row(roles), 'disabled_colors=' + row(disabled), 'inactive_colors=' + row(roles))
for q, nm in (('qt6ct', 'Qt 6 (qt6ct)'), ('qt5ct', 'Qt 5 (qt5ct)')):
    add(q, nm, 'system', '.config/%s/colors/kryptonium.conf' % q, qtct(),
        hint='%s > Appearance > Style: Fusion, Palette: Custom, Color scheme: kryptonium.conf (set QT_QPA_PLATFORMTHEME=%s)' % (q, q),
        bins=[q], dirs=['.config/' + q])

def kde():
    def block(name, bg, alt, fg='on_surface'):
        return ['[Colors:%s]' % name, 'BackgroundAlternate=' + rgbcsv(alt), 'BackgroundNormal=' + rgbcsv(bg),
                'DecorationFocus=' + rgbcsv('primary'), 'DecorationHover=' + rgbcsv('primary'),
                'ForegroundActive=' + rgbcsv('tertiary'), 'ForegroundInactive=' + rgbcsv('on_surface_variant'),
                'ForegroundLink=' + rgbcsv('primary'), 'ForegroundNegative=' + rgbcsv('error'),
                'ForegroundNeutral=' + rgbcsv(FIXED['yellow']), 'ForegroundNormal=' + rgbcsv(fg),
                'ForegroundPositive=' + rgbcsv(FIXED['green']), 'ForegroundVisited=' + rgbcsv('tertiary'), '']
    L = ['[ColorEffects:Disabled]', 'Color=56,56,56', 'ColorAmount=0', 'ColorEffect=0', 'ContrastAmount=0.65', 'ContrastEffect=1',
         'IntensityAmount=0.1', 'IntensityEffect=2', '',
         '[ColorEffects:Inactive]', 'ChangeSelectionColor=true', 'Color=112,111,110', 'ColorAmount=0.025', 'ColorEffect=2',
         'ContrastAmount=0.1', 'ContrastEffect=2', 'Enable=false', 'IntensityAmount=0', 'IntensityEffect=0', '']
    L += block('Button', 'surface_container', 'surface_container_high')
    L += block('Complementary', 'surface_container_lowest', 'surface_container_low')
    L += block('Header', 'surface_container', 'surface_container_high')
    L += block('Selection', 'primary', 'primary_container', 'on_primary')
    L += block('Tooltip', 'surface_container_high', 'surface_container')
    L += block('View', 'surface_container_low', 'surface_container')
    L += block('Window', 'surface', 'surface_container_low')
    L += ['[General]', 'ColorScheme=Kryptonium', 'Name=Kryptonium', 'shadeSortColumn=true', '',
          '[KDE]', 'contrast=4', '',
          '[WM]', 'activeBackground=' + rgbcsv('surface_container'), 'activeForeground=' + rgbcsv('on_surface'),
          'inactiveBackground=' + rgbcsv('surface'), 'inactiveForeground=' + rgbcsv('on_surface_variant')]
    return T(*L)
add('kde', 'KDE colors', 'system', '.local/share/color-schemes/Kryptonium.colors', kde(),
    hook='plasma-apply-colorscheme Kryptonium >/dev/null 2>&1 || true',
    hint='System Settings > Colors > Kryptonium (the hook also runs plasma-apply-colorscheme)',
    bins=['plasma-apply-colorscheme', 'systemsettings'])

# ---------------- compositors ----------------
def argb0x(role):
    # định dạng màu của mangowc: 0xRRGGBBAA
    return '0x' + tok(role, 'hex_stripped') + 'ff'

add('niri', 'Niri', 'compositor', '.config/niri/kryptonium-colors.kdl', T(
    '// Kryptonium - generated by themegen, do not edit',
    'layout {',
    '    focus-ring {', '        active-color "%s"' % hx('primary'), '        inactive-color "%s"' % hx('outline_variant'), '        urgent-color "%s"' % hx('error'), '    }',
    '    border {', '        active-color "%s"' % hx('primary'), '        inactive-color "%s"' % hx('outline_variant'), '        urgent-color "%s"' % hx('error'), '    }',
    '    tab-indicator {', '        active-color "%s"' % hx('primary'), '        inactive-color "%s"' % hx('outline_variant'), '        urgent-color "%s"' % hx('error'), '    }',
    '    insert-hint {', '        color "%s80"' % hx('primary'), '    }',
    '}'),
    hint='// ~/.config/niri/config.kdl (niri 25.11+). Kryptonium adds this line at the END for you (backup: config.kdl.kryptonium.bak)' + NL + 'include "kryptonium-colors.kdl"' + NL + '// niri reloads the config when it changes',
    inc=('.config/niri/config.kdl', 'include "kryptonium-colors.kdl"', '//', False),
    bins=['niri'], dirs=['.config/niri'])

add('mango', 'MangoWC', 'compositor', '.config/mango/kryptonium-colors.conf', T(
    '# Kryptonium - generated by themegen, do not edit',
    'root_color=' + argb0x('surface'), 'border_color=' + argb0x('outline_variant'), 'focus_color=' + argb0x('primary'),
    'urgent_color=' + argb0x('error'), 'maximized_screen_color=' + argb0x('secondary'), 'scratchpad_color=' + argb0x('tertiary'),
    'global_color=' + argb0x('tertiary'), 'overlay_color=' + argb0x('secondary')),
    hint='# ~/.config/mango/config.conf. Kryptonium adds this line at the END for you (backup: config.conf.kryptonium.bak)' + NL + 'source=~/.config/mango/kryptonium-colors.conf' + NL + '# remove your own root_color/border_color/focus_color/urgent_color lines, then reload your mango config',
    inc=('.config/mango/config.conf', 'source=~/.config/mango/kryptonium-colors.conf', '#', False),
    bins=['mango', 'mangowc'], dirs=['.config/mango'])

add('hyprland', 'Hyprland', 'compositor', '.config/hypr/kryptonium-colors.conf', T(
    '# Kryptonium - generated by themegen, do not edit',
    *['$kr_%s = rgb(%s)' % (r, hx(r, True)) for r in ['primary', 'on_primary', 'secondary', 'tertiary', 'error', 'surface', 'on_surface', 'outline_variant']],
    'general {', '    col.active_border = $kr_primary', '    col.inactive_border = $kr_outline_variant', '}',
    'group {', '    col.border_active = $kr_primary', '    col.border_inactive = $kr_outline_variant', '}'),
    hint='# hyprland.lua (Kryptonium adds this line at the END for you, backup: hyprland.lua.kryptonium.bak)' + NL + 'pcall(function() dofile(os.getenv("HOME") .. "/.config/hypr/kryptonium-colors.lua") end)' + NL + '# hyprlang users: source = ~/.config/hypr/kryptonium-colors.conf',
    bins=['Hyprland', 'hyprctl'], dirs=['.config/hypr'])

add('labwc', 'Labwc', 'compositor', '.config/labwc/themerc-override', T(
    '# Kryptonium - generated by themegen, do not edit',
    *['%s: %s' % (k, hx(r)) for k, r in [
        ('window.active.border.color', 'primary'), ('window.inactive.border.color', 'outline_variant'),
        ('window.active.title.bg.color', 'surface_container_high'), ('window.inactive.title.bg.color', 'surface_container'),
        ('window.active.label.text.color', 'on_surface'), ('window.inactive.label.text.color', 'on_surface_variant'),
        ('window.active.button.unpressed.image.color', 'on_surface'), ('window.inactive.button.unpressed.image.color', 'on_surface_variant'),
        ('menu.items.bg.color', 'surface_container'), ('menu.items.text.color', 'on_surface'),
        ('menu.items.active.bg.color', 'primary_container'), ('menu.items.active.text.color', 'on_primary_container'),
        ('menu.separator.color', 'outline_variant'),
        ('osd.bg.color', 'surface_container'), ('osd.border.color', 'primary'), ('osd.label.text.color', 'on_surface')]]),
    hook='labwc --reconfigure >/dev/null 2>&1 || true',
    hint='# nothing to add: labwc reads ~/.config/labwc/themerc-override after your theme',
    bins=['labwc'], dirs=['.config/labwc'])

add('scroll', 'Scroll', 'compositor', '.config/scroll/kryptonium-colors', T(
    HEAD,
    'client.focused          %s %s %s %s %s' % tuple(hx(r) for r in ['primary', 'primary_container', 'on_primary_container', 'primary', 'primary']),
    'client.focused_inactive %s %s %s %s %s' % tuple(hx(r) for r in ['outline_variant', 'surface_container', 'on_surface_variant', 'outline_variant', 'outline_variant']),
    'client.unfocused        %s %s %s %s %s' % tuple(hx(r) for r in ['outline_variant', 'surface', 'on_surface_variant', 'outline_variant', 'outline_variant']),
    'client.urgent           %s %s %s %s %s' % tuple(hx(r) for r in ['error', 'error_container', 'on_error_container', 'error', 'error']),
    'client.placeholder      %s %s %s %s %s' % tuple(hx(r) for r in ['outline_variant', 'surface', 'on_surface', 'outline_variant', 'outline_variant']),
    'client.background       ' + hx('surface')),
    hook='scrollmsg reload >/dev/null 2>&1 || true',
    hint='# ~/.config/scroll/config' + NL + 'include ~/.config/scroll/kryptonium-colors', bins=['scroll'], dirs=['.config/scroll'])

FISH_HEAD = '# Kryptonium - generated by themegen, do not edit'

add('cmatrix', 'cmatrix', 'misc', '.config/fish/conf.d/kryptonium-cmatrix.fish', T(
    FISH_HEAD, 'function cmatrix', '    command cmatrix -C blue $argv', 'end'),
    hint='# fish: automatic. bash/zsh, add to your rc:' + NL + "alias cmatrix='cmatrix -C blue'" + NL + '# "blue" is the theme primary color in the terminal palette',
    bins=['cmatrix'])

add('lavat', 'lavat', 'misc', '.config/fish/conf.d/kryptonium-lavat.fish', T(
    FISH_HEAD, 'function lavat', '    command lavat -c blue $argv', 'end'),
    hint='# fish: automatic. bash/zsh, add to your rc:' + NL + "alias lavat='lavat -c blue'" + NL + '# "blue" is the theme primary color in the terminal palette',
    bins=['lavat'])

add('lazygit', 'lazygit', 'misc', '.config/lazygit/kryptonium.yml', T(
    '# Kryptonium - generated by themegen, do not edit', 'gui:', '  theme:',
    *['    %s: ["%s"%s]' % (k, hx(r), ', bold' if b else '') for k, r, b in [
        ('activeBorderColor', 'primary', True), ('inactiveBorderColor', 'outline_variant', False),
        ('searchingActiveBorderColor', 'tertiary', True), ('optionsTextColor', 'secondary', False),
        ('selectedLineBgColor', 'primary_container', False), ('inactiveViewSelectedLineBgColor', 'surface_container_high', False),
        ('cherryPickedCommitFgColor', 'primary', False), ('cherryPickedCommitBgColor', 'surface_container_high', False),
        ('unstagedChangesColor', 'error', False), ('defaultFgColor', 'on_surface', False)]]),
    hint='# fish: automatic. bash/zsh, add to your rc:' + NL + 'export LG_CONFIG_FILE="$HOME/.config/lazygit/config.yml,$HOME/.config/lazygit/kryptonium.yml"',
    bins=['lazygit'], dirs=['.config/lazygit'],
    extra=[('.config/fish/conf.d/kryptonium-lazygit.fish', T(
        '# Kryptonium - generated by themegen, do not edit', 'function lazygit',
        '    set -l f $HOME/.config/lazygit/kryptonium.yml',
        '    test -f $HOME/.config/lazygit/config.yml; and set f $HOME/.config/lazygit/config.yml,$f',
        '    LG_CONFIG_FILE=$f command lazygit $argv', 'end'))])


# ============================== phát hiện app + user templates + main ==============================

def home_path(p):
    p = os.path.expanduser(p)
    return p if os.path.isabs(p) else os.path.join(os.path.expanduser('~'), p)

def is_installed(app):
    if not (app['bins'] or app['dirs'] or app['globs']):
        return True
    home = os.path.expanduser('~')
    for b in app['bins']:
        if shutil.which(b):
            return True
    for d in app['dirs']:
        if os.path.isdir(os.path.join(home, d)):
            return True
    for g in app['globs']:
        if glob.glob(g):
            return True
    return False

def user_apps():
    # template tự thêm: ~/.config/kryptonium/user-templates/*.json  (1 object hoặc 1 mảng object)
    d = os.path.expanduser('~/.config/kryptonium/user-templates')
    res = []
    if not os.path.isdir(d):
        return res
    for fn in sorted(os.listdir(d)):
        if not fn.endswith('.json'):
            continue
        try:
            j = json.load(open(os.path.join(d, fn)))
            for item in (j if isinstance(j, list) else [j]):
                tpl = item.get('tpl')
                if tpl is None and item.get('tpl_path'):
                    p = os.path.expanduser(item['tpl_path'])
                    tpl = open(p if os.path.isabs(p) else os.path.join(d, p)).read()
                if not tpl or not item.get('out'):
                    continue
                res.append({'id': item.get('id') or fn[:-5], 'name': item.get('name') or item.get('id') or fn[:-5],
                            'category': item.get('category', 'custom'), 'out': item['out'], 'tpl': tpl,
                            'hook': item.get('hook', ''), 'hint': item.get('hint', ''),
                            'bins': item.get('bins', []), 'dirs': item.get('dirs', []), 'globs': item.get('globs', []),
                            'user': True})
        except Exception as e:
            sys.stderr.write('user template %s skipped: %s' % (fn, e) + NL)
    return res

# app nào tự nối được dòng cấu hình: id -> (file, line, comment, create, mode, regex)
AUTO_INC = {
    'foot':    ('.config/foot/foot.ini', 'include=~/.config/foot/kryptonium-colors.ini', '#', True, 'prepend'),
    'ghostty': ('.config/ghostty/config', 'config-file = kryptonium-colors', '#', True, 'append'),
    'tmux':    ('.config/tmux/tmux.conf', 'source-file ~/.config/tmux/kryptonium.conf', '#', False, 'append'),
    'zathura': ('.config/zathura/zathurarc', 'include kryptonium', '#', True, 'append'),
    'fuzzel':  ('.config/fuzzel/fuzzel.ini', 'include=~/.config/fuzzel/kryptonium.ini', '#', True, 'prepend'),
    'mako':    ('.config/mako/config', 'include=~/.config/mako/kryptonium', '#', False, 'prepend'),
    'waybar':  ('.config/waybar/style.css', '@import "kryptonium-colors.css";', '', False, 'prepend'),
    'gtk3':    ('.config/gtk-3.0/gtk.css', "@import 'kryptonium-colors.css';", '', True, 'prepend'),
    'gtk4':    ('.config/gtk-4.0/gtk.css', "@import 'kryptonium-colors.css';", '', True, 'prepend'),
    'rofi':    ('.config/rofi/config.rasi', '@import "kryptonium"', '', False, 'prepend'),
    'sway':    ('.config/sway/config', 'include ~/.config/sway/kryptonium-colors', '#', False, 'append'),
    'scroll':  ('.config/scroll/config', 'include ~/.config/scroll/kryptonium-colors', '#', False, 'append'),
    'btop':    ('.config/btop/btop.conf', 'color_theme = "kryptonium"', '', False, 'key', '^color_theme *=.*$'),
    'helix':   ('.config/helix/config.toml', 'theme = "kryptonium"', '', False, 'key', '^theme *=.*$'),
    'cava':    ('.config/cava/config', '', '', True, 'ini', 'color', {'theme': "'kryptonium'"}),
    'alacritty': ('.config/alacritty/alacritty.toml', 'import = ["~/.config/alacritty/kryptonium-colors.toml"]', '#', True, 'alacritty'),
    'qt6ct':   ('.config/qt6ct/qt6ct.conf', '', '', True, 'ini', 'Appearance',
                {'custom_palette': 'true', 'color_scheme_path': '~/.config/qt6ct/colors/kryptonium.conf', 'style': 'Fusion'}),
    'qt5ct':   ('.config/qt5ct/qt5ct.conf', '', '', True, 'ini', 'Appearance',
                {'custom_palette': 'true', 'color_scheme_path': '~/.config/qt5ct/colors/kryptonium.conf', 'style': 'Fusion'}),
}

# lệnh reload để app ĐANG MỞ nhận màu mới ngay (không cần đóng mở lại). Cùng 1 lệnh chỉ chạy 1 lần mỗi đợt.
GTK_RELOAD = ("c=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null) && [ -n \"$c\" ] && "
              "{ gsettings set org.gnome.desktop.interface color-scheme default; sleep 0.2; "
              "eval gsettings set org.gnome.desktop.interface color-scheme $c; } || true")
AUTO_HOOK = {
    'btop':   'pkill -USR2 -x btop || true',
    'helix':  'pkill -USR1 -x hx || true',
    'gtk3':   GTK_RELOAD,
    'gtk4':   GTK_RELOAD,
    'qt6ct':  'touch ~/.config/qt6ct/qt6ct.conf 2>/dev/null || true',
    'qt5ct':  'touch ~/.config/qt5ct/qt5ct.conf 2>/dev/null || true',
    'cava':   'pkill -USR1 -x cava; pkill -USR2 -x cava; true',
}
for _a in APPS:
    if _a['id'] in AUTO_HOOK and not _a.get('hook'):
        _a['hook'] = AUTO_HOOK[_a['id']]
for _a in APPS:
    if _a['id'] in AUTO_INC and not _a.get('inc'):
        _a['inc'] = AUTO_INC[_a['id']]

HYPR_LUA = T(
    '-- Kryptonium - generated by themegen, do not edit',
    'hl.config({',
    '    general = {',
    '        col = {',
    '            active_border = "rgb(%s)",' % hx('primary', True),
    '            inactive_border = "rgb(%s)",' % hx('outline_variant', True),
    '        },',
    '    },',
    '})')
for _a in APPS:
    if _a['id'] == 'hyprland':
        _a['extra'] = [('.config/hypr/kryptonium-colors.lua', HYPR_LUA)]
        _a['inc'] = ('.config/hypr/hyprland.lua', 'pcall(function() dofile(os.getenv("HOME") .. "/.config/hypr/kryptonium-colors.lua") end)', '--', False)
        _a['incs'] = [('.config/hypr/hyprland.conf', 'source = ~/.config/hypr/kryptonium-colors.conf', '#', False)]
        _a['hook'] = '[ -f ~/.config/hypr/hyprland.lua ] && hyprctl eval "$(cat ~/.config/hypr/kryptonium-colors.lua)" >/dev/null 2>&1 || hyprctl reload >/dev/null 2>&1; true'
    elif _a['id'] == 'mango':
        _a['tpl'] += T(
            'root_color=' + argb0x('surface'), 'border_color=' + argb0x('outline_variant'), 'focus_color=' + argb0x('primary'),
            'urgent_color=' + argb0x('error'), 'maximized_screen_color=' + argb0x('secondary'), 'scratchpad_color=' + argb0x('tertiary'),
            'global_color=' + argb0x('tertiary'), 'overlay_color=' + argb0x('secondary'))
        _a['hook'] = 'mmsg dispatch reload_config >/dev/null 2>&1 || true'

MANGO_OLD = [('root_color', 'rootcolor'), ('border_color', 'bordercolor'), ('focus_color', 'focuscolor'),
             ('urgent_color', 'urgentcolor'), ('maximized_screen_color', 'maximizescreencolor'),
             ('scratchpad_color', 'scratchpadcolor'), ('global_color', 'globalcolor'), ('overlay_color', 'overlaycolor')]

def mango_fix(text):
    # mango moi dung snake_case, mango cu dung ten dinh lien: do bang `mango -p`
    if not shutil.which('mango'):
        return text
    t = tempfile.NamedTemporaryFile('w', suffix='.conf', delete=False)
    try:
        t.write('root_color=0x000000ff' + NL)
        t.close()
        r = subprocess.run(['mango', '-p', '-c', t.name], capture_output=True, text=True, timeout=5)
        if 'Unknown keyword: root_color' not in r.stdout + r.stderr:
            return text
    except Exception:
        return text
    finally:
        os.unlink(t.name)
    for new, old in MANGO_OLD:
        text = text.replace(new + '=', old + '=')
    return text

def all_apps():
    byid = {}
    for a in APPS + user_apps():
        byid[a['id']] = a            # user template trùng id thì ghi đè bản có sẵn
    return list(byid.values())

def cmd_list():
    out = []
    for a in all_apps():
        out.append({'id': a['id'], 'name': a['name'], 'category': a['category'], 'installed': is_installed(a),
                    'hint': a['hint'], 'out': a['out'], 'user': bool(a.get('user'))})
    print(json.dumps(out))

def cmd_apply(o):
    source, value = o.get('source', 'hex'), o.get('value', '#818181')
    scheme, mode = o.get('scheme', 'tonal-spot'), o.get('mode', 'dark')
    fallback = o.get('fallback', '#818181')
    enabled = [x for x in o.get('enabled', '').split(',') if x]
    code, info = 0, ''
    rgb = None
    if source == 'image':
        res = None
        try:
            res = samples_any(value)
        except Exception as e:
            sys.stderr.write('image read failed: %s' % e + NL)
        if res and res[0]:
            rgb = pick_source(res[0])
            info = 'wallpaper %d%% opaque' % (100 * len(res[0]) // max(1, res[1]))
        else:
            sys.stderr.write('could not read colors from the wallpaper (unsupported format or fully transparent), used the accent color' + NL)
            code = 3
    if rgb is None:
        h = (fallback if source == 'image' else value).lstrip('#')
        rgb = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))
    colors = build_colors(rgb, scheme, mode)
    apps = {a['id']: a for a in all_apps()}
    done, failed = [], 0
    hooks_done = []
    for id_ in enabled:
        a = apps.get(id_)
        if not a:
            continue
        if id_ == 'livepty':
            try:
                fastfetch_ansi()
                push_terminals(colors)
                done.append(id_)
            except Exception as e:
                sys.stderr.write('livepty failed: %s' % e + NL)
            continue
        warn = []
        try:
            text = render(a['tpl'], colors, warn)
            if id_ == 'mango':
                text = mango_fix(text)
            path = home_path(a['out'])
            os.makedirs(os.path.dirname(path), exist_ok=True)
            open(path, 'w').write(text)
            for xo, xt in a.get('extra', []):
                xp = home_path(xo)
                os.makedirs(os.path.dirname(xp), exist_ok=True)
                open(xp, 'w').write(render(xt, colors, []))
            done.append(id_)
            ensure_include(a)
            for eo, et in a.get('extra', []):
                ep = home_path(eo)
                os.makedirs(os.path.dirname(ep), exist_ok=True)
                open(ep, 'w').write(render(et, colors, []))
            for xi in a.get('incs', []):
                ensure_include({'inc': xi})
            if warn:
                sys.stderr.write('%s: unknown tokens %s' % (id_, ', '.join(warn[:3])) + NL)
            if a.get('hook') and a['hook'] not in hooks_done:
                hooks_done.append(a['hook'])
                subprocess.run(['sh', '-c', a['hook']], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=20)
        except Exception as e:
            failed += 1
            sys.stderr.write('%s failed: %s' % (id_, e) + NL)
    print('source %s, %s, %s, %d file(s) written %s' % (hexs(rgb), scheme.replace('scheme-', ''), mode, len(done), ('(' + info + ')') if info else ''))
    sys.exit(1 if failed and not done else code)

def live_sequences(colors):
    ESC, BEL = chr(27), chr(7)
    def col(spec):
        return render(hx(spec), colors, [])
    out = []
    for i in range(16):
        out.append(ESC + ']4;%d;%s' % (i, col(ANSI[i])) + BEL)
    out.append(ESC + ']10;' + col('on_surface') + BEL)    # chữ mặc định
    out.append(ESC + ']11;' + col('surface') + BEL)       # nền
    out.append(ESC + ']12;' + col('primary') + BEL)       # con trỏ
    return ''.join(out)

def fastfetch_ansi():
    # fastfetch chỉ đổi màu theo palette khi dùng tên ANSI (blue, magenta...), màu hex/38;2 thì cứng.
    # Đổi 1 lần, có backup .kryptonium.bak. Màu thứ 1 -> blue(primary), 2 -> magenta, 3 -> cyan, còn lại -> blue.
    cfg = os.path.expanduser('~/.config/fastfetch/config.jsonc')
    if not os.path.isfile(cfg) or os.path.exists(cfg + '.kryptonium.bak'):
        return
    txt = open(cfg, encoding='utf-8').read()
    pat = re.compile(r'"(?:#[0-9a-fA-F]{6}|(?:38;2|1;38;2);[0-9;]+)"')
    if not pat.search(txt):
        return
    names = ['blue', 'magenta', 'cyan']
    seen = {}
    def sub(m):
        k = m.group(0)
        if k not in seen:
            seen[k] = names[len(seen)] if len(seen) < 3 else 'blue'
        return '"%s"' % seen[k]
    out = pat.sub(sub, txt)
    open(cfg + '.kryptonium.bak', 'w', encoding='utf-8').write(txt)
    open(cfg, 'w', encoding='utf-8').write(out)

def push_terminals(colors):
    seq = live_sequences(colors).encode()
    uid, n = os.getuid(), 0
    for p in glob.glob('/dev/pts/[0-9]*'):
        try:
            if os.stat(p).st_uid != uid:
                continue
            fd = os.open(p, os.O_WRONLY | os.O_NOCTTY | os.O_NONBLOCK)
            try:
                os.write(fd, seq)
                n += 1
            finally:
                os.close(fd)
        except OSError:
            pass
    return n

def ensure_include(a):
    # nối / thay dòng cấu hình vào config chính của app (1 lần, có backup), để màu sinh ra thật sự được app đọc
    # inc = (file, line, comment, create[, mode[, regex]]), mode: append (mặc định) | prepend | key (thay dòng khớp regex)
    inc = a.get('inc')
    if not inc:
        return
    try:
        cfg = home_path(inc[0])
        line, cm, create = inc[1], inc[2], inc[3]
        mode = inc[4] if len(inc) > 4 else 'append'
        tag = (cm + ' Kryptonium colors' + NL) if cm else ''
        if not os.path.isfile(cfg):
            if create:
                os.makedirs(os.path.dirname(cfg), exist_ok=True)
                open(cfg, 'w').write('' if mode == 'ini' else (tag + line + NL if mode != 'alacritty' else ''))
                if mode in ('ini', 'alacritty'):
                    ensure_include(a)
                    return
            if not create:
                return
            return
        txt = open(cfg).read()
        bak = cfg + '.kryptonium.bak'
        if mode not in ('ini', 'alacritty'):
            if line in txt:
                return
            if not os.path.exists(bak):
                shutil.copy2(cfg, bak)
        if mode == 'ini':
            sec, kv = inc[5], inc[6]
            lines = txt.split(NL)
            hdr = '[' + sec + ']'
            idx = next((i for i, l in enumerate(lines) if l.strip() == hdr), None)
            if idx is None:
                lines += ([''] if lines and lines[-1] != '' else []) + [hdr]
                idx = len(lines) - 1
            end = idx + 1
            while end < len(lines) and not lines[end].strip().startswith('['):
                end += 1
            for k, v in kv.items():
                v = os.path.expanduser(v) if v.startswith('~') else v
                row = next((i for i in range(idx + 1, end) if lines[i].split('=')[0].strip() == k), None)
                if row is None:
                    lines.insert(end, k + '=' + v)
                    end += 1
                else:
                    lines[row] = k + '=' + v
            out = NL.join(lines)
            if not out.endswith(NL):
                out += NL
            if out == txt:
                return
            if not os.path.exists(bak):
                shutil.copy2(cfg, bak)
            open(cfg, 'w').write(out)
            return
        if mode == 'alacritty':
            if 'kryptonium-colors.toml' in txt:
                return
            lines = txt.split(NL)
            idx = next((i for i, l in enumerate(lines) if l.strip() == '[general]'), None)
            if idx is None:
                out = txt + ('' if (txt.endswith(NL) or not txt) else NL) + NL + '[general]' + NL + line + NL
            else:
                end = idx + 1
                while end < len(lines) and not lines[end].strip().startswith('['):
                    end += 1
                body = NL.join(lines[idx + 1:end])
                m = re.search(r'^([ \t]*import[ \t]*=[ \t]*\[)(.*?)(\])', body, re.S | re.M)
                if m:
                    # đã có danh sách import: nhét file của mình vào cuối danh sách
                    inner = m.group(2).rstrip()
                    sep = '' if (not inner.strip() or inner.endswith(',')) else ','
                    entry = ' "~/.config/alacritty/kryptonium-colors.toml"' if '\n' not in m.group(2) else '    "~/.config/alacritty/kryptonium-colors.toml",' + NL
                    newbody = body[:m.start(2)] + inner + sep + (NL if '\n' in m.group(2) else '') + entry + (NL if '\n' in m.group(2) else '') + body[m.end(2):]
                    lines[idx + 1:end] = newbody.split(NL)
                else:
                    lines.insert(idx + 1, line)
                out = NL.join(lines)
            if not os.path.exists(bak):
                shutil.copy2(cfg, bak)
            open(cfg, 'w').write(out)
            return
        if mode == 'key':
            pat = re.compile(inc[5], re.M)
            if pat.search(txt):
                out = pat.sub(line, txt, count=1)
            else:
                out = line + NL + txt
        elif mode == 'prepend':
            out = tag + line + NL + txt
        else:
            out = txt + ('' if (txt.endswith(NL) or not txt) else NL) + NL + tag + line + NL
        open(cfg, 'w').write(out)
    except Exception as e:
        sys.stderr.write('include failed: %s' % e + NL)

def main():
    args = sys.argv[1:]
    cmd = args[0] if args else 'list'
    o = {}
    for i in range(1, len(args) - 1, 2):
        o[args[i].lstrip('-')] = args[i + 1]
    if cmd == 'list':
        cmd_list()
    else:
        cmd_apply(o)

main()
