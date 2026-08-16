{
  pkgs,
  module,
}:
{
  name = "fs-watcher-env";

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
          command = "${pkgs.writeShellScript "log-env" ''
            echo "dir=$dir" >> /tmp/env
            echo "file=$file" >> /tmp/env
            echo "dir_file=$dir_file" >> /tmp/env
            echo "event=$event" >> /tmp/env
            echo "time=$time" >> /tmp/env
          ''}";
        }
      ];
    };
  };

  testScript = ''
    start_all()
    machine.wait_for_unit("watcher-1--tmp-watched.service")

    machine.succeed("touch /tmp/watched/foo.txt")
    machine.wait_until_succeeds("grep -q '^dir_file=/tmp/watched/foo.txt$' /tmp/env")
    machine.succeed("grep -q '^dir=/tmp/watched/$' /tmp/env")
    machine.succeed("grep -q '^file=foo.txt$' /tmp/env")
    machine.succeed("grep -q '^event=CREATE$' /tmp/env")
    machine.succeed("grep -Eq '^time=[0-9]+$' /tmp/env")
  '';
}
