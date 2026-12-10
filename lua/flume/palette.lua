local M = {}

M.dusk = {
    -- Base UI
    bg = "#232136",
    terminal_bg = "#232136",
    fg = "#c1bdd0",
    text = "#d6d2e8",
    muted = "#a6a2bb",
    placeholder = "#67627d",
    active_line = "#2a273f",
    line_number = "#52596b",
    active_line_number = "#d6d2e8",
    indent_guide = "#303545",
    border = "#464c5e",
    border_variant = "#343949",
    border_focused = "#7dacbb",
    accent = "#7dacbb",
    surface = "#262938",
    surface_alt = "#302c43",
    element = "#232136",
    element_hover = "#262938",
    element_active = "#2f2c40",
    selection_bg = "#857891",
    selection_fg = "#100d15",
    on_accent = "#232136",

    -- Semantic states
    error = "#f08692",
    warning = "#dfb86b",
    success = "#a4b78a",
    info = "#7dacbb",
    match = "#dfb86b",
    diff_add = "#a4b78a",
    diff_change = "#dfb86b",
    diff_delete = "#f08692",

    -- Terminal / Base 16 Palette
    black = "#343949",
    bright_black = "#464c5e",
    dim_black = "#262938",
    red = "#ee7583",
    bright_red = "#f48a94",
    dim_red = "#b65360",
    green = "#a4b78a",
    bright_green = "#b0ca9b",
    dim_green = "#71885f",
    yellow = "#dfb86b",
    bright_yellow = "#edc87e",
    dim_yellow = "#a58049",
    blue = "#6fa8dc",
    bright_blue = "#7eb6e8",
    dim_blue = "#4f789f",
    magenta = "#b99add",
    bright_magenta = "#c6a8e8",
    dim_magenta = "#846ca2",
    cyan = "#8fc9d2",
    bright_cyan = "#9bd6df",
    dim_cyan = "#659199",
    white = "#d6d2e8",
    bright_white = "#e0dcf0",
    dim_white = "#8a85a6",

    -- File icons keep their hue families independently of syntax and ANSI slots.
    icon_neutral = "#a6a2bb",
    icon_red = "#f48a94",
    icon_copper = "#c0826d",
    icon_orange = "#e5a16b",
    icon_yellow = "#edc87e",
    icon_green = "#b0ca9b",
    icon_cyan = "#9bd6df",
    icon_blue = "#7eb6e8",
    icon_purple = "#c6a8e8",
    icon_pink = "#dd99be",

    -- Muted amber types balance clearer rose-red fields on the violet canvas.
    -- Syntax warmth stays independent of the stronger state and ANSI inks.
    syntax_attribute = "#73a6b6",
    syntax_boolean = "#d1a393",
    syntax_comment = "#9498a5",
    syntax_doc_comment = "#9498a5",
    syntax_constant = "#c1bdd0",
    syntax_function = "#73a6b6",
    syntax_type = "#cfb584",
    syntax_keyword = "#b391d6",
    syntax_namespace = "#ba929b",
    syntax_primary = "#c1bdd0",
    syntax_property = "#cc8796",
    syntax_punctuation = "#9899b5",
    syntax_punctuation_bracket = "#9396ae",
    syntax_punctuation_special = "#b79a95",
    syntax_string = "#a4b78a",
    syntax_special = "#73a6b6",
    predictive = "#536178",

    -- Git Diff / Diagnostics
    diff_add_bg = "#293028",
    diff_add_emphasis = "#2d3429",
    diff_change_bg = "#292e3d",
    diff_text_bg = "#302c43",
    diff_delete_bg = "#392831",
    diff_delete_emphasis = "#3c2a33",
    hint = "#8fc9d2",
    hint_bg = "#273343",
    warn_bg = "#3b3429",
}

