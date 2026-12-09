{ lib }:
let
  adapters = import ./_actions.nix { inherit lib; };
  inherit (adapters)
    check
    directionKeys
    fields
    mouseButtons
    targetNames
    targets
    unique
    ;
  modifiers = [
    "SUPER"
    "SHIFT"
    "CTRL"
    "ALT"
  ];
  nonempty = value: builtins.isString value && value != "";
  targetsFor =
    values:
    check (
      builtins.isList values
      && values != [ ]
      && unique values
      && builtins.all (value: builtins.elem value targetNames) values
    ) "targets must name ${lib.concatStringsSep ", " targetNames} without duplicates" values;
  parseChord =
    chord:
    let
      parts = map (part: lib.strings.trim part) (lib.splitString "+" chord);
      written = lib.last parts;
      given = map lib.toUpper (lib.init parts);
      ordered = builtins.filter (modifier: builtins.elem modifier given) modifiers;
      isMouse = builtins.hasAttr (lib.toLower written) mouseButtons;
      key = if isMouse then lib.toLower written else written;
      checked =
        builtins.all nonempty parts
        && unique given
        && builtins.length ordered == builtins.length given
        && !(builtins.elem (lib.toUpper written) modifiers)
        && builtins.match "[a-zA-Z0-9_:.-]+" written != null
        && (!lib.hasPrefix "mouse:" (lib.toLower written) || isMouse);
      parsed = {
        inherit key isMouse;
        modifiers = ordered;
        id = lib.concatStringsSep "+" (ordered ++ [ (lib.toLower key) ]);
      };
    in
    check checked "invalid chord ${builtins.toJSON chord}" (
      parsed // { rendered = builtins.mapAttrs (_: target: target.chord parsed) targets; }
    );
  routingFor =
    value:
    let
      root = fields "workspaceRouting" targetNames value;
    in
    builtins.mapAttrs (name: target: target.routing (root.${name} or { })) targets;
  keys = rec {
    bind =
      specification:
      if builtins.isString specification || builtins.isList specification then
        action:
        bind {
          chord = specification;
          inherit action;
        }
      else
        let
          value = fields "bind" [ "chord" "action" "targets" ] specification;
        in
        check (value ? chord && value ? action) "a bind needs chord and action" (
          {
            _type = "binding";
            targets = null;
          }
          // value
        );
    inherit (adapters) native;
    directions =
      specification:
      let
        value = fields "direction group" [
          "modifiers"
          "keys"
          "directions"
          "action"
          "targets"
        ] specification;
        families =
          value.keys or [
            "arrows"
            "vim"
          ];
        selected =
          value.directions or [
            "right"
            "left"
            "down"
            "up"
          ];
      in
      check
        (
          builtins.isList (value.modifiers or null)
          && builtins.all builtins.isString value.modifiers
          && builtins.isFunction (value.action or null)
          && builtins.isList families
          && families != [ ]
          && unique families
          && builtins.all (
            family:
            builtins.elem family [
              "arrows"
              "vim"
            ]
          ) families
          && builtins.isList selected
          && selected != [ ]
          && unique selected
          && builtins.all (name: builtins.isString name && builtins.hasAttr name directionKeys) selected
        )
        "direction groups need modifiers, an action function and valid key families/directions"
        (
          lib.concatMap (
            name:
            map (
              family:
              bind {
                chord = lib.concatStringsSep " + " (value.modifiers ++ [ directionKeys.${name}.${family} ]);
                action = value.action name;
                targets = value.targets or null;
              }
            ) families
          ) selected
        );
    numbered =
      specification:
      let
        value = fields "number group" [ "modifiers" "numbers" "action" "targets" ] specification;
      in
      check
        (
          builtins.isList (value.modifiers or null)
          && builtins.all builtins.isString value.modifiers
          && builtins.isFunction (value.action or null)
          && builtins.isList (value.numbers or null)
          && value.numbers != [ ]
          && unique value.numbers
          && builtins.all (number: builtins.isInt number && number >= 0 && number <= 9) value.numbers
        )
        "number groups need modifiers, digits 0 through 9 and an action function"
        (
          map (
            number:
            bind {
              chord = lib.concatStringsSep " + " (value.modifiers ++ [ (toString number) ]);
              action = value.action number;
              targets = value.targets or null;
            }
          ) value.numbers
        );
    define =
      specification:
      let
        value = fields "definition" [ "bindings" "groups" "targets" "workspaceRouting" ] specification;
        selectedTargets = targetsFor (value.targets or targetNames);
        routing = routingFor (value.workspaceRouting or { });
        groups = value.groups or [ ];
        entries = check (
          builtins.isList (value.bindings or [ ])
          && builtins.isList groups
          && builtins.all builtins.isList groups
        ) "bindings and groups must be lists" ((value.bindings or [ ]) ++ lib.concatLists groups);
        normalized = lib.concatMap (
          entry:
          let
            data = check (
              builtins.isAttrs entry && (entry._type or null) == "binding"
            ) "expected keys.bind in a definition" entry;
            chords = if builtins.isList data.chord then data.chord else [ data.chord ];
            selected = targetsFor (if data.targets == null then selectedTargets else data.targets);
          in
          check
            (
              chords != [ ]
              && builtins.all nonempty chords
              && builtins.all (target: builtins.elem target selectedTargets) selected
            )
            "bind chords must be nonempty and targets must belong to the definition"
            (
              map (chord: {
                chord = parseChord chord;
                action = check (
                  builtins.isAttrs data.action && (data.action._type or null) == "binding-action"
                ) "expected a binding action" data.action;
                targets = selected;
              }) chords
            )
        ) entries;
        compiled = map (
          entry:
          entry
          // {
            native = lib.genAttrs entry.targets (
              target:
              builtins.addErrorContext "while compiling ${entry.chord.id} for ${target}" (
                check
                  (
                    !(builtins.elem entry.action.kind [
                      "window.drag"
                      "window.resize"
                    ])
                    || entry.chord.isMouse
                  )
                  "interactive drag and resize actions need a mouse chord"
                  (adapters.render target routing.${target} entry.action)
              )
            );
          }
        ) normalized;
        forTarget = target: builtins.filter (entry: builtins.elem target entry.targets) compiled;
        collisions = lib.concatMap (
          target:
          let
            counts = builtins.groupBy (entry: entry.chord.id) (forTarget target);
          in
          map (chord: "${target}: ${chord}") (
            builtins.attrNames (lib.filterAttrs (_: found: builtins.length found > 1) counts)
          )
        ) selectedTargets;
        rendered = lib.genAttrs selectedTargets (
          target:
          targets.${target}.file routing.${target} (
            map (entry: {
              inherit (entry) chord;
              action = entry.native.${target};
            }) (forTarget target)
          )
        );
      in
      builtins.deepSeq routing (
        builtins.deepSeq compiled (
          check (collisions == [ ]) "duplicate shortcuts: ${lib.concatStringsSep ", " collisions}" rendered
        )
      );
  };
in
{
  inherit keys;
  inherit (adapters) actions;
}
