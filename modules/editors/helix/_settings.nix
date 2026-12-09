{
  theme = "reactive";
  editor = {
    true-color = true;
    color-modes = true;
    cursorline = true;
    bufferline = "multiple";
    line-number = "relative";
    scrolloff = 6;
    # vim.hx pastes from the system clipboard, so yanks go there too.
    default-yank-register = "+";
    popup-border = "all";
    end-of-line-diagnostics = "disable";
    inline-diagnostics = {
      cursor-line = "hint";
      other-lines = "disable";
    };
    indent-guides.render = true;
    cursor-shape.insert = "bar";
    file-picker.hidden = false;
    lsp.display-progress-messages = true;
  };
}
