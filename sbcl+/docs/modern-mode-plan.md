# 给 SBCL 加 modern mode：现状、方案与路线

> 注：本文是早期方案与路线记录。最终实现选择严格区分大小写的包名，
> 不保留 `FIND-PACKAGE`/`DEFPACKAGE` 的大写回退；转换式 modern 路径、
> `modernize-image` 和运行期内部大小写折叠均已删除，构建脚本的 ANSI 兼容
> 只存在于构建期宿主 shim 中。


> 本文所说的 modern mode 指 Allegro CL / CLISP `-modern` 那种
> **lowercase-preferred, case-sensitive** 模式，而不是“现代编辑器模式”。
>
> 如果目标只是“标准符号小写 + 默认 preserve reader”，可直接看
> `docs/modern-mode-minimal.md`；它给出了更短、更具体的落地路线。
>
> 语义目标（参考 Allegro CL 的定义）：
>
> 1. 所有标准符号（`CL:CAR`、`CL:NIL`、关键字、`SB-EXT` 里的符号等）
>    的 `SYMBOL-NAME` 是 **小写**：`"car"`、`"nil"`、`"sb-ext"`。
> 2. 默认 `(READTABLE-CASE *READTABLE*)` 是 `:PRESERVE`。
> 3. `INTERN`/`FIND-SYMBOL` 区分大小写：`foo` 与 `Foo` 是不同符号。
> 4. 包名也小写（这样 `(IN-PACKAGE :cl-user)`、`sb-ext:quit` 才能工作）。
> 5. `*FEATURES*` 里的关键字同样小写（`#+sbcl` 仍然可读）。
> 6. 构造期选定的模式：同一个二进制要么 ANSI，要么 modern，不同时支持。

## 1. 现状

SBCL 2.6.10 没有 modern mode，也没有 `:modern` 构建选项。相关事实：

- 标准 readtable 的初始值是 `:UPCASE`，见
  `.reference/sbcl/src/code/readtable.lisp` 中 `%READTABLE-CASE :upcase`。
- `READTABLE-CASE` 只能在运行时改，且只改变 reader 对新符号的处理；
  `COMMON-LISP` 包里的符号名仍是大写，所以
  `(SETF (READTABLE-CASE *READTABLE*) :PRESERVE)` 只是“保留输入的
  大小写”，不是 modern mode。
- SBCL 的符号名/包名散落在自举流程里：host 编译出的 FASL 用名字去找
  target 符号，包表用符号名哈希索引，C runtime 还会按名字找几个符号。
  因此不能只在 reader 层做手脚。
- 社区历史上讨论过这件事（例如 2007 年 sbcl-devel 的
  “Downcase symbol names” 补丁系列），但没有进入主线。

## 2. 为什么这是一个大工程

下面几项是实际会撞到的坑，不是理论问题。

### 2.1 自举（host 与 target 的大小写边界）

构建 SBCL 时，`make-host-1/2` 用 **ANSI host Lisp** 读取并编译整个
SBCL 源码，`make-target-2` 再把生成的 FASL 装进 target core。

- host 的包和符号名大写，target 要求小写。
- 如果简单地把 host 的 readtable 改成 `:PRESERVE`，host 上已经存在的
  `CL:CAR` 等符号解析不了，boot 立刻失败。
- 正确的切分点不是 reader，而是 **genesis + warm FASL loader** 这一层。

### 2.2 符号哈希与 EQ 哈希表

包查找依赖符号名哈希（`%LOOKUP-SYMBOL` 同时比较
`SYMBOL-NAME-HASH` 和名字字符串）。符号的 hash slot 还参与
`SYMBOL-HASH`/`SXHASH`，很多全局表是 `:TEST 'EQ` 且以符号为键。

所以“先构建完，再把所有符号改名”并不安全：

- 只改名字不改 hash slot：包表里按新名字算出的哈希与旧哈希不一致，
  查找失败。
- 同时改 hash slot：所有以该符号为键的 EQ 哈希表都会失效。
- 重建包表仍解决不了 EQ 表问题，而且已编译代码里还有符号对象引用。

因此推荐让 target 符号**从 genesis 出生时就是小写**，哈希也从第一天
按小写名字计算，避免事后迁移。

### 2.3 源码里故意用大小写区分的符号

SBCL 源码中有一些依赖“大小写不同 = 不同符号”的写法。改 modern mode
时必须重新设计，否则同一包内会撞名：

- `src/code/backq.lisp` 用 `|List|`、`|List*|`、`|Append|`、`|Vector|`
  作为反引号展开的内部标记，刻意避开继承自 `CL` 的大写函数名。
