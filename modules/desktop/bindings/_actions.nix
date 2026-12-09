{ lib }:
let
  check =
    condition: message: value:
    assert lib.assertMsg condition "bindings: ${message}";
    value;
  text = value: builtins.isString value && value != "";
  hasOnly =
    allowed: value:
    builtins.isAttrs value && lib.subtractLists allowed (builtins.attrNames value) == [ ];
  fields =
    label: allowed: value:
    check (hasOnly allowed value) "unknown or malformed ${label} fields" value;
  positive = value: builtins.isInt value && value > 0;
  unique = values: builtins.length values == builtins.length (lib.unique values);
  lua = lib.generators.toLua { multiline = false; };
  # renders one text line per entry, longest first; the order sets no priority, it only keeps output stable.
  textLines =
    render: entries:
    lib.concatStringsSep "\n" (
      lib.sort (a: b: builtins.stringLength a > builtins.stringLength b) (
        map (entry: render entry.chord entry.action) entries
      )
    );
  line =
    value:
    text value && !lib.hasInfix "\n" value && !lib.hasInfix "\r" value && !lib.hasInfix "," value;
  action = kind: arguments: {
    _type = "binding-action";
    inherit kind arguments;
  };

  directionKeys = {
    right = {
      arrows = "Right";
      vim = "l";
    };
    left = {
      arrows = "Left";
      vim = "h";
    };
    down = {
      arrows = "Down";
      vim = "j";
    };
    up = {
      arrows = "Up";
      vim = "k";
    };
  };
  direction =
    kind: value:
    check (builtins.isString value && builtins.hasAttr value directionKeys) "invalid direction" (
      action kind value
    );
  slot =
    kind: value: check (positive value) "workspace slot must be a positive integer" (action kind value);

  # a target missing from an entry has no equivalent, so a bind using it has to leave that target out.
  layouts = {
    # umbriel sets a workspace's scroll axis in config, with no action to change it at runtime.
    vertical-scroller = {
      mango = "vertical_scroller";
      hyprland = {
        name = "scrolling";
        direction = "down";
      };
    };
    scroller = {
      mango = "scroller";
      hyprland = {
        name = "scrolling";
        direction = "right";
      };
      umbriel = "scrolling";
    };
    dwindle = {
      mango = "dwindle";
      hyprland = {
        name = "dwindle";
        direction = "right";
      };
      umbriel = "dwindle";
    };
    monocle = {
      mango = "monocle";
      hyprland = {
        name = "monocle";
        direction = "right";
      };
    };
    master = {
      mango = "tile";
      hyprland = {
        name = "master";
        direction = "right";
      };
      umbriel = "master";
    };
  };
  layoutFor =
    target: name:
    check (builtins.hasAttr target layouts.${name})
      "${target} has no ${name} layout; leave ${target} out of this bind's targets"
      layouts.${name}.${target};

  mouseButtons = {
    "mouse:middle" = {
      mango = "btn_middle";
      hyprland = "mouse:274";
      umbriel = "MouseMiddle";
    };
    "mouse:right" = {
      mango = "btn_right";
      hyprland = "mouse:273";
      umbriel = "MouseRight";
    };
    "mouse:left" = {
      mango = "btn_left";
      hyprland = "mouse:272";
      umbriel = "MouseLeft";
    };
  };
  chordKey = target: chord: if chord.isMouse then mouseButtons.${chord.key}.${target} else chord.key;

  hyprlandNative =
    value:
    check (hasOnly [ "exec" "lua" ] value && builtins.length (builtins.attrNames value) == 1)
      "a Hyprland native action needs exactly one of exec or lua"
      (
        if value ? exec then
          check (text value.exec) "Hyprland exec must be nonempty text" "hl.dsp.exec_cmd(${lua value.exec})"
        else
          check (text value.lua) "Hyprland lua must be a callback expression" value.lua
      );

  mangoArgument =
    value:
    let
      rendered = if builtins.isInt value || builtins.isFloat value then toString value else value;
    in
    check (
      builtins.isString rendered && (rendered == "" || line rendered)
    ) "Mango arguments cannot contain commas or newlines; use an executable script" rendered;
  mangoNative =
    value:
    check (hasOnly [ "exec" "command" "arguments" ] value) "unknown Mango native action field" (
      if value ? exec then
        check (
          builtins.attrNames value == [ "exec" ] && line value.exec
        ) "Mango exec must be a single command without commas or newlines" "spawn,${value.exec}"
      else
        let
          arguments = value.arguments or [ ];
        in
        check
          (
            text (value.command or null)
            && builtins.match "[a-zA-Z_][a-zA-Z0-9_]*" value.command != null
            && builtins.isList arguments
            && builtins.length arguments <= 5
          )
          "Mango native actions need a command and at most five arguments"
          (lib.concatStringsSep "," ([ value.command ] ++ map mangoArgument arguments))
    );

  # umbriel splits an action string into words itself, so an action is one line of its action syntax.
  umbrielNative =
    value:
    let
      singleLine = v: text v && !lib.hasInfix "\n" v && !lib.hasInfix "\r" v;
    in
    check (hasOnly [ "exec" "action" ] value && builtins.length (builtins.attrNames value) == 1)
      "an Umbriel native action needs exactly one of exec or action"
      (
        if value ? exec then
          check (singleLine value.exec) "Umbriel exec must be one line of command text" "spawn ${value.exec}"
        else
          check (singleLine value.action) "Umbriel action must be one line of action text" value.action
      );

  # each target renders every shared action kind it supports; a kind it lacks is an error naming it.
  targets = {
    hyprland = {
      native = hyprlandNative;
      actions = {
        exec = command: hyprlandNative { exec = command; };
        "window.focus" = value: "B.focus(${lua value})";
        "window.swap" = value: "B.swap(${lua value})";
        "window.maximize" = _: "B.maximize()";
        "window.fullscreen" = _: "hl.dsp.window.fullscreen()";
        "window.floating" = _: "hl.dsp.window.float()";
        "window.resize" = _: "hl.dsp.window.resize()";
        "window.drag" = _: "hl.dsp.window.drag()";
        "window.close" = _: "hl.dsp.window.close()";
        "monitor.focus" = value: "hl.dsp.focus({ monitor = ${lua value} })";
        "monitor.move" = value: "B.monitor_move(${lua value})";
        "workspace.select" = value: "B.workspace(${toString value}, ${lua "select"})";
        "workspace.move" = value: "B.workspace(${toString value}, ${lua "move"})";
        "workspace.follow" = value: "B.workspace(${toString value}, ${lua "follow"})";
        "workspace.step" = value: "B.workspace_step(${lua value})";
        layout =
          name:
          let
            selected = layoutFor "hyprland" name;
          in
          "B.layout(${lua selected.name}, ${lua selected.direction})";
        column-width = value: "B.column_width(${lua value})";
        "session.reload" = _: ''hl.dsp.exec_cmd("hyprctl reload")'';
        "session.quit" = _: "hl.dsp.exit()";
      };
      chord = chord: lib.concatStringsSep " + " (chord.modifiers ++ [ (chordKey "hyprland" chord) ]);
      routing =
        value:
        let
          hypr = {
            banks = [ ];
            first = 1;
            count = 10;
          }
          // fields "Hyprland routing" [ "banks" "first" "count" ] value;
          banks = map (
            bank:
            let
              data = fields "workspace bank" [ "output" "first" "count" ] bank;
            in
            check (
              text (data.output or null) && positive (data.first or null) && positive (data.count or null)
            ) "workspace banks need output, first and count" data
          ) hypr.banks;
          sorted = lib.sort (a: b: a.first < b.first) banks;
          disjoint =
            builtins.foldl'
              (state: bank: {
                end = bank.first + bank.count - 1;
                valid = state.valid && bank.first > state.end;
              })
              {
                end = 0;
                valid = true;
              }
              sorted;
        in
        check
          (
            builtins.isList hypr.banks
            && positive hypr.first
            && positive hypr.count
            && unique (map (bank: bank.output) banks)
            && disjoint.valid
          )
          "invalid Hyprland workspace routing, duplicate outputs or overlapping banks"
          (hypr // { inherit banks; });
      # an output without a bank uses the fallback range, so every bank and the fallback must fit a slot.
      slots =
        routing: builtins.foldl' (current: bank: lib.min current bank.count) routing.count routing.banks;
      file =
        routing: entries:
        "return function(B)\nB.configureRouting(${lua routing})\n"
        + textLines (chord: rendered: "hl.bind(${lua chord.rendered.hyprland}, ${rendered})") entries
        + "\nend\n";
    };

    mango = {
      native = mangoNative;
      actions = {
        exec = command: mangoNative { exec = command; };
        "window.focus" = value: "focusdir,${value}";
        "window.swap" = value: "exchange_client,${value}";
        "window.maximize" = _: "togglemaximizescreen";
        "window.fullscreen" = _: "togglefullscreen";
        "window.floating" = _: "togglefloating";
        "window.resize" = _: "moveresize,curresize";
        "window.drag" = _: "moveresize,curmove";
        "window.close" = _: "killclient";
        "monitor.focus" = value: "focusmon,${value}";
        "monitor.move" = value: "tagmon,${value},0";
        "workspace.select" = value: "view,${toString value},0";
        "workspace.move" = value: "tagsilent,${toString value}";
        "workspace.follow" = value: "tag,${toString value},0";
        "workspace.step" = value: if value == "up" then "viewtoleft,0" else "viewtoright,0";
        layout = name: "setlayout,${layoutFor "mango" name}";
        column-width = value: "set_proportion,${builtins.toJSON value}";
        "session.reload" = _: "reload_config";
        "session.quit" = _: "quit";
      };
      chord =
        chord:
        "${
          if chord.modifiers == [ ] then "NONE" else lib.concatStringsSep "+" chord.modifiers
        },${chordKey "mango" chord}";
      routing =
        value:
        let
          mango = {
            count = 9;
          }
          // fields "Mango routing" [ "count" ] value;
        in
        check (positive mango.count && mango.count <= 9) "Mango has at most nine tags" mango;
      slots = routing: routing.count;
      file =
        _: entries:
        "key_mode=default\n"
        + textLines (
          chord: rendered:
          "${if chord.isMouse then "mousebind" else "bind"}=${chord.rendered.mango},${rendered}"
        ) entries
        + "\n";
    };

    umbriel =
      let
        modifierNames = {
          SUPER = "Super";
          SHIFT = "Shift";
          CTRL = "Ctrl";
          ALT = "Alt";
        };
      in
      {
        native = umbrielNative;
        actions = {
          exec = command: umbrielNative { exec = command; };
          "window.focus" = value: "window-focus-${value}";
          "window.swap" = value: "window-swap-${value}";
          "window.maximize" = _: "window-toggle-maximize";
          "window.fullscreen" = _: "window-toggle-fullscreen";
          "window.floating" = _: "window-toggle-floating";
          "window.close" = _: "window-close";
          "monitor.focus" = value: "output-focus-${value}";
          "monitor.move" = value: "window-move-to-output-${value}";
          # an index without --output addresses the focused output's own workspaces.
          "workspace.select" = value: "workspace-switch --index ${toString value}";
          "workspace.move" = value: "window-move-to-workspace-silent --index ${toString value}";
          "workspace.follow" = value: "window-move-to-workspace --index ${toString value}";
          "workspace.step" = value: if value == "up" then "workspace-previous" else "workspace-next";
          layout = name: "workspace-set-layout ${layoutFor "umbriel" name}";
          column-width = value: "window-set-primary-extent ${builtins.toJSON value}";
          "session.reload" = _: "config-reload";
          # the bare action asks for confirmation on screen before it ends the session.
          "session.quit" = _: "session-quit";
        };
        # umbriel matches keysym names without regard to case, so the shared key names carry over.
        chord =
          chord:
          lib.concatStringsSep "+" (
            map (modifier: modifierNames.${modifier}) chord.modifiers ++ [ (chordKey "umbriel" chord) ]
          );
        routing =
          value:
          let
            umbriel = {
              count = 10;
            }
            // fields "Umbriel routing" [ "count" ] value;
          in
          check (
            positive umbriel.count && umbriel.count <= 64
          ) "Umbriel addresses at most 64 workspaces per output" umbriel;
        slots = routing: routing.count;
        # a value rather than text, so the umbriel aspect serializes it with lexicon's toml generator.
        file = _: entries: {
          keybinds = builtins.listToAttrs (
            map (entry: lib.nameValuePair entry.chord.rendered.umbriel entry.action) entries
          );
        };
      };
  };
  targetNames = builtins.attrNames targets;
