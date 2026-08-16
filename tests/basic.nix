{
  pkgs,
  module,
}:
{
  name = "fs-watcher-basic";

  nodes.machine = { ... }: {
    imports = [ module ];

    systemd.tmpfiles.rules = [
      "d /tmp/watched 0755 root root -"
    ];

    services.fs-watcher = {
      enable = true;
      user = "root";
      directories."/tmp/watched" = [
        {
          command = "${pkgs.writeShellScript "log-event" "echo $dir_file >> /tmp/events"}";
        }
      ];
    };
  };

  testScript = ''
    start_all()
    machine.wait_for_unit("watcher-1--tmp-watched.service")

    machine.succeed("echo hello > /tmp/watched/foo.txt")
    machine.wait_until_succeeds("grep -q '/tmp/watched/foo.txt' /tmp/events")
  '';
}
