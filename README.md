# ui

Lin 可执行工程，入口在 [src/main.lin](src/main.lin)。

## 本地开发

从 [Lin 0.9.0](https://github.com/mogud/lin/releases/tag/0.9.0) 下载对应平台的工具链。将解压后的 `bin` 目录加入 `PATH`，或将 `bin`、`core`、`std` 和 `runtime` 放到项目的 `.lin/` 下。

在项目根目录用 [just](https://github.com/casey/just) 执行以下命令。它会优先使用 `.lin/bin/` 中的 Lin 编译器。

```sh
just check
just test
just build
just run
```

运行示例会输出 `hello, ui`。若已将 Lin 加入 `PATH`，也可以直接运行 `lin test` 和 `lin run`。
