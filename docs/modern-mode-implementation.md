# SBCL modern mode 实现记录

本文件记录当前（Gate 3）实现的实际做法、关键修正和验证结果。目标语义见
[README.md](../README.md)。Gate 1（原生构建与自举）和 Gate 2（发布质量）
的历史过程见 [native-modern-mode-task.md](native-modern-mode-task.md)。

Gate 3 的核心变化是**删除运行期内部大小写折叠和转换式 modern 构建路径**。
当前只有 native modern 构建：target 符号和包名从创生起就是小写，最终镜像
不再做任何改名，运行期查找和名字生成也不再折叠大小写。

## 1. 总体流程

- 入口只有
  `sh make.sh --with-modern-native --xc-host=<path>/tools/native-host.sh`。
  `--with-modern`（转换式构建）已被删除并直接报错；未指定
  `--with-modern-native` 时 `make-config.sh` 拒绝配置构建。
- 构建链：
  - `stage0/`：固定的早期转换式 modern SBCL，只作为一次性 bootstrap host。
    当前源码树不再产生这种镜像。
  - `stage1/`：由 stage-0 构建出的第一个原生 modern 镜像，target 名字
    从创生起为小写，保存前不改名。
  - `stage2/`：由 stage-1 自举得到的原生 modern 镜像。
- 构建宿主通过 [tools/native-host.sh](../tools/native-host.sh) 和
  [tools/native-host-init.lisp](../tools/native-host-init.lisp) 读取旧式
  构建脚本/target 源码。这个 shim 只在构建宿主进程中生效，见第 5 节。
- target 镜像自身的 reader 在 cold-init 阶段就被设为 `:preserve`，
  `*print-case*` 为 `:downcase`。`src/cold/warm.lisp` 等 warm-load 源码
  已经迁移为小写，因此 preserve reader 可以直接加载它们。
- 保存前，[make-target-2.sh](../sbcl/make-target-2.sh) 调用
  `sb-impl::finalize-modern-image`，然后执行
  `sb-ext:save-lisp-and-die`。该函数不做符号或包改名，只设置最终打印/
  读取默认值并清理与包名同名的 keyword（见第 6 节）。

## 2. 运行期严格语义

当前目标镜像已经没有运行期内部大小写折叠：

- **Reader**：删除 modern-native 的名字小写化分支；默认
  `readtable-case` 为 `:preserve`。读取 `Foo` 和 `foo` 会得到不同符号。
- **`FIND-SYMBOL` / `INTERN`**：删除 modern 模式下的名字折叠，始终按
  传入字符串精确查找/创建。
- **`FIND-PACKAGE`**：删除大小写回退；`"COMMON-LISP"` 不是
  `"common-lisp"` 的别名。
- **`DEFPACKAGE`**：删除 `normalize-name`，包名、nickname 和导出符号名
  按传入拼写创建。
- **`SYMBOLICATE` / `%SYMBOL-CONCAT`**：不再把全大写片段转成小写，直接
  按拼接结果创建名字。调用方需要自己提供所需大小写。
- **`FORMAT`**：用户函数名不再自动大写；format directive 本身仍按 CL
  标准大小写不敏感。
- **外部格式（external format）**：不再在查找时做 modern 大小写规范化；
  别名表只保留小写形式，例如 `:euc-jp`/`:eucjp`、
  `:shift_jis`/`:sjis`/`:cp932`、`:mac-roman`/`:macroman`。
- **`FD-STREAM`**：删除 modern 下的 external-format 名规范化代码。
- **Debugger**：内置命令和 alias 名使用小写；命令匹配用 `STRING=`，
  不再大小写不敏感。帮助和提示文本中的命令名也同步为小写。
- **符号名哈希**：删除 case-folded name-hash 的安装和包装；
  `calc-symbol-name-hash` 按真实（小写）符号名计算。NIL 的特殊哈希分支
  只识别小写 `"nil"`。
- **状态变量**：镜像中不存在 `*modernized*`、`*fold-symbol-case*`、
  `modernized-name`、`case-converted-name` 等转换期接口。

以下标准 CL 大小写不敏感行为**不是**内部折叠，仍然保留：
`STRING-EQUAL`、`CHAR-EQUAL`、`APROPOS`/`APROPOS-LIST`、`NAME-CHAR`、
logical pathname 匹配、`FORMAT` directive、`YES-OR-NO-P`、LDB 的
convenience 匹配等。

## 3. 删除转换式路径和改名机制

- 删除 `src/code/modern.lisp` 及其在 `src/cold/build-order.lisp-expr` 中的
  引用。
- 删除 `modernize-image`、`initialize-native-modern-image`，以及它们使用
  的最终改名、大小写折叠 name-hash 安装和双列表包查找逻辑。