M.opal = {
    -- Raised layers stay distinct without darkening the lilac canvas.
    bg = "#f4f2f7",
    terminal_bg = "#f4f2f7",
    fg = "#534f59",
    text = "#413b49",
    muted = "#615a68",
    placeholder = "#817987",
    active_line = "#ede8f5",
    line_number = "#766f7d",
    active_line_number = "#413b49",
    indent_guide = "#d3ccd5",
    border = "#8b8491",
    border_variant = "#c8c0ca",
    border_focused = "#00667e",
    accent = "#00667e",
    surface = "#eeebf5",
    surface_alt = "#ede8f5",
    element = "#f4f2f7",
    element_hover = "#eeebf5",
    element_active = "#ede8f5",
    selection_bg = "#756681",
    selection_fg = "#fff9ff",
    on_accent = "#fbf8fa",

    -- Semantic states
    error = "#9d395e",
    warning = "#7e5500",
    success = "#246b23",
    info = "#00667e",
    match = "#7e5500",
    diff_add = "#246b23",
    diff_change = "#7e5500",
    diff_delete = "#9d395e",

    -- Terminal / Base 16 Palette
    black = "#413b49",
    bright_black = "#706878",
    dim_black = "#817987",
    red = "#a43b62",
    bright_red = "#b5365b",
    dim_red = "#7e304b",
    green = "#256f24",
    bright_green = "#397515",
    dim_green = "#1c5a18",
    yellow = "#895c00",
    bright_yellow = "#965900",
    dim_yellow = "#6e4700",
    blue = "#006b9d",
    bright_blue = "#0071a3",
    dim_blue = "#00567f",
    magenta = "#7540a3",
    bright_magenta = "#873a9d",
    dim_magenta = "#5c3283",
    cyan = "#006b85",
    bright_cyan = "#00728c",
    dim_cyan = "#00566c",
    -- ANSI white must remain visible on a light terminal background. Programs
    -- commonly use slots 7/15 as foregrounds rather than literal paper white.
    white = "#554e5d",
    bright_white = "#413b49",
    dim_white = "#706878",

    -- Gold and copper remain distinct on paper, including retained-ink active rows.
    icon_neutral = "#615a68",
    icon_red = "#b5365b",
    icon_copper = "#8e4937",
    icon_orange = "#b45a20",
    icon_yellow = "#8b7000",
    icon_green = "#44752b",
    icon_cyan = "#087b87",
    icon_blue = "#286aab",
    icon_purple = "#873a9d",
    icon_pink = "#ad4386",

    -- Apricot types keep a warm counterpoint without a mustard band or more blue.
    -- Darken the peach family for light paper, with related copper literals and colorful berry fields.
    syntax_attribute = "#23638a",
    syntax_boolean = "#8d513c",
    syntax_comment = "#5d626b",
    syntax_doc_comment = "#5d626b",
    syntax_constant = "#534f59",
    syntax_function = "#23638a",
    syntax_type = "#8d5f4b",
    syntax_keyword = "#784d96",
    syntax_namespace = "#96476f",
    syntax_primary = "#534f59",
    syntax_property = "#96476f",
    syntax_punctuation = "#615a68",
    syntax_punctuation_bracket = "#615b67",
    syntax_punctuation_special = "#8d513c",
    syntax_string = "#2d6a60",
    syntax_special = "#23638a",
    predictive = "#817987",

    -- Git Diff / Diagnostics
    diff_add_bg = "#eaf0e6",
    diff_add_emphasis = "#e8eee4",
    diff_change_bg = "#f6eedc",
    diff_text_bg = "#ebeef8",
    diff_delete_bg = "#fbeaed",
    diff_delete_emphasis = "#fae8ed",
    hint = "#00667e",
    hint_bg = "#dce7e9",
    warn_bg = "#f3e3a6",
}

local function complete_palette(colors)
    colors.terminal_bg = colors.bg
    colors.element = colors.bg
    colors.match = colors.warning
    colors.diff_add = colors.success
    colors.diff_change = colors.warning
    colors.diff_delete = colors.error
    -- Function-family inks stay independent of UI focus and informational states.
    colors.syntax_attribute = colors.syntax_function
    colors.syntax_constant = colors.syntax_primary
    colors.syntax_special = colors.syntax_function
    colors.hint = colors.hint or colors.info
    return colors
end

