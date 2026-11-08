-- Plugin : nvim-treesitter (Gestionnaire de parseurs syntaxiques)
-- Utilise le moteur d'analyse natif de Neovim 0.12 pour des performances maximales sans aucun bug

vim.env.CC = "gcc"

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "master",
  build = ":TSUpdate",
  lazy = false,
  priority = 1000,
  init = function()
    -- Correctif de compatibilité Neovim 0.12+ :
    -- Dans Neovim 0.12, le moteur de requêtes peut transmettre une table { TSNode }
    -- au lieu d'un nœud unique TSNode, provoquant "attempt to call method 'range' (a nil value)".
    local orig_get_range = vim.treesitter.get_range
    vim.treesitter.get_range = function(node, source, metadata)
      if type(node) == "table" and node[1] then
        node = node[1]
      end
      return orig_get_range(node, source, metadata)
    end

    local orig_get_node_text = vim.treesitter.get_node_text
    vim.treesitter.get_node_text = function(node, source, opts)
      if type(node) == "table" and node[1] then
        node = node[1]
      end
      return orig_get_node_text(node, source, opts)
    end
  end,
  opts = {
    highlight = {
      enable = false, -- Désactivé au profit du highlighter natif Neovim 0.12 (sans bug de range)
    },
    indent = { enable = true },
    ensure_installed = {
      "javascript",
      "tsx",
      "typescript",
      "html",
      "css",
      "lua",
      "json",
      "markdown",
    },
    auto_install = true,
  },
  config = function(_, opts)
    require("nvim-treesitter.install").compilers = { "gcc" }

    -- Sécurisation des directives nvim-treesitter pour Neovim 0.12
    local query = require("vim.treesitter.query")
    local function unwrap(n)
      return type(n) == "table" and n[1] or n
    end
    local query_opts = { force = true, all = false }

    query.add_directive("set-lang-from-info-string!", function(match, _, bufnr, pred, metadata)
      local node = unwrap(match[pred[2]])
      if not node then return end
      local alias = vim.treesitter.get_node_text(node, bufnr):lower()
      local match_ft = vim.filetype.match({ filename = "a." .. alias })
      metadata["injection.language"] = match_ft or alias
    end, query_opts)

    query.add_directive("downcase!", function(match, _, bufnr, pred, metadata)
      local id = pred[2]
      local node = unwrap(match[id])
      if not node then return end
      local text = vim.treesitter.get_node_text(node, bufnr, { metadata = metadata[id] }) or ""
      if not metadata[id] then metadata[id] = {} end
      metadata[id].text = string.lower(text)
    end, query_opts)

    require("nvim-treesitter.configs").setup(opts)

    -- Activer le surlignage syntaxique natif Neovim 0.12 sur chaque fichier
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("NativeTreesitterHighlight", { clear = true }),
      callback = function()
        pcall(vim.treesitter.start)
      end,
    })
  end,
}