in
{
  inherit
    check
    directionKeys
    fields
    mouseButtons
    positive
    targetNames
    targets
    text
    unique
    ;
  actions = {
    exec = command: check (text command) "exec needs a nonempty command" (action "exec" command);
    window = {
      focus = direction "window.focus";
      swap = direction "window.swap";
      floating = action "window.floating" null;
      maximize = action "window.maximize" null;
      fullscreen = action "window.fullscreen" null;
      resize = action "window.resize" null;
      close = action "window.close" null;
      drag = action "window.drag" null;
    };
    workspace = {
      moveToSlot = slot "workspace.move";
      followToSlot = slot "workspace.follow";
      selectSlot = slot "workspace.select";
      step =
        value:
        check (builtins.elem value [
          "down"
          "up"
        ]) "workspace steps go down or up" (action "workspace.step" value);
    };
    monitor = {
      focus = direction "monitor.focus";
      move = direction "monitor.move";
    };
    layout.select =
      name:
      check (builtins.isString name && builtins.hasAttr name layouts) "unknown shared layout name" (
        action "layout" name
      );
    scroll.columnWidth =
      width:
      check (
        (builtins.isInt width || builtins.isFloat width) && width >= 0.1 && width <= 1
      ) "column width must be between 0.1 and 1" (action "column-width" width);
    session = {
      reload = action "session.reload" null;
      quit = action "session.quit" null;
    };
  };
  native =
    implementations:
    check (hasOnly targetNames implementations && implementations != { })
      "native actions need implementations named after targets: ${lib.concatStringsSep ", " targetNames}"
      (action "native" implementations);
  render =
    target: routing: value:
    check (builtins.isAttrs value && (value._type or null) == "binding-action")
      "expected a binding action"
      (
        let
          adapter = targets.${target};
          inherit (value) kind;
          arg = value.arguments;
        in
        if kind == "native" then
          check (builtins.hasAttr target arg) "missing ${target} implementation" (
            adapter.native arg.${target}
          )
        else
          check (builtins.hasAttr kind adapter.actions)
            "${target} has no ${kind} action; leave ${target} out of this bind's targets"
            (
              if lib.hasPrefix "workspace." kind && kind != "workspace.step" then
                let
                  count = adapter.slots routing;
                in
                check (arg <= count) "workspace slot ${toString arg} exceeds ${target}'s ${toString count} slots" (
                  adapter.actions.${kind} arg
                )
              else
                adapter.actions.${kind} arg
            )
      );
}