- `src/code/external-formats/enc-*.lisp` 同时定义
  `:latin-3` 和 `:|latin-3|` 这类大小写两套别名。
- `src/pcl/class-init.lisp` 有 `|STRUCTURE-OBJECT class constructor|`
  这种带空格/大小写的内部名字。
- 在标准 2.6.0 镜像里扫描一下，能发现约 60 组“小写化后会重名”的
  符号，以及 70 个左右带字母但本来就不是全大写的符号。
  `tools/scan-symbol-case.lisp` 可以复现这个统计。

这些问题只能在源码里用 `#+modern`/`#-modern` 或改名解决。

### 2.4 运行期按字符串找符号/包的地方

编译后的代码中有些字符串是直接拿来查符号/包的，大小写翻转后会失效：

- `src/code/format.lisp` 的 `~/name/` 用 `NSTRING-UPCASE` 处理函数名。
- `src/code/bit-bash.lisp`、`stream.lisp`、`fd-stream.lisp` 等处用
  `(INTERN (FORMAT NIL "UB~D-BASH..." 8) "SB-KERNEL")` 一类方式生成
  然后调用内部函数。
- 多个文件里有运行期的 `(FIND-PACKAGE "SB-KERNEL")` 之类调用。
- `src/runtime/save.c` 用 `find_symbol("+SAVE-LISP-CLOBBERED-GLOBALS+", ...)`
  和 `find_symbol("*LINKAGE-INFO*", ...)` 查符号；符号小写后这里必须改。

### 2.5 生态

即使 core 能跑，ASDF、SBCL contrib 和大量第三方库也有硬编码的大写包名、
大写字符串或依赖 ANSI reader 的生成代码。ASDF 对 Allegro modern mode
有一些适配，但没有现成的“SBCL modern”支持。这是从“core 能启动”到
“日常可用”之间最大的一块工作。

## 3. 方案比较

### 方案 A（推荐）：构建期 `:modern`，在 genesis/warm-load 处转换

host 阶段保持 ANSI；target 符号/包从 genesis 开始就是小写。

优点：

- 符号哈希、包表、EQ 哈希表都从正确的大小写出生，没有事后迁移问题。
- host 仍可用普通 ANSI SBCL，不需要先有一个 modern Lisp。
- 不要求机械改写所有源码 token；大部分源码可以继续由 ANSI host 读取，
  只在真正依赖大小写的地方加 `#+modern` 条件。
- 更接近一个可维护的上游分支。

缺点/成本：

- 需要改 genesis 和 warm FASL loader，理解自举流程。
- 需要处理上面列出的源码大小写假设。
- **modern SBCL 暂时不能作为构建自己的 host**（其 reader 默认 preserve，
  构建脚本/源码还假设 ANSI host）。初期仍需“普通 ANSI SBCL 作为 host
  构建 modern target”。让 modern SBCL 自举是后续里程碑。

关键改动点：

1. `src/cold/base-target-features.lisp-expr` 增加公开特性 `:modern`，
   从而支持 `sh make.sh --with-modern`。
2. `src/compiler/generic/genesis.lisp`：
   - `ALLOCATE-SYMBOL`：写入 target core 前把符号名转小写，并用小写名
     计算/写入 hash；host 侧 `cold-intern-info` 的映射仍以 host 符号为键。
   - `INITIALIZE-COLD-PACKAGE`：包名、nickname、`keys` 槽都写小写。
   - 确保 `cold-intern` 的 host 端查找键不被大小写改动影响。
3. `src/code/load.lisp`：warm init 加载 host 生成的 FASL 时，把 FASL
   里的符号名和包名转小写再 `%INTERN`/找包。必须用一个只存在于
   bootstrap 阶段的开关控制，**不能**让普通 modern 镜像加载用户代码时
   也小写化，否则大小写敏感就没了。
   - 相关入口：`aux-fop-intern`、`fop-named-package-save`、
     `fop-uninterned-symbol-save`。
4. `src/code/readtable.lisp` / `reader.lisp` / `print.lisp`：target 的
   初始 readtable 设为 `:PRESERVE`，并决定 `*PRINT-CASE*` 的默认值。
   （`:PRESERVE` 下 printer 会按符号名原样输出，*PRINT-CASE* 不再主导。）
5. `make-target-2-load.lisp` 等 target 阶段脚本里，公开 features 列表是
   通过大写字符串 `read-from-string` 构造的；modern target 上要改用
   小写，否则会生成大写关键字，和 genesis 产生的小写关键字对不上。
