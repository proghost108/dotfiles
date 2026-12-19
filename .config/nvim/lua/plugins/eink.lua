local eink = {
  bg = "#0a0a0a",
  surface = "#141414",
  hover = "#222220",
  border = "#363632",
  divider = "#252522",
  fg = "#eaeae4",
  fg_soft = "#d0d0c8",
  fg_mid = "#b4b4ac",
  muted = "#8a8a83",
  dim = "#565651",
}

local lualine_eink = {
  normal = {
    a = { bg = eink.fg, fg = eink.bg, gui = "bold" },
    b = { bg = eink.surface, fg = eink.fg },
    c = { bg = eink.bg, fg = eink.muted },
  },
  insert = {
    a = { bg = eink.fg_soft, fg = eink.bg, gui = "bold" },
    b = { bg = eink.surface, fg = eink.fg },
    c = { bg = eink.bg, fg = eink.muted },
  },
  visual = {
    a = { bg = eink.fg_mid, fg = eink.bg, gui = "bold" },
    b = { bg = eink.surface, fg = eink.fg },
    c = { bg = eink.bg, fg = eink.muted },
  },
  replace = {
    a = { bg = eink.muted, fg = eink.bg, gui = "bold" },
    b = { bg = eink.surface, fg = eink.fg },
    c = { bg = eink.bg, fg = eink.muted },
  },
  command = {
    a = { bg = eink.muted, fg = eink.bg, gui = "bold" },
    b = { bg = eink.surface, fg = eink.fg },
    c = { bg = eink.bg, fg = eink.muted },
  },
  inactive = {
    a = { bg = eink.bg, fg = eink.dim, gui = "bold" },
    b = { bg = eink.bg, fg = eink.dim },
    c = { bg = eink.bg, fg = eink.dim },
  },
}

