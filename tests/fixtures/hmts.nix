{
  home.file."probe.lua".text = ''
    local home_value = 1
  '';

  xdg = {
    configFile."nested.lua" = {
      text = ''
        local nested_value = 2
      '';
    };
  };

  programs.zsh.initContent = ''
    echo hmts_shell
  '';

  programs.firefox.profiles.${profile}.userContent = ''
    body { color: red; }
  '';

  # tree-sitter-ssh_config parses a trailing whitespace-only line as ERROR, so the closing '' stays
  # at column 0.
  programs.ssh.extraConfig = ''
    Host hmts-test
      User test
'';

  programs.nixvim.plugins.example.luaConfig.pre = ''
    local nixvim_value = 3
  '';

  annotated = /* lua */ ''
    local annotated_value = 4
  '';

  home.file."${name}.lua".text = ''
    dynamic_filename_content
  '';

  ordinary = "ordinary_string";
}