- 删除 target 运行期的：
  `*modernized*`、`*fold-symbol-case*`、`modernized-name`、
  `case-converted-name`、`%symbol-concat` 的大写片段折叠、reader 的
  modern-native downcase 分支、`FIND-PACKAGE` 大小写回退、
  `DERFIND-SYMBOL`/`INTERN` 的名字折叠、`DEFPACKAGE` 的
  `normalize-name`、`find-package-xform` 的 modernized 双列表、
  `FORMAT` 用户函数名 upcase、`FD-STREAM` 的 modern 规范化块、
  case-folded name-hash 及其安装函数。
- `cold-init.lisp` 在 modern 镜像启动/冷初始化时直接把 readtable 设为
  `:preserve`，`*print-case*` 设为 `:downcase`。
  `finalize-modern-image` 保留为保存前的最后清理步骤，但不改名。
- `make-target-2.sh` 不再按构建模式调用转换/初始化函数，直接加载
  `warm.lisp`，保存前调用 `(sb-impl::finalize-modern-image)`。
- `make-target-2-load.lisp` 的 precious-internals 列表只保留
  `sb-impl::finalize-modern-image`；预编译 feature 列表、树摇/包字符串
  查找等都改为小写精确拼写。
- `make-config.sh`：`--with-modern` 报错说明转换路径已删除；
  `--with-modern-native` 才设置 native 构建；未请求 native modern 时配置
  失败。

## 4. Target 源码迁移

删除运行期折叠后，所有依赖“内部自动折叠”的源码位置都必须提供真实的
小写名字。主要迁移如下：

- 运行期源码、PCL、contrib 和测试中，传给 `INTERN`、`FIND-SYMBOL`、
  `MAKE-SYMBOL`、`FIND-PACKAGE`、`SYMBOLICATE`、`PACKAGE-SYMBOLICATE`、
  `KEYWORDICATE`、`%SYMBOL-CONCAT`、`GENSYMIFY*` 等的大小写敏感字符串
  改为小写。
- PCL 的符号名字符串（`.ARG`、`.SLOTS`、`WRAPPER-`、`*THE-CLASS-`、
  `.P`、`.D`、`.L`、`EFFECTIVE-METHOD-GENSYM-` 等）和转义符号名迁移为
  小写。
- `DEFSTRUCT` 的大写 `:conc-name` 前缀（`FLONUM-`、`THREAD-`、
  `SYMTBL-`、`SC-`、`ASM-` 等）改为小写，否则会生成大写访问器名。
- `loop.lisp` 的 keyword 表去掉 `STRING-UPCASE`，按真实符号名作键。
- `irrat.lisp` 的 `def-math-rtn` 不再 `STRING-UPCASE`。
- `srctran.lisp` 的 CxR transform 接受小写 `a`/`d`；`setf-funs.lisp`
  的 `c*r-function-p` 同样使用小写字符。
- Unicode 相关代码（`target-unicode.lisp`、`ucd.lisp`）在生成/查找
  符号名时使用小写。
- 反汇编器：`collect-inst-variants` 的默认打印名不再生成大写 interned
  符号；助记符按小写显示，x86-64 寄存器显示仍保留大写字符串。
- x86-64 汇编器用于构造符号的寄存器名显式 `STRING-DOWNCASE`，但显示
  向量仍使用大写寄存器名。
- `fd-stream.lisp` 的 routine 名字符串、`bit-bash.lisp`/`seqtran.lisp`
  的 basher 名字、`format.lisp` 的名字构造等改为小写。
- genesis：`target-package-name`/`target-symbol-name` 在 `:modern` 下
  返回小写；tail 比较改用 `STRING=`；NIL/T 等静态符号使用小写名；
  `PACKED-DEBUG-FUN-` 等构造改为小写。
- 外部格式别名表只保留小写名字；`eucJP`/`Shift_JIS`/`MacRoman` 这类
  mixed-case 别名已删除。
- `package.lisp` 的预分配包 ID 表使用小写名字，`package-id` 用
  `STRING=` 比较；`src/cold/shebang.lisp` 的后端汇编包名使用小写。
- `symbol.lisp` 的 NIL name-hash 特判使用小写 `"nil"`，不再
  `CHAR-EQUAL`。
- Debugger 命令名、帮助文本、单步提示、`sb-manual` 文档示例同步为小写。
- `M:` 汇编宏指令约定继续使用小写 `m:`；相关字符串和宏名已迁移。
- 测试中的预期字符串、反汇编断言、shell 测试片段和查找用符号名同步
  迁移。部分原本因大写 `FIND-SYMBOL` 返回 NIL 而空跑的测试，现在会按
  小写名字真正执行。

构建期继续保留少量 `#+modern` 条件，用于设置 modern 语义本身（例如
readtable/print-case 默认值、NIL hash、`finalize-modern-image`、符号名
setter）；`#-modern`/`#-modern-native` 分支在当前构建配置下不会执行。

## 5. 构建期 host shim（不属于最终镜像）

构建脚本并未完全迁移为现代源码风格，因此构建宿主进程仍保留 ANSI 兼容。
需要与 target 符号名一致的构建期数据（例如导出表和 warm-load feature
字符串）已使用小写拼写：

