#!/usr/bin/env python3
import curses, json, locale, os, random, shutil, subprocess, sys, time

H = os.path.expanduser("~")
STATE = H + "/.local/state/kryptonium/eggs.json"
LANGS = ["en", "vi", "zh", "ru", "es", "ja"]

T = {
"q1": ["Nice shell you got there.", "Shell xịn đấy.", "你的 shell 不错嘛。", "Классная оболочка.", "Buen shell tienes ahí.", "いいシェルだね。"],
"q2": ["I'm a penguin. I use whatever you use.", "Mình là chim cánh cụt, bạn dùng gì mình dùng nấy.", "我是企鹅，你用什么我就用什么。", "Я пингвин. Я использую всё, что используешь ты.", "Soy un pingüino. Uso lo que uses tú.", "ペンギンだよ。君が使うものを使うよ。"],
"q3": ["Don't forget to drink water.", "Nhớ uống nước nhé.", "记得喝水。", "Не забывай пить воду.", "No olvides beber agua.", "水を飲むのを忘れずに。"],
"c1": ["Meow.", "Meo.", "喵。", "Мяу.", "Miau.", "ニャー。"],
"c2": ["Feed me or I sit on your keyboard.", "Cho ăn đi, không thì mình ngồi lên bàn phím.", "不喂我就坐你键盘上。", "Покорми меня, или я сяду на клавиатуру.", "Dame de comer o me siento en tu teclado.", "ごはんをくれないとキーボードに座るよ。"],
"c3": ["I pushed your last file off the desk.", "Mình vừa đẩy file cuối của bạn rơi khỏi bàn.", "我把你最后一个文件推下桌子了。", "Я столкнул твой последний файл со стола.", "Tiré tu último archivo de la mesa.", "最後のファイルを机から落としたよ。"],
"d1": ["Developer mode unlocked", "Đã mở chế độ nhà phát triển", "开发者模式已解锁", "Режим разработчика открыт", "Modo desarrollador desbloqueado", "開発者モードを解除しました"],
"d2": ["Version: 0.∞ (never finished)", "Phiên bản: 0.∞ (không bao giờ xong)", "版本：0.∞（永远没完成）", "Версия: 0.∞ (никогда не закончена)", "Versión: 0.∞ (nunca terminada)", "バージョン: 0.∞（永遠に未完成）"],
"d3": ["Author: someone with too much free time", "Tác giả: một người rảnh quá mức", "作者：一个闲得过头的人", "Автор: человек со слишком большим количеством свободного времени", "Autor: alguien con demasiado tiempo libre", "作者: 暇を持て余した人"],
"d4": ["Bugs: 0 known, countless unknown", "Bug: 0 đã biết, vô số chưa biết", "已知 Bug：0，未知无数", "Багов: 0 известных, бесчисленно неизвестных", "Bugs: 0 conocidos, incontables desconocidos", "バグ: 既知0件、未知は無数"],
"d5": ["RAM used by this egg: basically none", "RAM của egg này: gần như không", "此彩蛋占用内存：几乎为零", "ОЗУ этой пасхалки: почти ноль", "RAM de este huevo: casi nada", "このエッグのRAM: ほぼゼロ"],
"r5": ["Ctrl+C to leave", "Ctrl+C để thoát", "按 Ctrl+C 退出", "Ctrl+C — выход", "Ctrl+C para salir", "Ctrl+C で終了"],
"t1": ["Prove it is smooth and win a million dollars.", "Chứng minh nó trơn là nhận một triệu đô.", "证明它光滑即可获得一百万美元。", "Докажи гладкость и получи миллион долларов.", "Demuestra que es suave y gana un millón de dólares.", "滑らかさを証明すれば100万ドル。"],
"w1": ["WARNING: TTY access is a very serious feature.", "CẢNH BÁO: Truy cập TTY là tính năng cực kỳ nghiêm túc.", "警告：访问 TTY 是非常严肃的功能。", "ВНИМАНИЕ: доступ к TTY — очень серьёзная функция.", "ADVERTENCIA: acceder al TTY es una función muy seria.", "警告: TTYへのアクセスは非常に重大な機能です。"],
"w2": ["WARNING: Unauthorized use may cause unexpected enlightenment.", "CẢNH BÁO: Dùng trái phép có thể gây giác ngộ bất ngờ.", "警告：未经授权使用可能导致意外的顿悟。", "ВНИМАНИЕ: несанкционированное использование может привести к внезапному просветлению.", "ADVERTENCIA: el uso no autorizado puede causar iluminación inesperada.", "警告: 無許可の使用は予期せぬ悟りをもたらすことがあります。"],
"w3": ["WARNING: Only true Linux users can pass.", "CẢNH BÁO: Chỉ người dùng Linux thực thụ mới qua được.", "警告：只有真正的 Linux 用户才能通过。", "ВНИМАНИЕ: пройти смогут только настоящие пользователи Linux.", "ADVERTENCIA: solo los verdaderos usuarios de Linux pasan.", "警告: 本物のLinuxユーザーだけが通過できます。"],
"w4": ["FINAL WARNING: there is no going back.", "CẢNH BÁO CUỐI: không còn đường quay lại.", "最后警告：没有回头路了。", "ПОСЛЕДНЕЕ ПРЕДУПРЕЖДЕНИЕ: пути назад нет.", "ADVERTENCIA FINAL: no hay vuelta atrás.", "最終警告: もう後戻りはできません。"],
"w5": ["WARNING: this time it is really serious.", "CẢNH BÁO: lần này là nghiêm túc thật.", "警告：这次是真的很严肃。", "ВНИМАНИЕ: на этот раз всё серьёзно.", "ADVERTENCIA: esta vez va en serio.", "警告: 今度は本当に真剣です。"],
"w6": ["WARNING: last time was only a test.", "CẢNH BÁO: lần trước chỉ là thử nghiệm.", "警告：上次只是测试。", "ВНИМАНИЕ: прошлый раз был лишь тестом.", "ADVERTENCIA: la vez anterior fue solo una prueba.", "警告: 前回はテストにすぎません。"],
"w7": ["WARNING: your TTY is almost ready.", "CẢNH BÁO: TTY của bạn sắp sẵn sàng.", "警告：你的 TTY 即将就绪。", "ВНИМАНИЕ: ваш TTY почти готов.", "ADVERTENCIA: tu TTY está casi listo.", "警告: TTYの準備がほぼ整いました。"],
"e1": ["Press Enter to continue", "Nhấn Enter để tiếp tục", "按回车继续", "Нажмите Enter, чтобы продолжить", "Pulsa Enter para continuar", "Enterキーで続行"],
"e2": ["Solve to continue:", "Giải để tiếp tục:", "解答后继续：", "Реши, чтобы продолжить:", "Resuelve para continuar:", "続けるには解いてください:"],
"e3": ["Verified. Opening the gate...", "Đã xác minh. Đang mở cổng...", "验证通过。正在打开大门……", "Проверено. Открываю шлюз...", "Verificado. Abriendo la puerta...", "確認しました。ゲートを開きます…"],
"e4": ["Launching terminal...", "Đang mở terminal...", "正在启动终端……", "Запускаю терминал...", "Abriendo terminal...", "ターミナルを起動中…"],
"e5": ["Just kidding.", "Đùa thôi.", "开玩笑的。", "Шучу.", "Es broma.", "冗談です。"],
"e6": ["Launching Firefox...", "Đang mở Firefox...", "正在启动 Firefox……", "Запускаю Firefox...", "Abriendo Firefox...", "Firefoxを起動中…"],
"x1": ["Nothing happens.", "Không có gì xảy ra.", "什么也没发生。", "Ничего не происходит.", "No pasa nada.", "何も起こらない。"],
"x2": ["...or does it? You found a command nobody documented.", "...thật không? Bạn vừa tìm ra lệnh không ai ghi trong tài liệu.", "……真的吗？你找到了一个没人记录的命令。", "...или нет? Ты нашёл команду, которой нет в документации.", "...¿o sí? Encontraste un comando que nadie documentó.", "…本当に？ドキュメントにないコマンドを見つけました。"],
"h1": ["Tux left a note for you", "Tux để lại lời nhắn cho bạn", "Tux 给你留了一张便条", "Tux оставил тебе записку", "Tux te dejó una nota", "Tuxからのメモ"],
"h2": ["You found every secret. Thanks for poking around. Now go touch grass.", "Bạn tìm đủ mọi bí mật rồi. Cảm ơn đã mày mò. Giờ ra ngoài hít thở đi.", "你找到了所有秘密。谢谢你的探索。现在去外面走走吧。", "Ты нашёл все секреты. Спасибо, что копался. А теперь иди погуляй.", "Encontraste todos los secretos. Gracias por explorar. Ahora ve a tocar pasto.", "すべての秘密を見つけました。探索ありがとう。さあ外に出よう。"],
"h3": ["press any key", "nhấn phím bất kỳ", "按任意键", "нажмите любую клавишу", "pulsa cualquier tecla", "任意のキーを押す"],
"p1": ["You win", "Bạn thắng", "你赢了", "Ты победил", "Ganaste", "あなたの勝ち"],
"p2": ["Tux wins", "Tux thắng", "Tux 赢了", "Победил Tux", "Gana Tux", "Tuxの勝ち"],
"p3": ["W/S or arrows, q to quit", "W/S hoặc phím mũi tên, q để thoát", "W/S 或方向键，q 退出", "W/S или стрелки, q — выход", "W/S o flechas, q para salir", "W/S か矢印キー、q で終了"],
}

