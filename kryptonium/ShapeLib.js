.pragma library

// Thư viện hình dùng chung cho ShapeBadge (huy hiệu) và WShape (widget desktop).
// Mỗi hình được đổi về dạng bán kính theo góc R[i] tại theta = 2*pi*i/N, nên hai hình bất kỳ có thể nội suy (morph) cho nhau.

var N = 240

var defs = {
    circle: { t: "lobes", n: 0, a: 0 },
    square: { t: "super", p: 7 },
    squircle: { t: "super", p: 3.4 },
    diamond: { t: "super", p: 1.25 },
    pill: { t: "stadium", ay: 0.56 },
    hexagon: { t: "poly", n: 6 },
    pentagon: { t: "poly", n: 5 },
    triangle: { t: "poly", n: 3 },
    gem: { t: "poly", n: 7 },
    sunny: { t: "star", n: 8, k: 0.84 },
    verysunny: { t: "star", n: 12, k: 0.88 },
    cookie6: { t: "lobes", n: 6, a: 0.09 },
    cookie9: { t: "lobes", n: 9, a: 0.07 },
    cookie12: { t: "lobes", n: 12, a: 0.05 },
    clover4: { t: "lobes", n: 4, a: 0.2 },
    flower: { t: "lobes", n: 8, a: 0.15 },
    heart: { t: "heart" },
    arch: { t: "arch" }
}

function normalise(R) {
    var mx = 0
    for (var i = 0; i < N; i++) {
        var th = 2 * Math.PI * i / N
        var x = Math.abs(R[i] * Math.cos(th)), y = Math.abs(R[i] * Math.sin(th))
        if (x > mx) mx = x
        if (y > mx) mx = y
    }
    if (mx <= 0) mx = 1
    for (var j = 0; j < N; j++) R[j] = R[j] / mx
    return R
}

function smooth(R, win, passes) {
    for (var p = 0; p < passes; p++) {
        var out = new Array(N)
        for (var i = 0; i < N; i++) {
            var s = 0
            for (var j = -win; j <= win; j++) s += R[(i + j + N) % N]
            out[i] = s / (2 * win + 1)
        }
        R = out
    }
    return R
}

function fromOutline(P) {
    var A = []
    for (var k = 0; k < P.length; k++) {
        var th = Math.atan2(P[k][1], P[k][0])
        if (th < 0) th += 2 * Math.PI
        A.push([th, Math.sqrt(P[k][0] * P[k][0] + P[k][1] * P[k][1])])
    }
    A.sort(function (a, b) { return a[0] - b[0] })
    var B = [], i
    for (i = 0; i < A.length; i++) B.push([A[i][0] - 2 * Math.PI, A[i][1]])
    for (i = 0; i < A.length; i++) B.push(A[i])
    for (i = 0; i < A.length; i++) B.push([A[i][0] + 2 * Math.PI, A[i][1]])
    var R = new Array(N), j = 0
    for (i = 0; i < N; i++) {
        var t = 2 * Math.PI * i / N
        while (j < B.length - 2 && B[j + 1][0] <= t) j++
        var a = B[j], b = B[j + 1]
        var d = b[0] - a[0]
        var f = d > 1e-9 ? (t - a[0]) / d : 0
        R[i] = a[1] + (b[1] - a[1]) * f
    }
    return R
}

function rayPoly(V, th) {
    var dx = Math.cos(th), dy = Math.sin(th), best = 1e9
    for (var i = 0; i < V.length; i++) {
        var A = V[i], B = V[(i + 1) % V.length]
        var ex = B[0] - A[0], ey = B[1] - A[1]
        var den = dx * ey - dy * ex
        if (Math.abs(den) < 1e-9) continue
        var t = (A[0] * ey - A[1] * ex) / den
        var u = (A[0] * dy - A[1] * dx) / den
        if (t > 0 && u >= -1e-9 && u <= 1 + 1e-9 && t < best) best = t
    }
    return best > 1e8 ? 1 : best
}