- `tools/native-host.sh` 在 `SBCL_MODERN_NATIVE=true` 时加载
  `tools/native-host-init.lisp`。
- shim 把 host reader 设为 `:downcase`；在读取 target 源码时把竖线转义
  中的字符也折叠为小写（host-only 源仍可保留大小写，以免破坏 C 标识符
  等用途）。
- shim 包装 host 的 `INTERN`、`FIND-SYMBOL`，对字符串名字做
  `STRING-DOWNCASE`；包装 `FIND-PACKAGE`，在精确查找失败后尝试小写
  设计符。这些包装让旧式构建脚本和宏展开期名字构造仍能构建 native
  target。
- 这只影响**构建宿主进程**。最终镜像中的 reader、`INTERN`、
  `FIND-SYMBOL`、`FIND-PACKAGE`、`DEFPACKAGE` 没有这些折叠行为。

`output/xfloat-math.lisp-expr` 是构建期产物，可能含大写符号名；构建工具
在读取/校验时显式处理这种旧格式，它不进入最终运行核心。

## 6. 包名、哈希与 GC 基础设施

- 标准包和 nickname 只有小写名字。`*preassigned-package-ids*` 使用小写
  拼写，`package-id` 用 `STRING=`。
- 包表和符号 hash slot 在创建时按小写名字建立，与
  `calc-symbol-name-hash` 的结果一致；没有运行时重定义包装。
- `finalize-modern-image` 设置 `*print-case*`/readtable-case，并清理
  读取源码时产生的、与包名同名的非 feature keyword（例如 `:sb-c`）。
  否则这些 keyword 会让 `hide-packages` 的可达性检查误判包名仍被引用。
- 包名在创建/重命名时复制为独立字符串，避免与 keyword 名称或代码常量
  共享同一个字符串对象。
- 符号名 setter（`%set-symbol-name`）和 symbol 专用 write barrier 是
  早期实现为批量改名引入的低层设施，仍然保留在运行时中；但当前镜像
  不再用它们做批量转换。`immobile-space.c` 中关于符号名替换的注释属于
  该历史设施。

## 7. 验证记录

所有验证均在 x86-64 Linux 上完成：

- 最终 stage-1 全量构建（core + 21 个 contrib），日志
  [build-nofold-stage1.log](../build-nofold-stage1.log)。
- 最终 stage-2 以固定 stage-1 为宿主自举构建，日志
  [build-nofold-stage2.log](../build-nofold-stage2.log)。
- stage-1 的 `hide-packages`、`genheaders`、`elfcore` shell 测试通过，
  日志 [gate-nofold-shell-stage1.log](../gate-nofold-shell-stage1.log)。
- 最终 stage-2 的 smoke test 和
  [tools/native-modern-verify.lisp](../tools/native-modern-verify.lisp)
  通过，日志 [gate-nofold-smoke-stage2.log](../gate-nofold-smoke-stage2.log)
  和 [gate-nofold-verify-stage2.log](../gate-nofold-verify-stage2.log)。
  verify 确认镜像中不存在 `*modernized*`/`*fold-symbol-case*`，没有大写
  符号名或包名，并确认 `STRING-EQUAL`/`CHAR-EQUAL`/`APROPOS`/`NAME-CHAR`/
  `FORMAT` directive 等标准 CL 大小写不敏感行为仍正常。
- `--with-modern` 和非 native 配置被 `make-config.sh` 拒绝，日志
  [gate-nofold-config.log](../gate-nofold-config.log)。
- 最终 stage-2 的完整 SBCL 测试套件通过，日志
  [gate-nofold-tests.log](../gate-nofold-tests.log)。报告中没有
  `Failure`、`Unhandled Error` 或 invalid shell test exit status，剩余为
  上游已知 expected failure 和 skipped 测试。
- 此前的 Gate 1/2 构建和验证记录（包括当时仍存在的 converted/ANSI
  回归构建）保留在任务页中，作为历史记录。

## 8. 已知边界与例外

- `sb-manual` 是生成手册的文档工具，不在最终 runtime image 中。它仍保留
  `find-package-for-documentation`/`find-symbol-for-documentation` 的大小写
  回退和读取手册源码时的 `:downcase`，因为 bundled 手册源使用 PAX 风格的
  大写 markup。这是文档生成工具的输入格式兼容，不是核心运行期查找语义。
- 部分 contrib（如 `sb-simd`、`sb-posix`、`sb-bsd-sockets`）为各自 API
  命名保留显式 `#+modern (string-downcase ...)`；这是 API 命名规则，
  不是核心符号/包查找折叠。
- `src/code/target-alieneval.lisp` 中从 C 名推导 Lisp 名时按历史约定
  `STRING-DOWNCASE`，属于 alien 接口的命名约定，不是符号查找折叠。
- `xfloat-math.lisp-expr` 等构建期产物见第 5 节。
- 非 x86-64 平台未在本机验证。