M.mira = complete_palette({
    -- Keep the lifted blue-violet canvas, but avoid a uniformly bright band of syntax.
    -- Neutral text leads, with calls, fields and secondary ink at lower luminance.
    bg = "#292938",
    fg = "#c5c6c9",
    text = "#d5d7df",
    muted = "#a1a5b3",
    placeholder = "#635e6c",
    active_line = "#2e3040",
    line_number = "#696b7b",
    active_line_number = "#d5d7df",
    indent_guide = "#353847",
    border = "#515568",
    border_variant = "#3e4252",
    border_focused = "#95bbc9",
    accent = "#95bbc9",
    surface = "#2e3040",
    surface_alt = "#343345",
    element_hover = "#2e3040",
    element_active = "#343345",
    selection_bg = "#868091",
    selection_fg = "#17151d",
    on_accent = "#24212f",

    -- Coral diagnostics remain separate from rose syntax.
    error = "#ec929b",
    warning = "#e3bf70",
    success = "#9cbeac",
    info = "#95bbc9",

    -- Terminal / Base 16 Palette
    black = "#3a3b45",
    bright_black = "#484a55",
    dim_black = "#2b2c32",
    red = "#e29aa4",
    bright_red = "#f0afb6",
    dim_red = "#ad727b",
    green = "#b9cba5",
    bright_green = "#cadbb8",
    dim_green = "#819575",
    yellow = "#ddc59b",
    bright_yellow = "#ecd7b2",
    dim_yellow = "#a28d69",
    blue = "#a0bde0",
    bright_blue = "#b5cfee",
    dim_blue = "#718ba9",
    magenta = "#c4ace3",
    bright_magenta = "#d5bfee",
    dim_magenta = "#8e7ca8",
    cyan = "#9dcdd3",
    bright_cyan = "#b3dce0",
    dim_cyan = "#70969d",
    white = "#cac7d3",
    bright_white = "#d8d4e0",
    dim_white = "#9393a3",

    -- File icons
    icon_neutral = "#acabb9",
    icon_red = "#f0afb6",
    icon_copper = "#bf8f7b",
    icon_orange = "#ebbd96",
    icon_yellow = "#ecd7b2",
    icon_green = "#cadbb8",
    icon_cyan = "#b3dce0",
    icon_blue = "#b5cfee",
    icon_purple = "#d5bfee",
    icon_pink = "#e3b7d2",

    -- Honey and peach retain their warm pigment. Blue calls separate from mint strings,
    -- while rose-red fields gain pigment, not brightness, and retain diff-surface contrast.
    -- Syntax brightness stays independent of stronger state, ANSI and icon inks.
    syntax_boolean = "#bfa593",
    syntax_comment = "#9fa3b0",
    syntax_doc_comment = "#9fa3b0",
    syntax_function = "#91b0ce",
    syntax_type = "#c6b48e",
    syntax_keyword = "#b29fce",
    syntax_namespace = "#c699a2",
    syntax_primary = "#c5c6c9",
    syntax_property = "#c699a2",
    syntax_punctuation = "#9fa3b0",
    syntax_punctuation_bracket = "#9fa3b0",
    syntax_punctuation_special = "#bfa593",
    syntax_string = "#94b8a5",
    predictive = "#535969",

    -- Git Diff / Diagnostics
    diff_add_bg = "#2c3337",
    diff_add_emphasis = "#30383b",
    diff_change_bg = "#30313f",
    diff_text_bg = "#393849",
    diff_delete_bg = "#38303b",
    diff_delete_emphasis = "#3d333e",
    hint = "#95bbc9",
    hint_bg = "#303542",
    warn_bg = "#3c3639",
})

