set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

local_lin := if os() == "windows" { "./.lin/bin/lin.exe" } else { "./.lin/bin/lin" }
lin := if path_exists(local_lin) == "true" { local_lin } else { "lin" }

default:
    @just --list

check:
    {{lin}} check --deny-warnings

test *args:
    {{lin}} test {{args}}

build:
    {{lin}} build

run:
    {{lin}} run
