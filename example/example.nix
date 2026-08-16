{
  pkgs,
  ...
}: {
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda";

  fileSystems."/" = {
    device = "/dev/sda1";
    fsType = "ext4";
  };

  system.stateVersion = "25.05";

  users.users.hannses = {
    isNormalUser = true;
  };

  systemd.tmpfiles.rules = [
    "d /home/hannses/tmp 0755 hannses users -"
  ];

  services.fs-watcher = {
    enable = true;
    directories."/home/hannses/tmp" = [
      {
        match.include = ".*\\.typ$";
        command = "${pkgs.writeShellScript "compile-typst" "${pkgs.typst}/bin/typst c $3"}";
      }
    ];
    user = "hannses";
  };
}