M.mesa = complete_palette({
    -- Nearly neutral violet-gray paper stays quieter and less tinted than Opal's lilac.
    -- Carry the cool undertone through raised surfaces instead of retaining clay-colored panels.
    bg = "#f2f1f3",
    fg = "#535051",
    text = "#423d47",
    muted = "#5f5964",
    placeholder = "#817988",
    active_line = "#ecebef",
    line_number = "#766f7d",
    active_line_number = "#423d47",
    indent_guide = "#d3cbd5",
    border = "#89818d",
    border_variant = "#c7bdc9",
    border_focused = "#2f6271",
    accent = "#2f6271",
    surface = "#ecebef",
    surface_alt = "#e9e7ed",
    element_hover = "#ecebef",
    element_active = "#e9e7ed",
    selection_bg = "#766878",
    selection_fg = "#fffaff",
    on_accent = "#fbf8fa",

    -- Semantic states: darker mixtures retain identity and text contrast.
    error = "#89455f",
    warning = "#7d521e",
    success = "#43615a",
    info = "#306077",

    -- Terminal / Base 16 Palette
    black = "#423d47",
    bright_black = "#58515d",
    dim_black = "#706976",
    red = "#974c68",
    bright_red = "#a33d66",
    dim_red = "#7d3f56",
    green = "#4b6d65",
    bright_green = "#3f685f",
    dim_green = "#3d5b55",
    yellow = "#80541f",
    bright_yellow = "#8c4e19",
    dim_yellow = "#684519",
    blue = "#356a83",
    bright_blue = "#286782",
    dim_blue = "#2b576c",
    magenta = "#6c538b",
    bright_magenta = "#764b94",
    dim_magenta = "#594573",
    cyan = "#356f80",
    bright_cyan = "#286c7e",
    dim_cyan = "#2b5b69",
    white = "#58515d",
    bright_white = "#423d47",
    dim_white = "#706976",

    -- File icons
    icon_neutral = "#5f5964",
    icon_red = "#a34353",
    icon_copper = "#874737",
    icon_orange = "#a65b2b",
    icon_yellow = "#8a6d14",
    icon_green = "#527238",
    icon_cyan = "#317583",
    icon_blue = "#3d6d9c",
    icon_purple = "#79559b",
    icon_pink = "#9c4b80",

    -- Deeper violet keywords separate from lighter berry fields and clear jade strings.
    -- Blue calls and cool paper keep ochre a local accent rather than the cast of the whole editor.
    -- Diagnostic, success, ANSI and icon inks remain independent.
    syntax_boolean = "#6f5470",
    syntax_comment = "#5e6069",
    syntax_doc_comment = "#5e6069",
    syntax_function = "#3c5e76",
    syntax_type = "#7d521e",
    syntax_keyword = "#5f4a81",
    syntax_namespace = "#815071",
    syntax_primary = "#535051",
    syntax_property = "#815071",
    syntax_punctuation = "#5f5965",
    syntax_punctuation_bracket = "#5f5964",
    syntax_punctuation_special = "#6f5470",
    syntax_string = "#326550",
    predictive = "#817988",

    -- Git Diff / Diagnostics
    diff_add_bg = "#e9eee9",
    diff_add_emphasis = "#e4e9e5",
    diff_change_bg = "#e6dfe4",
    diff_text_bg = "#dadce7",
    diff_delete_bg = "#f7ebf1",
    diff_delete_emphasis = "#f1e5eb",
    hint_bg = "#d9e4e7",
    warn_bg = "#e9ded1",
})

M.schema_order = { "dusk", "opal", "mira", "mesa" }
M.schemas = {
    dusk = {
        appearance = "dark",
        colors = M.dusk,
        colorscheme = "flume-dusk",
        display_name = "Dusk",
        integration_name = "flume-dusk",
        suffix = "-dusk",
    },
    opal = {
        appearance = "light",
        colors = M.opal,
        colorscheme = "flume-opal",
        display_name = "Opal",
        integration_name = "flume-opal",
        suffix = "-opal",
    },
    mira = {
        appearance = "dark",
        colors = M.mira,
        colorscheme = "flume-mira",
        display_name = "Mira",
        integration_name = "flume-mira",
        suffix = "-mira",
    },
    mesa = {
        appearance = "light",
        colors = M.mesa,
        colorscheme = "flume-mesa",
        display_name = "Mesa",
        integration_name = "flume-mesa",
        suffix = "-mesa",
    },
}

-- Opal reserves its stronger lilac for the current row rather than the whole statusline.
function M.statusline_bg(schema, colors)
    return (schema == "opal" or colors == M.opal) and colors.surface or colors.surface_alt
end

function M.resolve(schema)
    schema = schema or "dusk"
    assert(M.schemas[schema], "Unknown Flume schema: " .. tostring(schema))
    return schema
end

function M.get(schema)
    return M.schemas[M.resolve(schema)]
end

return M
