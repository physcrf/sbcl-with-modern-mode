# 最小目标：标准符号小写 + reader 默认 preserve

> 注：本文是早期最小实现的设计记录。后续实现进一步收紧了包名语义并删除了
> 转换式镜像/构建路径：`FIND-PACKAGE` 不再对旧式大写包名做回退，`DEFPACKAGE`
> 不再规范化大小写，运行期内部的 `*modernized*`/`*fold-symbol-case*` 折叠逻辑
> 与 `modernize-image` 也已移除。当前语义见 README 和
> [modern-mode-implementation.md](modern-mode-implementation.md)。


> 实现状态：已完成。实际实现记录与验证见
> [modern-mode-implementation.md](modern-mode-implementation.md)。

目标只需要两条：

1. 标准包里的函数、变量、宏、特殊操作符等符号，`SYMBOL-NAME` 是小写：
   `(symbol-name 'car)` => `"car"`，`(symbol-name 'nil)` => `"nil"`。
2. 默认 `(readtable-case *readtable*)` 是 `:preserve`，并且符号查找本身
   区分大小写：`foo` 和 `Foo` 是两个不同符号。

这不需要一开始就改动 SBCL 的 host 自举。**最省事的路线是：照常构建 ANSI
镜像，在最终保存前对整个镜像做一次符号名/包名转换。**

## 为什么不能只改 reader

只把 `READTABLE-CASE` 设为 `:preserve`，`CL:CAR` 的符号名仍然是
`"CAR"`，读 `car` 会得到一个新的小写符号，与标准函数毫无关系。
必须把镜像里符号对象的名字真正改小写。

## 关键难点：符号哈希

SBCL 的包查找不是线性扫描符号名，而是：

- 用 `CALC-SYMBOL-NAME-HASH` 计算查询字符串的哈希；
- 在 package 的符号表里按哈希找候选；
- 再比较 `SYMBOL-NAME` 和 `SYMBOL-NAME-HASH`。

如果只把符号名改成小写而不动 hash：

- package 表里旧条目的哈希是 `"CAR"` 的哈希；
- 查询 `"car"` 得到的是 `"car"` 的哈希；
- 两者对不上，`(find-symbol "car" "CL")` 会失败。

如果同时改符号的 hash slot：`SYMBOL-HASH` 还用于 `:TEST 'EQ` 的哈希表，
这些表全部会失效。SBCL 里 `SYMBOL-HASH` 和 `SYMBOL-NAME-HASH` 共享同一个
槽位，所以不能简单地把槽位改掉。

### 解决办法：让名字哈希忽略大小写

**只改“计算名字哈希”的函数**：查询时先把字符串转成大写再哈希，但名字
比较仍然精确区分大小写。这样：

- 旧符号的 hash slot 仍是 `"CAR"` 的哈希；
- 查询 `"car"` 时先转成 `"CAR"` 再哈希，找到同一个桶；
- 最后比较 `"car"` 与 `"CAR"`，不相等，因此 `FOO`/`foo` 依然是不同符号；
- package 表、EQ 哈希表、已有的 hash slot 都无需重建。

实现上可以在 `src/code/symbol.lisp` 里把 `CALC-SYMBOL-NAME-HASH` 包一层，
用一个运行期开关控制（构建期关闭，镜像最终化之后打开），避免 bootstrap
早期就依赖 `STRING-UPCASE`。同时确认 `%FIND-SYMBOL` 没有把它内联。

### 前提：转换前不要有“带字母但不是全大写”的符号

上面的做法要求所有旧符号的名字在转换前都是全大写（或名字里没有字母）。
否则它原来的 hash 是 `"CP1250"` 这类混合大小写的哈希，而大小写折叠后的
查询会算成 `"CP1250"`/`"CP1250"` 的另一种哈希，对不上。

标准 SBCL 镜像里已经存在少量这类符号，主要来自：

- `KEYWORD` 里 external-format 的大小写别名（`:latin-3`、`:cp1250` 等）；
- `SB-IMPL` 的 backquote 内部标记 `|List|`、`|Append|`、`|Vector|`、
  `|List*|`；
- `SB-IMPL`/`SB-LOCKLESS` 等包里的 `|ch|`、`|the|`、`|n2|` 这类
  故意用竖线保留小写的局部符号；
- `SB-PCL` 的 `|STRUCTURE-OBJECT class constructor|`；
- 某些镜像里 `COMMON-LISP-USER` 的 `v1`…`v5`。

处理原则：

- 如果大小写两套只是同一个东西的别名（例如 encoding 别名），合并成一个；
- 如果是有意的局部名/标记名（例如 `|the|`、反引号标记），用
  `#+modern` 改成**新的、唯一的全大写名字**，转换后自然变成小写，
  不要让它和已有的 `THE`、`LIST` 撞上；
- `tools/scan-symbol-case.lisp` 可以在构建出的镜像上检查这个不变量。