function archOutline() {
    var P = [], k, b = 0.48
    for (k = 0; k <= 120; k++) { var t = Math.PI + Math.PI * k / 120; P.push([Math.cos(t), Math.sin(t)]) }
    for (k = 0; k <= 20; k++) P.push([1, (1 - b) * k / 20])
    for (k = 0; k <= 30; k++) { var a1 = (Math.PI / 2) * k / 30; P.push([1 - b + b * Math.cos(a1), 1 - b + b * Math.sin(a1)]) }
    for (k = 0; k <= 40; k++) P.push([(1 - b) - 2 * (1 - b) * k / 40, 1])
    for (k = 0; k <= 30; k++) { var a2 = Math.PI / 2 + (Math.PI / 2) * k / 30; P.push([-1 + b + b * Math.cos(a2), 1 - b + b * Math.sin(a2)]) }
    for (k = 0; k <= 20; k++) P.push([-1, (1 - b) - (1 - b) * k / 20])
    return P
}

function stadiumOutline(ay) {
    var P = [], k
    for (k = 0; k <= 60; k++) { var t = -Math.PI / 2 + Math.PI * k / 60; P.push([1 - ay + ay * Math.cos(t), ay * Math.sin(t)]) }
    for (k = 0; k <= 60; k++) P.push([(1 - ay) - 2 * (1 - ay) * k / 60, ay])
    for (k = 0; k <= 60; k++) { var t2 = Math.PI / 2 + Math.PI * k / 60; P.push([-(1 - ay) + ay * Math.cos(t2), ay * Math.sin(t2)]) }
    for (k = 0; k <= 60; k++) P.push([-(1 - ay) + 2 * (1 - ay) * k / 60, -ay])
    return P
}

function heartOutline() {
    var P = []
    for (var i = 0; i < 720; i++) {
        var t = 2 * Math.PI * i / 720
        var x = 16 * Math.pow(Math.sin(t), 3)
        var y = -(13 * Math.cos(t) - 5 * Math.cos(2 * t) - 2 * Math.cos(3 * t) - Math.cos(4 * t))
        P.push([x / 17.5, y / 17.5 + 0.04])
    }
    return P
}

// spec: tên trong defs, hoặc object { t: "cookie", n, a, rot } (kiểu cookie cũ của widget)
function radial(spec) {
    var d = typeof spec === "string" ? (defs[spec] || defs.circle) : spec
    var R = new Array(N), i, th
    if (d.t === "cookie") {
        for (i = 0; i < N; i++) { th = 2 * Math.PI * i / N; R[i] = 1 - d.a + d.a * Math.cos(d.n * (th + (d.rot || 0))) }
        return R
    }
    if (d.t === "lobes") {
        for (i = 0; i < N; i++) { th = 2 * Math.PI * i / N; R[i] = (1 + d.a * Math.cos(d.n * th)) / (1 + Math.abs(d.a)) }
        return normalise(R)
    }
    if (d.t === "super") {
        var p = d.p, ay = d.ay || 1
        for (i = 0; i < N; i++) {
            th = 2 * Math.PI * i / N
            R[i] = Math.pow(Math.pow(Math.abs(Math.cos(th)), p) + Math.pow(Math.abs(Math.sin(th)) / ay, p), -1 / p)
        }
        return normalise(R)
    }
    if (d.t === "poly") {
        var seg = 2 * Math.PI / d.n
        for (i = 0; i < N; i++) {
            th = 2 * Math.PI * i / N
            var u = (((th + Math.PI / 2) % seg) + seg) % seg
            R[i] = Math.cos(Math.PI / d.n) / Math.cos(u - seg / 2)
        }
        return normalise(smooth(R, 5, 2))
    }
    if (d.t === "star") {
        var V = []
        for (var k = 0; k < d.n * 2; k++) {
            var a = -Math.PI / 2 + Math.PI * k / d.n
            var r = k % 2 === 0 ? 1 : d.k
            V.push([r * Math.cos(a), r * Math.sin(a)])
        }
        for (i = 0; i < N; i++) R[i] = rayPoly(V, 2 * Math.PI * i / N)
        return normalise(smooth(R, 4, 2))
    }
    if (d.t === "heart") return normalise(fromOutline(heartOutline()))
    if (d.t === "arch") return normalise(fromOutline(archOutline()))
    if (d.t === "stadium") return normalise(fromOutline(stadiumOutline(d.ay || 0.56)))
    return normalise(R)
}

function lerp(a, b, t) {
    var out = new Array(N)
    for (var i = 0; i < N; i++) out[i] = Math.max(0.05, a[i] + (b[i] - a[i]) * t)
    return out
}
