{ config, pkgs, lib, ... }:

let
  orbitPython = pkgs.python3.withPackages (ps: [
    ps.pygobject3
    ps.pillow
  ]);

  orbitTypelibPath = lib.makeSearchPath "lib/girepository-1.0" (
    [
      pkgs.gtk4
      pkgs.libadwaita
      pkgs.gtk4-layer-shell
      pkgs.pango.out
      pkgs.gdk-pixbuf
      pkgs.graphene
      pkgs.glib.out
      pkgs.gobject-introspection
    ]
    ++ lib.optionals (pkgs ? vte-gtk4) [ pkgs.vte-gtk4 ]
    ++ lib.optionals (!(pkgs ? vte-gtk4) && (pkgs ? vte)) [ pkgs.vte ]
  );

  orbitFilesSrc = ../../orbit/orbit-files;
  orbitSuiteSrc = ../../orbit/orbit-suite;

  mkOrbitApp = { name, module, src, preloadLayerShell ? false }:
    pkgs.writeShellScriptBin name ''
      export GI_TYPELIB_PATH="${orbitTypelibPath}''${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"
      export PYTHONPATH="${src}''${PYTHONPATH:+:$PYTHONPATH}"
      ${lib.optionalString preloadLayerShell ''
        export LD_PRELOAD="${pkgs.gtk4-layer-shell}/lib/libgtk4-layer-shell.so''${LD_PRELOAD:+:$LD_PRELOAD}"
      ''}
      exec ${orbitPython}/bin/python3 -m ${module} "$@"
    '';

  orbit-files = mkOrbitApp {
    name = "orbit-files";
    module = "orbit_files";
    src = orbitFilesSrc;
  };
  orbit-term = mkOrbitApp {
    name = "orbit-term";
    module = "orbit_suite.term";
    src = orbitSuiteSrc;
  };
  orbit-edit = mkOrbitApp {
    name = "orbit-edit";
    module = "orbit_suite.edit";
    src = orbitSuiteSrc;
  };
  orbit-view = mkOrbitApp {
    name = "orbit-view";
    module = "orbit_suite.view";
    src = orbitSuiteSrc;
  };
  orbit-launch = mkOrbitApp {
    name = "orbit-launch";
    module = "orbit_suite.launch";
    src = orbitSuiteSrc;
  };
  orbit-theme = mkOrbitApp {
    name = "orbit-theme";
    module = "orbit_suite.theme";
    src = orbitSuiteSrc;
  };
  orbit-shot = mkOrbitApp {
    name = "orbit-shot";
    module = "orbit_suite.shot";
    src = orbitSuiteSrc;
  };
  orbit-shell = mkOrbitApp {
    name = "orbit-shell";
    module = "orbit_suite.shell";
    src = orbitSuiteSrc;
    preloadLayerShell = true;
  };

  orbit-nvim-cli = pkgs.writeShellScriptBin "orbit-nvim-cli" ''
    export NVIM_APPNAME="nvim-hyprland"
    exec ${pkgs.neovim}/bin/nvim "$@"
  '';

  orbit-nvim = pkgs.writeShellScriptBin "orbit-nvim" ''
    export NVIM_APPNAME="nvim-hyprland"
    if [[ "''${1:-}" == "--hyprland" ]]; then
      shift
      exec ${orbit-term}/bin/orbit-term --title "Orbit Neovim (LazyVim)" -e ${pkgs.neovim}/bin/nvim "$HOME/.config/hypr/hyprland.conf" "$@"
    fi
    exec ${orbit-term}/bin/orbit-term --title "Orbit Neovim (LazyVim)" -e ${pkgs.neovim}/bin/nvim "$@"
  '';