return {
  -- Override tokyonight palette & highlights into a strict e-ink monochrome theme
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      style = "night",
      cache = false,
      terminal_colors = true,
      styles = {
        comments = { italic = true },
        keywords = { bold = true },
        functions = {},
        variables = {},
        sidebars = "dark",
        floats = "dark",
      },
      on_colors = function(c)
        c.bg = eink.bg
        c.bg_dark = eink.bg
        c.bg_dark1 = eink.bg
        c.bg_float = eink.bg
        c.bg_popup = eink.surface
        c.bg_sidebar = eink.bg
        c.bg_statusline = eink.bg
        c.bg_highlight = eink.surface
        c.bg_visual = eink.hover
        c.bg_search = eink.fg
        c.black = eink.bg
        c.border = eink.border
        c.border_highlight = eink.border

        c.fg = eink.fg
        c.fg_dark = eink.fg_soft
        c.fg_float = eink.fg
        c.fg_sidebar = eink.muted
        c.fg_gutter = eink.dim
        c.comment = eink.dim
        c.dark3 = eink.dim
        c.dark5 = eink.muted
        c.terminal_black = eink.dim

        -- Map all chromatic slots onto the e-ink grayscale ramp
        c.blue = eink.fg
        c.blue0 = eink.hover
        c.blue1 = eink.fg_soft
        c.blue2 = eink.muted
        c.blue5 = eink.muted
        c.blue6 = eink.fg
        c.blue7 = eink.divider
        c.cyan = eink.fg_soft
        c.teal = eink.muted
        c.green = eink.fg_mid
        c.green1 = eink.fg_soft
        c.green2 = eink.muted
        c.yellow = eink.fg_mid
        c.orange = eink.fg_soft
        c.magenta = eink.fg
        c.magenta2 = eink.fg
        c.purple = eink.fg_soft
        c.red = eink.fg
        c.red1 = eink.fg

        c.error = eink.fg
        c.warning = eink.fg_mid
        c.info = eink.muted
        c.hint = eink.dim
        c.todo = eink.fg

        c.git = {
          add = eink.fg_soft,
          change = eink.muted,
          delete = eink.dim,
          ignore = eink.dim,
        }
        c.diff = {
          add = eink.surface,
          delete = eink.surface,
          change = eink.surface,
          text = eink.hover,
        }
        c.rainbow = {
          eink.divider,
          eink.divider,
          eink.divider,
          eink.divider,
          eink.divider,
          eink.divider,
          eink.divider,
          eink.divider,
        }
        c.terminal = {
          black = eink.bg,
          black_bright = eink.dim,
          red = eink.fg,
          red_bright = eink.fg,
          green = eink.fg_soft,
          green_bright = eink.fg,
          yellow = eink.fg_mid,
          yellow_bright = eink.fg_soft,
          blue = eink.fg_soft,
          blue_bright = eink.fg,
          magenta = eink.muted,
          magenta_bright = eink.fg_soft,
          cyan = eink.fg_mid,
          cyan_bright = eink.fg,
          white = eink.fg_soft,
          white_bright = eink.fg,
        }
      end,
      on_highlights = function(hl, c)
        -- Core canvas & floats
        hl.Normal = { fg = eink.fg, bg = eink.bg }
        hl.NormalNC = { fg = eink.fg_soft, bg = eink.bg }
        hl.NormalSB = { fg = eink.muted, bg = eink.bg }
        hl.SignColumn = { fg = eink.dim, bg = eink.bg }
        hl.FoldColumn = { fg = eink.dim, bg = eink.bg }
        hl.EndOfBuffer = { fg = eink.bg, bg = eink.bg }
        hl.WinSeparator = { fg = eink.divider, bg = eink.bg }
        hl.VertSplit = { fg = eink.divider, bg = eink.bg }

        hl.NormalFloat = { fg = eink.fg, bg = eink.bg }
        hl.FloatTitle = { fg = eink.fg, bg = eink.bg, bold = true }
        hl.FloatFooter = { fg = eink.muted, bg = eink.bg }
        hl.FloatBorder = { fg = eink.border, bg = eink.bg }

        -- Cursor, lines & selections
        hl.CursorLine = { bg = eink.surface }
        hl.ColorColumn = { bg = eink.surface }
        hl.CursorLineNr = { fg = eink.fg, bold = true }
        hl.LineNr = { fg = eink.dim }
        hl.Visual = { bg = eink.hover }
        hl.VisualNOS = { bg = eink.hover }
        hl.MatchParen = { fg = eink.fg, bg = eink.hover, bold = true, underline = true }

        -- Inverted paper search & completion selection
        hl.Search = { fg = eink.bg, bg = eink.fg, bold = true }
        hl.IncSearch = { fg = eink.bg, bg = eink.fg, bold = true }
        hl.CurSearch = { fg = eink.bg, bg = eink.fg, bold = true }
        hl.Substitute = { fg = eink.bg, bg = eink.fg, bold = true }

        hl.Pmenu = { fg = eink.fg, bg = eink.surface }
        hl.PmenuSel = { fg = eink.bg, bg = eink.fg, bold = true }
        hl.PmenuSbar = { bg = eink.surface }
        hl.PmenuThumb = { bg = eink.border }

        -- Blink.cmp
        hl.BlinkCmpMenu = { fg = eink.fg, bg = eink.surface }
        hl.BlinkCmpMenuBorder = { fg = eink.border, bg = eink.surface }
        hl.BlinkCmpMenuSelection = { fg = eink.bg, bg = eink.fg, bold = true }
        hl.BlinkCmpLabel = { fg = eink.fg }
        hl.BlinkCmpLabelMatch = { fg = eink.fg, bold = true, underline = true }
        hl.BlinkCmpLabelDeprecated = { fg = eink.dim, strikethrough = true }
        hl.BlinkCmpDoc = { fg = eink.fg, bg = eink.bg }
        hl.BlinkCmpDocBorder = { fg = eink.border, bg = eink.bg }
        hl.BlinkCmpGhostText = { fg = eink.dim, italic = true }

        -- Syntax hierarchy (pure e-ink grayscale contrast)
        hl.Comment = { fg = eink.dim, italic = true }
        hl["@comment"] = { fg = eink.dim, italic = true }
        hl.SpecialComment = { fg = eink.muted, italic = true }

        hl.Keyword = { fg = eink.fg, bold = true }
        hl.Statement = { fg = eink.fg, bold = true }
        hl.Conditional = { fg = eink.fg, bold = true }
        hl.Repeat = { fg = eink.fg, bold = true }
        hl["@keyword"] = { fg = eink.fg, bold = true }
        hl["@keyword.return"] = { fg = eink.fg, bold = true }
        hl["@keyword.function"] = { fg = eink.fg, bold = true }
        hl["@keyword.operator"] = { fg = eink.muted, bold = true }

        hl.Function = { fg = eink.fg }
        hl["@function"] = { fg = eink.fg }
        hl["@function.builtin"] = { fg = eink.fg_soft }
        hl["@function.method"] = { fg = eink.fg }

        hl.Identifier = { fg = eink.fg_soft }
        hl["@variable"] = { fg = eink.fg_soft }
        hl["@variable.parameter"] = { fg = eink.fg_mid, italic = true }
        hl["@property"] = { fg = eink.fg_soft }

        hl.Type = { fg = eink.fg_soft }
        hl.Structure = { fg = eink.fg_soft }
        hl["@type"] = { fg = eink.fg_soft }
        hl["@type.builtin"] = { fg = eink.muted }

        hl.String = { fg = eink.fg_mid }
        hl.Character = { fg = eink.fg_mid }
        hl["@string"] = { fg = eink.fg_mid }
        hl.Number = { fg = eink.fg_mid }
        hl.Float = { fg = eink.fg_mid }
        hl.Boolean = { fg = eink.fg, bold = true }
        hl.Constant = { fg = eink.fg_mid }
        hl["@constant"] = { fg = eink.fg_mid }

        hl.Operator = { fg = eink.muted }
        hl.Delimiter = { fg = eink.muted }
        hl["@operator"] = { fg = eink.muted }
        hl["@punctuation.delimiter"] = { fg = eink.muted }
        hl["@punctuation.bracket"] = { fg = eink.muted }
        hl.Special = { fg = eink.fg_soft }
        hl.PreProc = { fg = eink.muted, bold = true }
        hl.Title = { fg = eink.fg, bold = true }
        hl.Directory = { fg = eink.fg, bold = true }

        -- Diagnostics (distinct monochrome weights + undercurls)
        hl.DiagnosticError = { fg = eink.fg, bold = true }
        hl.DiagnosticWarn = { fg = eink.fg_mid }
        hl.DiagnosticInfo = { fg = eink.muted }
        hl.DiagnosticHint = { fg = eink.dim }
        hl.DiagnosticUnderlineError = { undercurl = true, sp = eink.fg }
        hl.DiagnosticUnderlineWarn = { undercurl = true, sp = eink.muted }
        hl.DiagnosticUnderlineInfo = { undercurl = true, sp = eink.dim }
        hl.DiagnosticUnderlineHint = { undercurl = true, sp = eink.divider }

        -- Snacks.nvim
        hl.SnacksDashboardHeader = { fg = eink.fg, bold = true }
        hl.SnacksDashboardIcon = { fg = eink.fg }
        hl.SnacksDashboardDesc = { fg = eink.fg_soft }
        hl.SnacksDashboardKey = { fg = eink.fg, bold = true }
        hl.SnacksDashboardFooter = { fg = eink.muted, italic = true }
        hl.SnacksDashboardDir = { fg = eink.dim }
        hl.SnacksDashboardSpecial = { fg = eink.muted }

        hl.SnacksIndent = { fg = eink.divider, nocombine = true }
        hl.SnacksIndentScope = { fg = eink.dim, nocombine = true }

        hl.SnacksPickerBorder = { fg = eink.border, bg = eink.bg }
        hl.SnacksPickerInputBorder = { fg = eink.border, bg = eink.bg }
        hl.SnacksPickerInputTitle = { fg = eink.fg, bg = eink.bg, bold = true }
        hl.SnacksPickerBoxTitle = { fg = eink.fg, bg = eink.bg, bold = true }
        hl.SnacksPickerListCursorLine = { bg = eink.surface }
        hl.SnacksPickerSelected = { fg = eink.fg, bold = true }
        hl.SnacksPickerMatch = { fg = eink.fg, bold = true, underline = true }

        -- Noice & WhichKey
        hl.NoiceCmdlinePopup = { fg = eink.fg, bg = eink.bg }
        hl.NoiceCmdlinePopupBorder = { fg = eink.border, bg = eink.bg }
        hl.NoiceCmdlinePopupTitle = { fg = eink.fg, bg = eink.bg, bold = true }
        hl.NoiceCmdlineIcon = { fg = eink.fg }
        hl.WhichKeyNormal = { fg = eink.fg, bg = eink.bg }
        hl.WhichKeyBorder = { fg = eink.border, bg = eink.bg }
        hl.WhichKey = { fg = eink.fg, bold = true }
        hl.WhichKeyDesc = { fg = eink.fg_soft }
        hl.WhichKeyGroup = { fg = eink.muted, bold = true }
        hl.WhichKeySeparator = { fg = eink.dim }
      end,
    },
  },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "tokyonight",
    },
  },

  -- Editorial monochrome Lualine matching Waybar/Quickshell
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      opts.options = vim.tbl_deep_extend("force", opts.options or {}, {
        theme = lualine_eink,
        section_separators = { left = "", right = "" },
        component_separators = { left = "│", right = "│" },
      })
    end,
  },

  -- E-ink Bufferline tabs
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        separator_style = "thin",
        indicator = { style = "underline" },
      },
      highlights = {
        fill = { bg = eink.bg },
        background = { fg = eink.dim, bg = eink.bg },
        tab = { fg = eink.dim, bg = eink.bg },
        tab_selected = { fg = eink.fg, bg = eink.surface, bold = true },
        buffer_visible = { fg = eink.muted, bg = eink.bg },
        buffer_selected = { fg = eink.fg, bg = eink.surface, bold = true, italic = false },
        indicator_selected = { fg = eink.fg, bg = eink.surface },
        separator = { fg = eink.divider, bg = eink.bg },
        separator_visible = { fg = eink.divider, bg = eink.bg },
        separator_selected = { fg = eink.border, bg = eink.surface },
        close_button = { fg = eink.dim, bg = eink.bg },
        close_button_visible = { fg = eink.muted, bg = eink.bg },
        close_button_selected = { fg = eink.fg, bg = eink.surface },
        modified = { fg = eink.muted, bg = eink.bg },
        modified_visible = { fg = eink.muted, bg = eink.bg },
        modified_selected = { fg = eink.fg, bg = eink.surface },
      },
    },
  },

  -- Clean minimal e-ink dashboard & borders in Snacks
  {
    "folke/snacks.nvim",
    opts = {
      dashboard = {
        preset = {
          header = [[
 ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
 ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
 ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
 ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
 ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
 ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]],
        },
      },
      notifier = {
        style = "compact",
      },
    },
  },

  {
    "folke/noice.nvim",
    opts = {
      presets = {
        lsp_doc_border = true,
      },
    },
  },

  {
    "folke/which-key.nvim",
    opts = {
      win = {
        border = "rounded",
      },
    },
  },
}