TUX = ["    .--.", "   |o_o |", "   |:_/ |", "  //   \\ \\", " (|     | )", "/'\\_   _/`\\", "\\___)=(___/"]
CAT = [" /\\_/\\", "( o.o )", " > ^ <"]


def lang():
    try:
        l = json.load(open(H + "/.config/kryptonium/config.json")).get("lang", "en")
        return LANGS.index(l)
    except Exception:
        return 0


L = lang()


def t(k):
    return T[k][L]


def found():
    try:
        return json.load(open(STATE))
    except Exception:
        return []


def mark(n):
    f = found()
    if n not in f:
        f.append(n)
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w") as o:
        json.dump(f, o)


def roomy(w, h):
    if not (sys.stdout.isatty() and sys.stdin.isatty()):
        return False
    s = shutil.get_terminal_size()
    if s.columns < w or s.lines < h:
        return False
    try:
        for l in open("/proc/meminfo"):
            if l.startswith("MemAvailable"):
                return int(l.split()[1]) > 262144
    except Exception:
        pass
    return True


def say(lines, d=0.04):
    for l in lines:
        print(l, flush=True)
        time.sleep(d)


def tux():
    mark("tux")
    say(TUX + ["", t(random.choice(["q1", "q2", "q3"]))], 0.05)