in
{
  home.packages = with pkgs; [
    orbit-files
    orbit-term
    orbit-edit
    orbit-view
    orbit-launch
    orbit-theme
    orbit-shot
    orbit-shell
    orbit-nvim
    orbit-nvim-cli
    neovim
    gcc
    tree-sitter
    starship
    swaybg
    hyprpaper
    dracula-theme
    papirus-icon-theme
    gtk4
    libadwaita
    gtk4-layer-shell
    playerctl
    brightnessctl
    ripgrep
    fd
    fzf
  ]
  ++ lib.optionals (pkgs ? vte-gtk4) [ pkgs.vte-gtk4 ];

  # Isolated LazyVim configuration (NVIM_APPNAME=nvim-hyprland)
  xdg.configFile."nvim-hyprland" = {
    source = ../../orbit/nvim-hyprland;
    recursive = true;
  };

  # Dracula Starship prompt
  xdg.configFile."starship.toml".text = ''
    format = """
    [](fg:#bd93f9)\
    $os\
    $username\
    [](bg:#44475a fg:#bd93f9)\
    $directory\
    [](fg:#44475a bg:#282a36)\
    $git_branch\
    $git_status\
    [](fg:#282a36)\
    $character"""

    [os]
    disabled = false
    style = "bg:#bd93f9 fg:#282a36 bold"
    [os.symbols]
    NixOS = " "

    [username]
    show_always = true
    style_user = "bg:#bd93f9 fg:#282a36 bold"
    format = "[$user ]($style)"

    [directory]
    style = "bg:#44475a fg:#f8f8f2 bold"
    format = "[ $path ]($style)"
    truncation_length = 3

    [git_branch]
    symbol = ""
    style = "bg:#282a36 fg:#ff79c6 bold"
    format = "[ $symbol $branch ]($style)"

    [git_status]
    style = "bg:#282a36 fg:#50fa7b"
    format = "[$all_status$ahead_behind]($style)"

    [character]
    success_symbol = "[❯](bold #50fa7b)"
    error_symbol = "[❯](bold #ff5555)"
  '';

  # Orbit Desktop application entries
  xdg.desktopEntries = {
    "dev.orbit.Files" = {
      name = "Orbit Files";
      comment = "Modern GTK 4 + Libadwaita File Manager";
      exec = "orbit-files %U";
      icon = "system-file-manager";
      terminal = false;
      categories = [ "System" "FileTools" "FileManager" ];
      mimeType = [ "inode/directory" ];
    };
    "dev.orbit.Term" = {
      name = "Orbit Term";
      comment = "Multi-tab GTK 4 + VTE 4 Terminal Emulator";
      exec = "orbit-term";
      icon = "utilities-terminal";
      terminal = false;
      categories = [ "System" "TerminalEmulator" ];
    };
    "dev.orbit.Edit" = {
      name = "Orbit Neovim (LazyVim)";
      comment = "Isolated LazyVim Editor in Orbit Term";
      exec = "orbit-nvim %F";
      icon = "nvim";
      terminal = false;
      categories = [ "Utility" "TextEditor" "Development" ];
    };
    "dev.orbit.View" = {
      name = "Orbit View";
      comment = "Lightweight GTK 4 Image Viewer";
      exec = "orbit-view %F";
      icon = "image-x-generic";
      terminal = false;
      categories = [ "Graphics" "Viewer" ];
    };
    "dev.orbit.Launch" = {
      name = "Orbit Launch";
      comment = "Fast Fuzzy App Launcher & Calculator";
      exec = "orbit-launch";
      icon = "launch";
      terminal = false;
      categories = [ "Utility" ];
    };
    "dev.orbit.Theme" = {
      name = "Orbit Theme";
      comment = "Dynamic Wallpaper & Dracula Palette Manager";
      exec = "orbit-theme";
      icon = "preferences-desktop-wallpaper";
      terminal = false;
      categories = [ "Settings" "DesktopSettings" ];
    };
    "dev.orbit.Shot" = {
      name = "Orbit Shot";
      comment = "Wayland/Hyprland Screenshot Utility (Region, Window, Monitor, Annotate)";
      exec = "orbit-shot";
      icon = "applets-screenshooter";
      terminal = false;
      categories = [ "Graphics" "Utility" ];
    };
  };
}
