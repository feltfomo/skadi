# shared shortcuts use mango's key choices; native compositor logic stays in its own config.
# see bindings.md for actions, groups, workspace slots and native bindings.
{
  lib,
  hostName ? "khion",
}:
let
  inherit (import ./_bindings.nix { inherit lib; }) keys actions;
  # umbriel's pads are named in its config.toml, which also says what each one launches.
  scratchpad =
    {
      name,
      appId,
      command,
      umbrielPad,
    }:
    keys.native {
      hyprland.exec = "pypr-client toggle ${name}";
      mango = {
        command = "toggle_named_scratchpad";
        arguments = [
          appId
          "none"
          command
        ];
      };
      umbriel.action = "scratchpad-toggle ${umbrielPad}";
    };
in
keys.define {
  # workspace binds
  workspaceRouting = {
    hyprland = {
      banks = lib.optionals (hostName == "khion") [
        {
          output = "DP-1";
          first = 1;
          count = 10;
        }
        {
          output = "DP-2";
          first = 11;
          count = 10;
        }
      ];
    };
    mango = {
      count = 9;
    };
    umbriel = {
      count = 10;
    };
  };

  bindings = [
    (keys.bind {
      chord = "SUPER + Tab";
      targets = [
        "mango"
        "umbriel"
      ];
      action = keys.native {
        mango.command = "toggleoverview";
        umbriel.action = "overview-toggle";
      };
    })
    # umbriel's window spread lays every window out flat, beside its workspace overview
    (keys.bind {
      chord = "SUPER + SHIFT + Tab";
      targets = [ "umbriel" ];
      action = keys.native { umbriel.action = "overview-toggle spread"; };
    })
    # mango has only nine tags, so slot ten skips it
    (keys.bind {
      chord = "SUPER + SHIFT + 0";
      targets = [
        "hyprland"
        "umbriel"
      ];
      action = actions.workspace.moveToSlot 10;
    })
    (keys.bind {
      chord = "SUPER + CTRL + 0";
      targets = [
        "hyprland"
        "umbriel"
      ];
      action = actions.workspace.followToSlot 10;
    })
    (keys.bind {
      chord = "SUPER + 0";
      targets = [
        "hyprland"
        "umbriel"
      ];
      action = actions.workspace.selectSlot 10;
    })
    (keys.bind "SUPER + comma" (
      # the shell owns this window, and it can reopen a hidden one behind pypr's back
      keys.native {
        hyprland.exec = "noctalia msg settings-toggle";
        mango = {
          command = "toggle_named_scratchpad";
          arguments = [
            "dev.noctalia.Noctalia"
            "none"
            "noctalia msg settings-open"
          ];
        };
        umbriel.exec = "noctalia msg settings-toggle";
      }
    ))

    (keys.bind "SUPER + Page_Down" (actions.workspace.step "down"))
    (keys.bind "SUPER + Page_Up" (actions.workspace.step "up"))

    # audio binds
    (keys.bind [ "SUPER + SHIFT + comma" "SUPER + SHIFT + minus" ] (
      actions.exec "noctalia msg volume-down"
    ))
    (keys.bind [ "SUPER + SHIFT + period" "SUPER + SHIFT + equal" ] (
      actions.exec "noctalia msg volume-up"
    ))

    # wallpaper binds
    (keys.bind "SUPER + SHIFT + w" (actions.exec "noctalia msg panel-toggle noctalia/mpvpaper:picker"))
    (keys.bind "SUPER + w" (actions.exec "noctalia msg panel-toggle wallpaper"))

    # layout binds
    (keys.bind "SUPER + CTRL + d" (actions.layout.select "dwindle"))
    (keys.bind {
      chord = "SUPER + CTRL + o";
      targets = [
        "hyprland"
        "mango"
      ];
      action = actions.layout.select "monocle";
    })
    # umbriel has no monocle layout; a tabbed column is the nearest thing
    (keys.bind {
      chord = "SUPER + CTRL + o";
      targets = [ "umbriel" ];
      action = keys.native { umbriel.action = "column-toggle-tabbed"; };
    })
    (keys.bind "SUPER + CTRL + m" (actions.layout.select "master"))

    # general shell binds i guess idk
    (keys.bind "SUPER + Space" (
      # pinax has adapters for hyprland and umbriel only
      keys.native {
        hyprland.exec = "pinax toggle launcher";
        mango.exec = "noctalia msg panel-toggle launcher";
        umbriel.exec = "pinax toggle launcher";
      }
    ))
    (keys.bind "SUPER + c" (
      keys.native {
        hyprland.exec = "pinax toggle clipboard";
        mango.exec = "noctalia msg panel-toggle clipboard";
        umbriel.exec = "pinax toggle clipboard";
      }
    ))
    (keys.bind "ALT + Tab" (actions.exec "noctalia msg window-switcher"))

    # screenshot sutff
    (keys.bind "Print" (actions.exec "noctalia msg screenshot-region"))
    (keys.bind "SUPER + a" (actions.exec "noctalia msg annotate"))

    # scroller binds
    (keys.bind {
      chord = "SUPER + CTRL + v";
      targets = [
        "hyprland"
        "mango"
      ];
      action = actions.layout.select "vertical-scroller";
    })
    (keys.bind "SUPER + CTRL + s" (actions.layout.select "scroller"))
    (keys.bind "SUPER + ALT + d" (actions.scroll.columnWidth 0.5))
    (keys.bind "SUPER + ALT + f" (actions.scroll.columnWidth 1.0))

    # scratchpads
    (keys.bind "SUPER + s" (scratchpad {
      name = "spotify";
      appId = "spotify";
      command = "spotify";
      umbrielPad = "spotify";
    }))
    # umbriel's files pad opens luciole
    (keys.bind "SUPER + e" (scratchpad {
      name = "thunar";
      appId = "thunar";
      command = "thunar";
      umbrielPad = "files";
    }))

    # window management binds
    (keys.bind "SUPER + SHIFT + f" actions.window.fullscreen)
    # umbriel moves and resizes with super and the mouse on its own, and a bind on those buttons replaces that
    (keys.bind {
      chord = "SUPER + mouse:right";
      targets = [
        "hyprland"
        "mango"
      ];
      action = actions.window.resize;
    })
    (keys.bind {
      chord = "SUPER + mouse:left";
      targets = [
        "hyprland"
        "mango"
      ];
      action = actions.window.drag;
    })
    (keys.bind "SUPER + v" actions.window.floating)
    (keys.bind "SUPER + f" actions.window.maximize)
    (keys.bind "SUPER + r" actions.session.reload)
    (keys.bind "SUPER + q" actions.window.close)
    (keys.bind "SUPER + m" actions.session.quit)

    # app binds
    (keys.bind {
      chord = "SUPER + d";
      targets = [
        "hyprland"
        "umbriel"
      ];
      action = actions.exec "pinax toggle windows";
    })
    (keys.bind "SUPER + t" (actions.exec "kitty"))
  ];

  # binds for directional window movement
  groups = [
    (keys.directions {
      modifiers = [
        "SUPER"
        "SHIFT"
        "ALT"
      ];
      keys = [
        "arrows"
        "vim"
      ];
      action = actions.monitor.move;
    })
    (keys.directions {
      modifiers = [
        "SUPER"
        "ALT"
      ];
      keys = [
        "arrows"
        "vim"
      ];
      action = actions.window.swap;
    })
    (keys.directions {
      modifiers = [
        "SUPER"
        "CTRL"
      ];
      directions = [
        "right"
        "left"
      ];
      keys = [
        "arrows"
        "vim"
      ];
      action = actions.monitor.focus;
    })
    (keys.directions {
      modifiers = [ "SUPER" ];
      keys = [
        "arrows"
        "vim"
      ];
      action = actions.window.focus;
    })

    # binds for workspaces
    (keys.numbered {
      modifiers = [
        "SUPER"
        "SHIFT"
      ];
      numbers = lib.range 1 9;
      action = actions.workspace.moveToSlot;
    })
    (keys.numbered {
      modifiers = [
        "SUPER"
        "CTRL"
      ];
      numbers = lib.range 1 9;
      action = actions.workspace.followToSlot;
    })
    (keys.numbered {
      modifiers = [ "SUPER" ];
      numbers = lib.range 1 9;
      action = actions.workspace.selectSlot;
    })
  ];
}