## 还需要改的地方

1. **增加 `:modern` 目标特性**：`src/cold/base-target-features.lisp-expr`
   里加公开特性，支持 `make.sh --with-modern`。ANSI 构建完全不受影响。
2. **增加符号改名原语**：SBCL 没有公开的 `(setf symbol-name ...)`。需要
   在内部加一个 `%SET-SYMBOL-NAME`（带写屏障），转换器用它把 name slot
   改成小写。hash slot **不要动**。
3. **包名**：转换时把每个 package 的主名改小写，并把原来的大小写名字
   作为 nickname 保留，例如：
   - `common-lisp`（主名），nickname 同时有 `COMMON-LISP`、`CL`、`cl`；
   - `sb-impl`，nickname 同时有 `SB-IMPL`。

   这样系统源码里旧的 `(in-package "SB-IMPL")`、`(find-package "SB-KERNEL")`
   仍能工作，modern 用户代码里的 `sb-impl`/`sb-ext:quit` 也能工作。
   代价是系统包名实际上大小写不敏感。如果要求包名也严格区分大小写，
   就要改为逐处 patch 源码/字符串。
4. **reader/printer**：把 standard readtable（以及当前 `*readtable*`）的
   `READTABLE-CASE` 设为 `:PRESERVE`。`:preserve` 下 printer 按符号名
   原样打印，`*PRINT-CASE*` 不再主导。
5. **运行期字符串查找**：转换后符号名是小写，但已编译代码里还有很多
   大写字符串查符号/生成符号名：
   - `src/code/format.lisp` 的 `~/name/`（现在用 `NSTRING-UPCASE`）；
   - `bit-bash.lisp`、`stream.lisp`、`fd-stream.lisp` 动态生成的
     `UB8-BASH-COPY`、`WRITE-CHAR-...` 等函数名；
   - `target-alieneval.lisp` 里用 `STRING-UPCASE` 生成 Lisp 符号名；
   - 其他运行期 `(INTERN "大写名" ...)` 的地方。

   建议加一个 `*MODERNIZED*` 标志（转换器最后置 T），这些地方在标志为
   T 时把名字转小写/按当前 reader case 处理；构建期标志为 NIL，保持旧
   行为。不要直接改公共 `FIND-SYMBOL` 为大小写不敏感，否则会破坏
   `foo`/`Foo` 的区分。
6. **C runtime**：`src/runtime/save.c` 用
   `find_symbol("+SAVE-LISP-CLOBBERED-GLOBALS+", ...)` 和
   `find_symbol("*LINKAGE-INFO*", ...)` 找符号；符号小写后，在
   `:modern` 构建里这些字符串要用小写。C 的 `search_package_symbols`
   是线性按字符串比较，不依赖 Lisp 哈希。
7. **构建挂点**：在 `make-target-2.sh` 的 `save-lisp-and-die` 之前调用
   转换函数。转换必须在 purify/保存之前完成。
8. **不变量断言**：转换前扫描所有 interned 符号；如果存在带字母但不是
   全大写的名字，直接报错并列出，避免生成一个半坏的镜像。

## 最小验收

```lisp
(readtable-case *readtable*)        ; => :preserve
(symbol-name 'car)                  ; => "car"
(symbol-name 'nil)                  ; => "nil"
(symbol-name 'sb-ext:quit)          ; => "quit"
(find-symbol "CAR" "CL")            ; => NIL
(find-symbol "car" "CL")            ; => :EXTERNAL
(eq (read-from-string "foo")
    (read-from-string "Foo"))       ; => NIL
(eq (read-from-string "foo")
    (read-from-string "foo"))       ; => T
(member :sbcl *features*)           ; => 非 NIL
```

然后依次验证：

1. 启动 modern core；
2. `compile-file` / `load` 用户代码，`foo`/`Foo` 区分；
3. `save-lisp-and-die` 后再启动；
4. ASDF/contrib（这一层需要再移植硬编码的大写名字）。

## 与 `.reference/sbcl` 的对应位置

- 默认 readtable case：`src/code/readtable.lisp`；
- reader 的 `casify-read-buffer`：`src/code/reader.lisp`；
- printer 的 symbol 输出：`src/code/print.lisp`；
- 名字哈希：`src/code/symbol.lisp` 的 `CALC-SYMBOL-NAME-HASH`；
- 包查找：`src/code/target-package.lisp` 的 `%FIND-SYMBOL`、
  `%LOOKUP-SYMBOL`；
- 符号 slot 定义：`src/compiler/generic/objdef.lisp`；
- 最终保存：`make-target-2.sh`；
- C 符号查找：`src/runtime/search.c`、`src/runtime/save.c`；
- 大小写敏感源码点：`src/code/backq.lisp`、`src/code/external-formats/`、
  `src/code/solist.lisp`、`src/code/brothertree.lisp`、
  `src/pcl/class-init.lisp`。