6. 源码中运行期按名字查包/生成符号名的地方，在 `#+modern` 下使用小写；
   注意区分“host 编译期求值的 `#.` 形式”（host 包仍是大写）和
   “target 运行期代码”（包名已小写）。
7. `src/runtime/save.c` 按 `:modern`（或新的 C 宏）使用小写的
   `find_symbol` 参数。

### 方案 B：构建出 ANSI 镜像后再做“镜像改名”

先正常 build 一个镜像，在 `save-lisp-and-die` 之前遍历所有 package /
symbol，把名字改成小写，再保存。

这条路的吸引力是快、对自举零侵入；但会遇到 2.2 的哈希/EQ 表问题。
可能的缓解手段是在构建期就让名字哈希“忽略大小写”（查询时先 upcase，
名字比较仍精确），这样旧 hash slot/包表可继续工作；但这要求：

- 源码里所有符号出生时都是全大写（避免小写名的 hash 对不上），
  即也要清理 2.3 的可变大小写符号；
- 处理包名大小写与 C runtime；
- 接受“哈希按大小写折叠、名字仍大小写敏感”的特殊实现。

可以拿它做概念验证，但不建议作为最终架构：它依赖镜像内已有对象的
哈希/表结构细节，而且已编译代码里同时引用了大小写两套符号时，合并
identity 很麻烦。

### 方案 C：只改 reader 的“伪 modern”

只设 `readtable-case :preserve`，再用兼容包/别名把标准符号映射过去。
特殊操作符、`SYMBOL-NAME`、`FIND-SYMBOL` 等无法满足 modern 语义，
不是真正的 modern mode。只适合作为临时编码风格。

## 4. 建议的里程碑

### M0：基线与工具（当前）

- 用 `.reference/sbcl` 的源码做基准。
- 跑通未修改 SBCL 的 `make.sh`，记录构建时间和测试基线。
- 用 `tools/scan-symbol-case.lisp` 建立“大小写不变量”检查：
  modern 构建前的镜像中，除真正需要的内部符号外不应存在
  大小写变体导致的重名。

### M1：最小可启动 modern core

- 加 `:modern` 特性和 genesis/loader 转换。
- 暂且只要求：target 能启动，`CL`/`KEYWORD`/`SB-*` 符号名小写。
- 预计最先暴露的问题：genesis 包表、warm FASL 符号解析、
  `*FEATURES*` 构造、初始 readtable。

### M2：源码假设清理

- 处理 2.3 的符号重名（backq、external formats、PCL）。
- 处理 2.4 的运行期字符串查找和生成符号名。
- 用 `#+modern` 分支保持 ANSI 构建不受影响。

### M3：自举与用户代码

- modern core 能 `compile-file`/`load`/保存新 core。
- 修 C runtime 的符号名查询。
- 冒烟测试：

```lisp
(readtable-case *readtable*)        ; => :preserve
(symbol-name 'car)                  ; => "car"
(symbol-name 'nil)                  ; => "nil"
(find-symbol "CAR" "CL")            ; => NIL
(find-symbol "car" "CL")            ; => :EXTERNAL
(eq (read-from-string "foo")
    (read-from-string "Foo"))       ; => NIL
(member :sbcl *features*)           ; => 非 NIL
```

### M4：ASDF / contrib / 日常库

- 先移植 SBCL 自带 contrib，再处理 ASDF/Quicklisp 常用系统。
- 这一步往往比 core 本身更耗时；建议把“SBCL modern core”和
  “modern 生态”分开评估。

## 5. 还可以考虑的其他路

- **Allegro CL**：商业实现，modern mode 是官方功能，语义可作参考。
- **CLISP `-modern`**：开源实现，已有 `-modern` 和
  case-sensitive package 支持，源码/文档可作为设计参考。
- 如果目标只是“用起来像 modern mode”，而不是“修改 SBCL 本身”，
  直接使用这些实现比移植 SBCL 划算得多。

## 6. 参考资料

- Allegro CL case mode / modern mode 文档：
  <https://franz.com/support/documentation/current/doc/case.htm>
- CLISP Package Case-Sensitivity（`-modern`）：
  <https://www.gnu.org/savannah-checkouts/gnu/clisp/impnotes/package-case.html>
- sbcl-devel 2007 “Downcase symbol names” 讨论：
  <https://sourceforge.net/p/sbcl/mailman/sbcl-devel/thread/20070704090023.GP4087%40lavos.net/>
- SBCL 源码：`.reference/sbcl`（SBCL 2.6.10）