def meow():
    mark("meow")
    say(CAT + ["", t(random.choice(["c1", "c2", "c3"]))], 0.05)


def kryptodev():
    mark("kryptodev")
    say(["", "  " + t("d1"), "  " + t("d2"), "  " + t("d3"), "  " + t("d4"), "  " + t("d5"), ""], 0.4)


def ask(keys):
    for k in keys:
        print("\n  " + t(k), flush=True)
        input("  " + t("e1") + " ")


def rick():
    for b in (["firefox"], ["xdg-open"]):
        if shutil.which(b[0]):
            subprocess.Popen(b + ["https://www.youtube.com/watch?v=dQw4w9WgXcQ"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
            return


def ttyegg():
    if not roomy(40, 10):
        return
    f = found()
    first = "next2" not in f
    print("  " + t("r5"), flush=True)
    ask(["w1", "w2", "w3", "w4"] if first else ["w5", "w6", "w7"])
    q = "∫ e^(−x²) dx  (−∞ … +∞) = ?" if first else "∂u/∂t + (u·∇)u = −∇p/ρ + ν∇²u\n  " + t("t1")
    input("\n  " + t("e2") + "\n  " + q + "\n  > ")
    mark("trollme" if first else "rmrf")
    f = found()
    if first:
        f.append("next2")
    elif "next2" in f:
        f.remove("next2")
    with open(STATE, "w") as o:
        json.dump(f, o)
    if first:
        print("\n  " + t("e3"), flush=True)
    else:
        for k in ("e4", "e5", "e6"):
            print("\n  " + t(k), flush=True)
            time.sleep(1.2)
    time.sleep(1)
    rick()


def xyzzy():
    mark("xyzzy")
    print(t("x1"), flush=True)
    time.sleep(1.5)
    print(t("x2"), flush=True)


def sleepegg():
    mark("sleep")


def curs(fn, minw, minh, name):
    if not roomy(minw, minh):
        return
    locale.setlocale(locale.LC_ALL, "")
    mark(name)
    curses.wrapper(fn)


def neo(s):
    curses.curs_set(0)
    curses.start_color()
    curses.use_default_colors()
    curses.init_pair(1, curses.COLOR_GREEN, -1)
    s.timeout(66)
    h, w = s.getmaxyx()
    y = [random.randint(-h, 0) for _ in range(w)]
    n = [random.randint(5, h) for _ in range(w)]
    end = time.time() + 12
    chars = "01abcdefghijklmnopqrstuvwxyz$#%&*+=<>"
    while time.time() < end and s.getch() == -1:
        for x in range(w - 1):
            if 0 <= y[x] < h:
                s.addch(y[x], x, random.choice(chars), curses.color_pair(1) | curses.A_BOLD)
            if 0 <= y[x] - n[x] < h:
                s.addch(y[x] - n[x], x, " ")
            y[x] += 1
            if y[x] - n[x] > h:
                y[x] = 0
                n[x] = random.randint(5, h)
        s.refresh()


def pong(s):
    curses.curs_set(0)
    s.timeout(33)
    h, w = s.getmaxyx()
    py = ty = h // 2
    sc = [0, 0]

    def serve():
        return w / 2, h / 2, random.choice([-1, 1]) * 0.9, random.choice([-0.4, 0.4])

    bx, by, vx, vy = serve()
    while max(sc) < 3:
        k = s.getch()
        if k in (ord("q"), 27):
            return
        if k in (ord("w"), curses.KEY_UP):
            py = max(3, py - 1)
        if k in (ord("s"), curses.KEY_DOWN):
            py = min(h - 4, py + 1)
        ty += max(-0.6, min(0.6, by - ty))
        bx += vx
        by += vy
        if by < 1 or by > h - 2:
            vy = -vy
            by = max(1, min(h - 2, by))
        if bx <= 3:
            if abs(by - py) <= 2:
                vx = abs(vx) * 1.05
                vy += (by - py) * 0.1
                bx = 3.5
            else:
                sc[1] += 1
                bx, by, vx, vy = serve()
        elif bx >= w - 4:
            if abs(by - ty) <= 2:
                vx = -abs(vx) * 1.05
                vy += (by - ty) * 0.1
                bx = w - 4.5
            else:
                sc[0] += 1
                bx, by, vx, vy = serve()
        s.erase()
        s.addstr(0, 2, "%d : %d   %s" % (sc[0], sc[1], t("p3")))
        for d in range(-2, 3):
            s.addstr(int(py) + d, 2, "|")
            s.addstr(max(1, min(h - 1, int(ty) + d)), w - 3, "T")
        s.addstr(int(by), int(bx), "o")
        s.refresh()
    s.erase()
    s.addstr(h // 2, max(0, w // 2 - 6), t("p1") if sc[0] > sc[1] else t("p2"))
    s.refresh()
    time.sleep(2)


def room(s):
    curses.curs_set(0)
    h, w = s.getmaxyx()
    lines = TUX + ["", t("h1"), "", t("h2"), "", t("h3")]
    y = max(0, (h - len(lines)) // 2)
    for i, l in enumerate(lines):
        s.addstr(min(h - 1, y + i), max(0, (w - len(l)) // 2), l[: w - 1])
    s.refresh()
    s.timeout(-1)
    s.getch()


RUN = {"tux": tux, "meow": meow, "kryptodev": kryptodev, "tty": ttyegg, "xyzzy": xyzzy, "sleep": sleepegg,
       "neo": lambda: curs(neo, 30, 10, "neo"), "tuxpong": lambda: curs(pong, 40, 14, "tuxpong"), "tuxroom": lambda: curs(room, 40, 16, "tuxroom")}


def main():
    n = os.path.basename(sys.argv[0])
    if n not in RUN:
        n = sys.argv[1] if len(sys.argv) > 1 else ""
    if n not in RUN:
        sys.exit(2)
    try:
        RUN[n]()
    except (KeyboardInterrupt, EOFError):
        pass


main()
