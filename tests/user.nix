{
  pkgs,
  module,
}:
{
  name = "fs-watcher-user";

  nodes.machine = { ... }: {
    imports = [ module ];

    users.users.testuser = {
      isSystemUser = true;
      group = "users";
    };

    systemd.tmpfiles.rules = [
      "d /tmp/watched 0755 root root -"
      "f /tmp/events 0644 testuser users -"
    ];

    services.fs-watcher = {
      enable = true;
      user = "testuser";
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

    machine.succeed("systemctl show watcher-1--tmp-watched.service -p User --value | grep -q testuser")
    machine.succeed("echo hi > /tmp/watched/foo.txt")
    machine.wait_until_succeeds("grep -q '/tmp/watched/foo.txt' /tmp/events")
    machine.succeed("stat -c '%U' /tmp/events | grep -q testuser")
  '';
}
