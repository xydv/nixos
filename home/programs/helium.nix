{ ... }:

{
  programs.helium = {
    enable = true;
    flags = [
      "--password-store=kwallet6"
      "--ozone-platform=wayland"
      "--enable-features=WaylandWindowDecorations"
      "--disable-features=WaylandFractionalScaleV1"
    ];
  };
}
