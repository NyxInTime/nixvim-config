{
  config,
  lib,
  pkgs,
  ...
}:
{
  extraPackages = with pkgs; [
    qt6.qtdeclarative
    dotnetCorePackages.sdk_10_0
    netcoredbg
    mono
  ];
  globals.mapleader = " ";
  imports = [
    ./nixvim/lsp.nix
    ./nixvim/globals.nix
    ./nixvim/keymaps.nix
  ];

  extraPlugins = with pkgs.vimPlugins; [
    (pkgs.vimUtils.buildVimPlugin {
      name = "ultimate-autopair";
      src = pkgs.fetchFromGitHub {
        owner = "altermo";
        repo = "ultimate-autopair.nvim";
        rev = "6b58234de921437836efe27714b2026ed2ee235a";
        hash = "sha256-JEL6ansTFn4930gz6i7zUyvCaSxHJImz8hdwoQmX7qM=";
      };
    })
    onedark-nvim
    catppuccin-nvim
    tokyonight-nvim
    kanagawa-nvim
    gruvbox-nvim
    rose-pine
  ];

  waylandSupport = true;
  # colorscheme
  plugins = {

    # fuzzy file finder
    telescope = {
      enable = true;
      settings = {
        defaults = {
          file_ignore_patterns = [
            # NOTE this uses lua pattern matching, not regex
            "^.git/"
            "^./.git/"
            "*.tscn$"
            "*.gd.uid$"
            "^target/"
            "^./target/"
            "^bin/"
            "^./bin/"
            "^obj/"
            "^./obj/"
          ];
        };
        pickers = {
          find_files = {
            hidden = true;
          };
          colorscheme = {
            enable_preview = true;
          };
        };

      };

      keymaps = {
        "<leader><leader>" = "find_files";
        "<leader>c" = "colorscheme";

      };
    };
    # auto format
    conform-nvim = {
      enable = true;
      settings = {
        format_on_save = {
          lsp_fallback = true;
          timeout_ms = 500;
        };
        formatters_by_ft = {
          qml = [ "qmlformat" ];
          cpp = [ "clang_format" ];
        };
      };
    };
    # treesitter does stuff
    treesitter = {
      enable = true;
      settings = {
        highlight.enable = true;
        ensure_installed = [ "c_sharp" ];
      };
    };
    # shows git changes
    gitsigns.enable = true;
    # autoclose brackets and tags
    ts-autotag.enable = true;
    # status bar and tab bar
    bufferline.enable = true;
    lualine.enable = true;
    # errors
    trouble.enable = true;
    # autocomplete
    blink-cmp = {
      enable = true;
      settings = {
        keymap = {
          "<Tab>" = [
            "select_next"
            "fallback"
          ];
          "<S-Tab>" = [
            "select_prev"
            "fallback"
          ];
          "<Enter>" = [
            "accept"
            "fallback"
          ];
          "<Up>" = [ "fallback" ];
          "<Down>" = [ "fallback" ];
        };
      };
    };

    highlight-colors.enable = true;

    transparent = {
      enable = true;
      settings = {
        extra_groups = [
          "BufferLineTabClose"
          "BufferLineBufferSelected"
          "BufferLineFill"
          "BufferLineBackground"
          "BufferLineSeparator"
          "BufferLineIndicatorSelected"
        ];
      };
    };
    wakatime.enable = true;
    godot.enable = true;

    statuscol = {
      enable = true;
      settings = {
        # Define the exact elements to show in the column
        relculright = true;
        segments = [
          {
            # Sign column (git signs, diagnostics, etc.)
            text = [ "%s" ];
            click = "v:lua.ScSa";
          }
          {
            # Absolute line numbers
            text = [ "%{%v:lua.string.format('%2d',v:lnum)%} " ];
            click = "v:lua.ScLa";
          }
          {
            # Relative line numbers
            text = [ "%{%v:relnum%} " ];
            click = "v:lua.ScLa";
          }
        ];
      };

    };
    neogen.enable = true;

    neotest = {
      enable = true;
      adapters = {
        java = {
          enable = true;
          settings = {
            incremental_build = true;
          };
        };
        dotnet.enable = true;
      };
    };

    neo-tree.enable = true;

    # Debugging (Breakpoints, Locals, Call Stack)
    dap = {
      enable = true;
      adapters.executables.coreclr = {
        command = "${pkgs.netcoredbg}/bin/netcoredbg";
        args = [ "--interpreter=vscode" ];
      };
      configurations.cs = [
        {
          type = "coreclr";
          name = "Launch - netcoredbg";
          request = "launch";
          program = {
            __raw = ''
              function()
                return vim.fn.input('Path to dll: ', vim.fn.getcwd() .. '/bin/Debug/', 'file')
              end
            '';
          };
        }
      ];
    };
    dap-ui.enable = true;
    dap-virtual-text.enable = true;

    todo-comments = {
      enable = true;
      settings = {
        merge_keywords = true;

        # 1. Match both uppercase and lowercase
        keywords = {
          TODO = {
            icon = " ";
            color = "info";
            alt = [ "todo" ];
          };
        };

        # 2. Buffer highlighting (Vim regex)
        # Matches "//TODO", "// TODO", "//todo", "// todo" (colon optional)
        highlight = {
          pattern = ''//\s*<(KEYWORDS)\s*:?'';
        };

        # 3. Search pickers like :TodoTelescope (Ripgrep regex)
        # Matches "//TODO", "// TODO", "//todo", "// todo" (colon optional)
        search = {
          pattern = ''//\s*\b(KEYWORDS)\b:?'';
        };
      };
    };
  };

  extraConfigLua = ''
    require('ultimate-autopair').setup({

    })

    vim.lsp.config('gdscript', {
      cmd = vim.lsp.rpc.connect('127.0.0.1', 6005),
      root_markers = {'project.godot', '.git'},
    })

    vim.lsp.enable('gdscript')

    local dap, dapui = require("dap"), require("dapui")
    dap.listeners.before.attach.dapui_config = function() dapui.open() end
    dap.listeners.before.launch.dapui_config = function() dapui.open() end
    dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
    dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

    -- Theme sync engine
    require("onedark").setup({
      style = "dark",
    })

    local theme_file = vim.fn.expand("~/.config/nvim-theme")
    local default_theme = "onedark"
    local is_applying = false

    local function apply_theme_from_file()
      if vim.fn.filereadable(theme_file) ~= 1 then
        pcall(vim.cmd.colorscheme, default_theme)
        return
      end

      local lines = vim.fn.readfile(theme_file)
      local theme = lines[1] and vim.trim(lines[1]) or ""

      if theme ~= "" and theme ~= vim.g.colors_name then
        is_applying = true
        pcall(vim.cmd.colorscheme, theme)
        is_applying = false
      end
    end

    apply_theme_from_file()

    vim.api.nvim_create_autocmd("ColorScheme", {
      callback = function(args)
        if is_applying then return end
        if args.match and args.match ~= "" then
          vim.fn.writefile({ args.match }, theme_file)
        end
      end,
    })

    local fs_event = vim.uv.new_fs_event()
    local function start_watcher()
      if vim.fn.filereadable(theme_file) ~= 1 then
        vim.fn.writefile({ vim.g.colors_name or default_theme }, theme_file)
      end

      fs_event:start(theme_file, {}, vim.schedule_wrap(function(err)
        if not err then
          apply_theme_from_file()
          fs_event:stop()
          start_watcher()
        end
      end))
    end

    start_watcher()
  '';

  diagnostic = {
    settings = {
      virtual_lines = {
        current_line = true;
      };
      update_in_insert = false;
    };
  };
  extraConfigLuaPre = ''
    local orig_set_extmark = vim.api.nvim_buf_set_extmark
    vim.api.nvim_buf_set_extmark = function(buf, ns_id, line, col, opts)
      if opts and opts.end_col and vim.api.nvim_buf_is_valid(buf) then
        local target_line = opts.end_line or line
        local lines = vim.api.nvim_buf_get_lines(buf, target_line, target_line + 1, false)
        local max_col = lines[1] and #lines[1] or 0
        if opts.end_col > max_col then
          opts = vim.tbl_extend("force", opts, { end_col = max_col })
        end
        if col > max_col then
          col = max_col
        end
      end
      return orig_set_extmark(buf, ns_id, line, col, opts)
    end
  '';
}
