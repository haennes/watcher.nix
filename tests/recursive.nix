{
  pkgs,
  module,
}:
{
  name = "fs-watcher-recursive";

  nodes.machine = { ... }: {
    imports = [ module ];

    systemd.tmpfiles.rules = [
      "d /tmp/watched 0755 root root -"
      "d /tmp/watched/sub 0755 root root -"
    ];

    services.fs-watcher = {
      enable = true;
      user = "root";
      directories."/tmp/watched" = [
        {
          command = "${pkgs.writeShellScript "log-event" "echo $3 >> /tmp/events"}";
        }
      ];
    };
  };

  testScript = ''
    start_all()
    machine.wait_for_unit("watcher-1--tmp-watched.service")

    machine.succeed("touch /tmp/watched/sub/deep.txt")
    machine.wait_until_succeeds("grep -q '/tmp/watched/sub/deep.txt' /tmp/events")

    machine.succeed("mkdir -p /tmp/watched/created-after && touch /tmp/watched/created-after/late.txt")
    machine.wait_until_succeeds("grep -q '/tmp/watched/created-after/late.txt' /tmp/events")
  '';
}
