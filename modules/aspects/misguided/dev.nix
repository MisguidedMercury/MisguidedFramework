# misguided.dev — the development setup, the same on every machine that
# includes it (Romina, Midra): Zed with its language servers, Flutter, the
# languages, container tools and local Podman.
#
#   den.aspects.<Host>.includes = [ misguided.dev ];
#
# The home parts reach mercury through den.batteries.host-aspects; each
# language still adds its own Zed extension (the `zedExtensions` quirk).
{ misguided, ... }:
{
  misguided.dev.includes = [
    misguided.zed
    misguided.flutter
    misguided.langs.cpp
    misguided.langs.docker
    misguided.langs.js
    misguided.langs.python
    misguided.langs.rust
    misguided.langs.web
    misguided.devtools.containers
    misguided.devtools.devbox
    misguided.cli.openssl
    misguided.cli.iperf
    misguided.cli.nmap
    misguided.podman # local containers for dev work (also gives `docker`)
  ];
}
