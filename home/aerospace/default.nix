{ config, ... }:
{
  home.file.".aerospace.toml".source = ./aerospace.toml;

  programs.aerospace = {
    enable = true;
    launchd.enable = true;
  };

  # Do not fall back to defaults if the home-directory link is unavailable at login.
  launchd.agents.aerospace.config.ProgramArguments = [
    "--config-path"
    "${config.home.file.".aerospace.toml".source}"
  ];

  services.jankyborders = {
    enable = true;
    settings = {
      style = "round";
      order = "above";
      hidpi = "on";
      active_color = "0xff800080";
      inactive_color = "0xff282c34";
      background_color = "0xff21252b";
      width = 5.0;
    };
  };
}
