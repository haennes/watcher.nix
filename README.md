# watcher.nix

A NixOS module that watches directories for file system events and runs
commands when they occur. It builds one systemd service per configured
watcher, backed by [`inotifywait`](https://github.com/inotify-tools/inotify-tools).

## Features

- Watch directories recursively
- Per-directory watchers, each with its own command and user
- Filter events by file name with `inotifywait` extended regular expressions (`include`/`exclude`, case-insensitive variants)
- Choose which inotify events trigger a command (modify, create, delete, move, ...)
- Rebuild an output only when its input is newer, using `make` (`ifOutputOlder`)
- Run watchers as a dedicated user

## Usage

```nix
{
  inputs.watcher-nix.url = "github:owner/watcher.nix";

  outputs = { self, nixpkgs, watcher-nix }: {
    nixosConfigurations.myMachine = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        watcher-nix.nixosModules.watcher
        {
          services.fs-watcher = {
            enable = true;
            user = "alice";
            directories."/home/alice/docs" = [
              {
                match.include = ".*\\.typ$";
                command = "${pkgs.writeShellScript "compile-typst" "${pkgs.typst}/bin/typst c $3"}";
              }
            ];
          };
        }
      ];
    };
  };
}
```

Every directory entry is a *list* of watchers, so the same directory can be
watched several times with different filters and commands.

## Options

### `services.fs-watcher.enable`

Whether to enable the fs-watcher. Default: `false`.

### `services.fs-watcher.user`

The user under which to run watchers by default. Individual
directories can override it.

### `services.fs-watcher.recursive`

Whether to watch directories recursively by default. Default: `true`.

### `services.fs-watcher.directories.<path>.*`

Map from absolute directory paths to a list of
watcher configurations:

- `recursive` (bool) — watch this directory recursively. Defaults to the service-level value.
- `command` (string, required) — the command to run when an event matches.
- `user` (string) — run this watcher as a user. Defaults to the service-level value.
- `ifOutputOlder` (path) — an executable that prints the path of the file that would be produced for a given input.
   If set, the command is run through `make`, so the output is only rebuilt when the input is newer.
- `match.exclude`, `match.excludei`, `match.include`, `match.includei` (`nullOr string`) — regular expressions matching the file name.
- `notifications.<event>.enable` (bool) — trigger the command on this inotify event.
- `notifications.<event>.command` (string) — override the command for this event.

### Notifications

| Event           | Default | Meaning                                              |
| --------------- | ------- | ---------------------------------------------------- |
| `access`        | `false` | file or directory contents were read                 |
| `modify`        | `true`  | file or directory contents were written              |
| `attrib`        | `false` | file or directory attributes changed                 |
| `close_write`   | `true`  | file or directory closed after being opened writable |
| `close_nowrite` | `false` | file or directory closed after being opened read-only|
| `close`         | `false` | file or directory closed, any mode                   |
| `open`          | `false` | file or directory opened                             |
| `moved_to`      | `true`  | file or directory moved into the watched directory   |
| `moved_from`    | `false` | file or directory moved out of the watched directory |
| `move`          | `false` | file or directory moved to or from the directory     |
| `move_self`     | `false` | a watched file or directory was moved                |
| `create`        | `true`  | file or directory created in the watched directory   |
| `delete`        | `false` | file or directory deleted in the watched directory   |
| `delete_self`   | `false` | a watched file or directory was deleted              |
| `unmount`       | `false` | the file system was unmounted                        |

## Command invocation

When an event fires, the command is executed from within the watched
directory and receives the event data as trailing positional arguments:

- `$1` watched directory
- `$2` file name
- `$3` full path of the file
- `$4` UNIX timestamp

So point `command` at an executable (or shell script) that consumes them.
For example, a helper that compiles the changed file:

```nix
command = "${pkgs.writeShellScript "compile-typst" "${pkgs.typst}/bin/typst c $3"}";
```

The same values are also exported as environment variables (`dir`, `file`,
`dir_file`, `event`, `time`) in case the command prefers those.

## Testing

The VM tests live in `tests/` and cover basic events, regex filtering,
recursive watching, running as a non-root user and `ifOutputOlder`:

```bash
nix flake check            # build and run all tests
```

## License

MIT
