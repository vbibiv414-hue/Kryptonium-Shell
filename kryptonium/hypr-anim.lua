hl.curve("krSpatial", { type = "bezier", points = { { 0.38, 1.21 }, { 0.22, 1.00 } } })
hl.curve("krDecel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("krAccel", { type = "bezier", points = { { 0.3, 0 }, { 0.8, 0.15 } } })
hl.curve("krStd", { type = "bezier", points = { { 0, 0 }, { 0, 1 } } })
hl.curve("krMenuOut", { type = "bezier", points = { { 0.52, 0.03 }, { 0.72, 0.08 } } })
hl.curve("krMenuIn", { type = "bezier", points = { { 0.1, 1 }, { 0, 1 } } })
hl.curve("krStall", { type = "bezier", points = { { 1, -0.1 }, { 0.7, 0.85 } } })
for _, a in ipairs({
    { "windowsIn", 3, "krDecel", "popin 80%" },
    { "fadeIn", 3, "krDecel" },
    { "windowsOut", 2, "krDecel", "popin 90%" },
    { "fadeOut", 2, "krDecel" },
    { "windowsMove", 3, "krDecel", "slide" },
    { "border", 10, "krDecel" },
    { "layersIn", 2.7, "krDecel", "popin 93%" },
    { "layersOut", 2.4, "krMenuOut", "popin 94%" },
    { "fadeLayersIn", 0.5, "krMenuIn" },
    { "fadeLayersOut", 2.7, "krStall" },
    { "workspaces", 7, "krMenuIn", "slide" },
    { "specialWorkspaceIn", 2.8, "krDecel", "slidevert" },
    { "specialWorkspaceOut", 1.2, "krAccel", "slidevert" },
    { "zoomFactor", 3, "krStd" }
}) do
    hl.animation({ leaf = a[1], enabled = true, speed = a[2] * __K__, bezier = a[3], style = a[4] })
end
