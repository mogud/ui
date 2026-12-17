set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-Command"]

version := "0.11.1"
sha256 := "914693eadc460f0f035d3743c9e7adce297d5b3c123acd800d2a06ca9cbcd763"
local_lin := "./.lin/bin/lin.exe"
lin := if path_exists(local_lin) == "true" { local_lin } else { "lin" }
app := "./.lin/bin/ui.exe"

default:
    @just --list

# 安装官方 Windows x64 工具链到本项目，不改系统 PATH
[windows]
setup:
    @$ErrorActionPreference = 'Stop'; \
    $pkg = 'lin-{{version}}-windows-x86_64'; \
    $zip = ".lin/tmp/$pkg.zip"; $stage = ".lin/tmp/sdk/$pkg"; \
    New-Item -ItemType Directory -Force -Path .lin/bin,.lin/tmp/sdk | Out-Null; \
    $sha = [System.Security.Cryptography.SHA256]::Create(); \
    $digest = { [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $zip).Path))).Replace('-', '') }; \
    if (!(Test-Path -LiteralPath $zip) -or (& $digest) -ne '{{sha256}}') { \
        $url = "https://github.com/mogud/lin/releases/download/{{version}}/$pkg.zip"; \
        curl.exe -fSL --retry 2 -o $zip $url; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE } \
    }; \
    if ((& $digest) -ne '{{sha256}}') { throw 'Lin release SHA-256 mismatch' }; \
    $sha.Dispose(); tar.exe -xf $zip -C .lin/tmp/sdk; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }; \
    foreach ($dir in @('core', 'std', 'runtime')) { Copy-Item -LiteralPath "$stage/$dir" -Destination .lin -Recurse -Force }; \
    Copy-Item -LiteralPath "$stage/bin/lin.exe" -Destination .lin/bin/lin.exe -Force; \
    & './.lin/bin/lin.exe' version

# 按 Lin 官方格式整理全部模块
[windows]
fmt:
    @Get-ChildItem -LiteralPath src -File -Recurse -Filter '*.lin' | ForEach-Object { & '{{lin}}' fmt -w $_.FullName; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE } }

# 严格类型检查
check:
    {{lin}} check --deny-warnings

# 运行所有模块的测试，可指定 src/editor -v --no-cache
test *args:
    {{lin}} test {{args}}

# 构建单文件原生应用
build:
    {{lin}} build

# 启动交互窗口
run: build
    {{app}}

# 自动轮播场景和参数，点击或按 Esc 接管
demo: build
    {{app}} --demo

# 在隐藏的窗口中绘制全部场景
smoke: build
    {{app}} --smoke

# 用同一渲染器生成 README 预览
preview: build
    {{app}} --snapshot docs/preview.png

# 检查、测试并验证真实窗口绘图
verify: check test smoke

# 生成可直接启动的 Windows 便携包
[windows]
package: verify
    tar.exe -a -cf .lin/ui-windows-x64.zip -C .lin/bin ui.exe
