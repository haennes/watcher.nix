{
  pkgs,
  module,
}:
{
  name = "fs-watcher-regex";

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
          match.include = ".*\\.typ$";
          command = "${pkgs.writeShellScript "log-event" "echo $3 >> /tmp/events"}";
        }
      ];
    };
  };

  testScript = ''
    start_all()
    machine.wait_for_unit("watcher-1--tmp-watched.service")

    machine.succeed("touch /tmp/watched/foo.typ")
    machine.wait_until_succeeds("grep -q '/tmp/watched/foo.typ' /tmp/events")

    machine.succeed("touch /tmp/watched/bar.txt")
    machine.sleep(3)
    machine.fail("grep -q '/tmp/watched/bar.txt' /tmp/events")
  '';
}
