# Lin 问题复现与复测

2026-12-16 在同一台 Windows x64 主机上用官方 0.9.1 和 [0.10.0](https://github.com/mogud/lin/releases/tag/0.10.0) 对照运行下文样例。**四项在 0.9.1 均可复现，0.10.0 均已修复。**

| 样例 | 0.9.1 | 0.10.0 |
| --- | --- | --- |
| 给 `F64` 传 `10` | 检查通过，错误输出 `0` | 检查和运行均在编译阶段报 `SEM010`。保留 `10.0` 和显式转换后输出 `5`、`5` |
| 直接调用 `ffi.CFunc` | 严格检查误报 `WARN002` | 两种写法都通过严格检查，均输出 `42` |
| `lin init fresh` | 自带测试报 `SEM040` | 生成 `^testing.Test`，无缓存运行 `GreetWorks` 通过 |
| 依赖的选择性导入 | 入口报 `SEM015` | 依赖和根目录严格检查均通过，入口输出 `10` |

下文的错误现象指旧版本。第 1 至 3 项也在 0.9.0 上复现过，四项都曾在早期的 0.10.0-dev 构建中出现。

| 版本 | `lin.exe` 的 SHA-256 前 16 位 |
| --- | --- |
| 0.9.0 正式版 | `095e5e13e01f2f41` |
| 0.9.1 正式版 | `1c49bffad9de1204` |
| 0.10.0-dev 本地构建 | `225ddd3d858f8475` |
| 0.10.0 正式版 | `cbf0427986ff2367` |

以下命令假设 `lin` 在 PATH 中。请在空的临时目录分别运行，以免覆盖现有工程。

## 1. 给 F64 形参传整数字面量时产生错误结果

保存为 `floatarg.lin`。

```lin
fun Half(x: F64) -> F64 { x / 2.0 }

pub fun Main() -> I64 {
	Println(I64ToString(Half(10) as I64))
	Println(I64ToString(Half(10.0) as I64))
	Println(I64ToString(Half(10 as F64) as I64))
	0
}
```

`lin check floatarg.lin --deny-warnings` 通过，`lin run floatarg.lin` 依次输出 `0`、`5`、`5`。如果允许隐式转换，第一行也应为 `5`。如果不允许，检查阶段应报告类型错误。

0.10.0 要求参数类型匹配。在 [绘图层](../src/graphics/canvas.lin) 和布局计算中给浮点形参传 `10.0` 或显式转换后的值。

## 2. 以函数语法调用 ffi.CFunc 时误报 WARN002

保存为 `callback.lin`。

```lin
import std.ffi

fun Double(n: I64) -> I64 { n * 2 }

pub fun Main() -> I64 {
	let twice = ffi.CFunc.Of(Double)
	let result = unsafe twice(21)
	Println(I64ToString(result))
	0
}
```

`lin run callback.lin` 正确输出 `42`，但 `lin check callback.lin --deny-warnings` 返回 1，称 `twice` 未使用。改成 `unsafe twice.Call(21)` 后检查通过，输出仍为 `42`。两个写法都引用了局部变量，应得到相同的使用情况诊断。

[Direct2D](../src/graphics/path.lin) 和 [WIC](../src/graphics/png.lin) 的 COM 方法统一使用 `.Call(...)`。

## 3. lin init 默认模板无法直接运行测试

```sh
lin init fresh
lin test fresh -v --no-cache
```

模板生成的 `fresh/src/main_test.lin` 用 `t: *testing.Test` 接收测试上下文。在 `t.Equal(...)` 处触发 `SEM040`，提示裸指针调用需要 unsafe。新建工程的自带测试应直接通过。

[本工程测试](../src/editor/editor_test.lin) 按标准库的用法改用 `t: ^testing.Test`，不需要在断言外加 `unsafe`。

## 4. 作为依赖加载的模块丢失选择性导入

在以下项目中，入口依赖 `src.pair`，后者通过选择性导入调用 `src.lib.Left`。

`lin.toml`

```toml
[package]
name = "sample"
version = "0.1.0"
entry = "src"

[dependencies]
```

`src/lib/values.lin`

```lin
pub fun Left() -> I64 { 10 }
```

`src/main.lin`

```lin
import src.pair
pub fun Main() -> I64 { Println(I64ToString(pair.Sum())); 0 }
```

`src/pair/first.lin`

```lin
import src.lib { Left }
pub fun Sum() -> I64 { Left() }
```

在包含 `lin.toml` 的目录运行以下命令。

```sh
lin check src/pair --deny-warnings
lin check --deny-warnings
```

第一条检查通过。第二条在 `src/pair/first.lin` 第 2 行报告 `SEM015`，称函数 `Left` 未定义。预期两次检查的解析结果一致。

本项目使用模块名限定调用，例如 [场景绘制](../src/scenes/paint.lin) 中的 `model.Palette(...)`。在上述复现中，将 `first.lin` 换成下面两行后，根目录检查通过，`lin run` 输出 `10`。

```lin
import src.lib
pub fun Sum() -> I64 { lib.Left() }
```
