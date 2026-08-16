{
  pkgs,
  module,
}:
{
  name = "fs-watcher-if-output-older";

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
          ifOutputOlder = "${pkgs.writeShellScript "output-name" "echo $3.out"}";
          command = "${pkgs.writeShellScript "compile" "cp $3 $3.out"}";
        }
      ];
    };
  };

  testScript = ''
    start_all()
    machine.wait_for_unit("watcher-1--tmp-watched.service")

    machine.succeed("echo a > /tmp/watched/foo.typ")
    machine.wait_until_succeeds("grep -q a /tmp/watched/foo.typ.out")

    machine.sleep(2)
    machine.succeed("echo b > /tmp/watched/foo.typ")
    machine.wait_until_succeeds("grep -q b /tmp/watched/foo.typ.out")
  '';
}
