{ lexicon, ... }:
{
  den.batteries.user-avatar =
    image:
    lexicon {
      furnish.files = [
        {
          source = image;
          destination = import ./_destination.nix;
        }
      ];
    };
}
