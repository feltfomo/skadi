{ lexicon, ... }:
{
  den.aspects.arx-theme = lexicon {
    theme = {
      id = "arx";
      output = ".config/arx/theme.toml";
      # pinax renders this template too, and refuses a file missing any of its tokens
      template = ./config/theme.toml;
    };
  };
}
