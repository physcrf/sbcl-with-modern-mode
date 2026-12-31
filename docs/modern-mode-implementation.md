# SBCL modern mode 实现记录

本文件记录本次 modern mode 实现的实际做法、关键修正和验证结果。目标语义
见 [README.md](../README.md) 与 [modern-mode-minimal.md](modern-mode-minimal.md)。

## 1. 总体流程

本节描述转换式 modern 路径（`sh make.sh --with-modern`）：由 ANSI host 构建，
在保存前调用 `modernize-image`。原生 modern 路径
（`--with-modern-native`，符号从创生起为小写，不在最终化时改名）见第 7 节。

- 构建特性 `:modern` 在 `src/cold/base-target-features.lisp-expr` 中作为
  可选公开特性加入，默认值为 NIL。通过 `sh make.sh --with-modern` 打开。
- host 阶段和中间构建仍按 ANSI 方式自举，不改变 SBCL 的 host 启动过程。
- 在最终保存之前，`make-target-2.sh` 调用
  `sb-impl::modernize-image`，把当前 ANSI 镜像转换成 modern 镜像，然后
  `sb-ext:save-lisp-and-die`。
- `modernize-image` 的顺序：
  1. 检查转换前所有带字母的 interned 符号名都是全大写，否则报错；
  2. 安装大小写折叠的 name-hash 查询；
  3. 把所有符号名转成小写；
  4. 把包名转成小写，并把旧名字/旧 nickname/小写拼写保留为 nickname；
  5. 把标准 readtable 和当前 `*readtable*` 的 case 设为 `:preserve`；
  6. 设置 `*modernized*` 和（在最终镜像启动时）`*print-case*`。

实现主体在 `src/code/modern.lisp`。

## 2. 符号哈希：不重建包表

SBCL 的 package symbol table 用 `CALC-SYMBOL-NAME-HASH` 计算查询哈希，再
比较 `SYMBOL-NAME-HASH` 和符号名。若只把符号名改小写而不改哈希，旧槽位
中的哈希（按大写名字计算）会与新查询不匹配。

实现选择了最小的破坏方式：

- 不改任何符号的 hash slot，也不重建包表或 EQ 哈希表。
- 在转换后把 `CALC-SYMBOL-NAME-HASH` 重定义为一个包装函数：查询时先把
  查询字符串 `STRING-UPCASE`，再调用原函数。
- 最后的符号名比较仍然使用 `STRING=`，因此查找仍严格区分大小写。

这样，旧符号的 hash 槽仍是大写名的哈希；查询小写名时也计算大写名的
哈希，但只有名字精确相等（大小写也相等）才会命中。

`CALC-SYMBOL-NAME-HASH` 被声明为 `NOTINLINE`（在 `:modern` 构建中），
确保运行期重定义能生效。

## 3. 符号名 setter 与 GC

SBCL 原本没有公开的“修改已有符号名字”的 setter。实现增加了：

- `SYMBOL-NAME` 槽的 `:set-trans %set-symbol-name`（`objdef.lisp`）；
- 由于符号经常位于 static 或 immobile fixedobj 空间，setter 不能使用普通
  的 card-marking 路径，必须在 `src/compiler/x86-64/cell.lisp` 的
  `set-slot` VOP 中使用 symbol 专用 write barrier。否则新分配的符号名字
  符串可能在全 GC 后丢失；
- symbol 名称的 GC 扫描本身会处理 `decode_symbol_name`，但
  `src/runtime/immobile-space.c` 的 `fixedobj_points_to_younger_p` 原先
  假设“符号名一定比符号老”，不检查 name 槽。modern 模式会替换符号名，
  因此该判断在 `LISP_FEATURE_MODERN` 下也检查 name 槽。

没有这两个 GC 相关修正时会看到：full GC 后部分符号（尤其汇编指令名）
从包里“消失”，或符号名指向已回收对象。最终版本通过了转换后的
GC、保存和重新启动。

## 4. 包名与源码兼容

### 包名

标准包在最终化时改成小写名字，同时保留旧的大小写名字（包括旧 nickname）
作为 nickname。这样：

- `(find-package "COMMON-LISP")` 和 `(find-package "common-lisp")`
  都能找到同一个包；
- `(find-symbol "car" "CL")` 使用小写包名或旧大写别名都可工作；
- `DEFPACKAGE` 和包查找在 modern 模式下还会尝试把旧式全大写包名设计符
  转成小写再查。

### 旧式源码

bundled contrib 的源码保留了大量 ANSI 风格写法：全大写的字符串设计符、
大写符号名（如 `NIL`、`SOCKINT::EAGAIN`）、在宏展开期用 `FORMAT` 拼接
名字等。为了让它们在 modern core 中仍然能够构建：

- `contrib/make-contrib.lisp` 在 modern 构建中把读取这些源码的
  `*readtable*` 设成 `:downcase`（仅影响 bundled contrib 的构建，不影响
  modern 镜像的默认 reader）；
- `DEFPACKAGE` 中的字符串/符号设计符会把全大写旧式名字规范化为小写；
- 修正了少数直接依赖 ANSI 大小写的源码位置，例如
  `sb-grovel` 的 `C-STRING` 特化器、`sb-posix` 的 C 名到 Lisp 名转换、
  `sb-simd` 的名字构造、`sb-manual` 文档解析中的符号查找等；
- `sb-ext:*print-case*` 在 modern 启动后默认为 `:downcase`，这样
  `FORMAT` 里用 `~A` 打印符号时不会把生成的名字又变成大写。

## 5. 运行期大小写兼容修正

除了符号查找本身，以下代码在 modern 模式下也需要大小写适配：

| 位置 | 问题 | 修正 |
| --- | --- | --- |
| `src/code/loop.lisp` | LOOP keyword 表用字符串键；旧表键是大写 | 在 modern 表中统一大写化键和查询 |
| `src/compiler/srctran.lisp` | `CxR` source transform 只接受 `#\A`/`#\D` | 使用 `CHAR-UPCASE` |
| `src/code/primordial-extensions.lisp` | `SYMBOLICATE` 拼接旧式大写前缀 | modern 下把全大写字符串片段转小写 |
| `src/compiler/seqtran.lisp` | fill transform 查找大写 `UB*-BASH-FILL` | 用 `MODERNIZED-NAME` 产生当前模式的名字 |
| `src/compiler/assem.lisp` | assembler 查找 `M:` instruction macro | modern 下使用小写 `m:` 名 |
| `src/compiler/dump.lisp`、`src/code/load.lisp` | FASL 头部中的 backend implementation 名大小写 | 现代镜像下写小写；加载时用 `STRING-EQUAL` |
| `src/runtime/coreparse.c`（被 `x86-64-arch.c` 等调用） | C 侧按大写名字查找汇编例程 | 现代运行时大小写不敏感匹配 |
| `src/runtime/save.c` | 保存时按大写名字查找内部特殊符号 | 现代运行时使用小写名字 |
| `src/code/cold-init.lisp` | 每次 core 启动时会重置 `*print-case*` | modern 镜像启动时设为 `:downcase` |
| `src/code/cross-float.lisp`、`validate-float.lisp`、`src/cold/shared.lisp` | xfloat 数学记录文件含大写的符号名/read-time-eval 形式 | 生成时小写化符号，校验时在 modern reader 下按大小写不敏感方式读旧文件 |

所有与 modern 路径有关的修改都通过 `:modern` 条件或运行期
`*modernized*` 标志隔离，ANSI 构建走原路径。

## 6. 验证记录

- 完整 modern 构建退出码 0，包含 core 与 21 个 contrib；日志为
  `build-modern-16.log`。
- `tools/modern-mode-smoke-test.lisp` 全部通过。
- 在 modern core 中 `compile-file` 并加载包含 `defstruct`、`loop`、
  `cadr`、`make-string :initial-element` 的源文件，结果正确，自动生成的
  构造器名为小写。
- 加载 ASDF/UIOP，加载一个临时 ASDF 系统并调用其导出函数成功。
- 加载并调用 `sb-posix`、`sb-bsd-sockets`、`sb-md5`。
- `save-lisp-and-die` 保存子 core 后重启，`*print-case*`、
  `readtable-case`、小写符号名和用户函数均保持。
- 另外在独立副本中用未打开 `:modern` 的 `make.sh` 验证 ANSI 构建路径
  （见 `build-ansi-final.log`）。

## 7. 原生 modern 构建（native）

原生 modern 构建用固定的转换式 modern SBCL（stage-0）作为一次性的 bootstrap
host，直接产生符号/包名从小写创生的 stage-1，并由 stage-1 自举 stage-2。与
转换式路径不同，native 路径不在保存前改名。

- 入口：`sh make.sh --with-modern-native --xc-host=<path>/tools/native-host.sh`。
  [tools/native-host.sh](../tools/native-host.sh) 默认使用
  [stage0/](../stage0/)；构建 stage-2 时设置
  `SBCL_NATIVE_HOST=<path>/stage1`。
- target 符号名从创生起为小写：构建期 host/target reader 折叠 legacy 转义
  符号；target `INTERN`/`FIND-SYMBOL` 在构建期折叠字符串名；`SYMBOLICATE`/
  `%SYMBOL-CONCAT` 折叠 interned 生成名。此前竖线转义的 `BACKQ-LIST` 等名字
  在 host 读取时为大写、genesis/FASL 路径又将其小写化，导致构建期 ecase
  perfect-hash 表与运行时符号 hash 不一致；在读取/名字生成阶段统一小写后
  解决。只有 target 符号被折叠；host-only 源保留大小写，以免破坏 C 标识符
  生成。最终镜像的 reader 仍为 `:preserve`。
- 哈希：native 镜像使用大小写敏感的 target `calc-symbol-name-hash`，不安装
  转换式的大小写折叠查询包装；包表和符号 hash slot 按小写名字建立。
  NIL 的 name hash 为 0，`calc-symbol-name-hash` 同时识别 `"nil"` 和
  `"NIL"`。
- 构建期/最终化：`!cold-init` 一开始即绑定 `*modernized*`（native T，转换式
  NIL），native 另绑定 `*fold-symbol-case*`；native 下 `modernize-image` 会
  报错，target-2 改用 `initialize-native-modern-image`/
  `finalize-native-modern-image`，后者在保存前关闭折叠并恢复 reader 为
  `:preserve`。`:modern-native` 在 feature 清理后只保留在
  `sb-impl:+internal-features+`，不作为最终公开特性。
- 兼容层：`DEFPACKAGE`、`FIND-PACKAGE` 回退等保留给构建脚本、contrib 和
  旧式源码；最终镜像的 `FIND-SYMBOL`/`INTERN` 仍严格区分大小写。
- 验证：[tools/native-modern-verify.lisp](../tools/native-modern-verify.lisp)
  检查 feature、reader/print-case、全部 interned 符号和包名大小写、hash slot
  与 `calc-symbol-name-hash` 的一致性、NIL hash、quasiquote 及 legacy 包查找。
  完整构建（含 21 个 contrib）、modern smoke test、ASDF/UIOP、临时 ASDF 系统、
  contribs、save/restart 和 ANSI/转换式回归均已通过；日志见
  [build-stage1-final.log](../build-stage1-final.log)、
  [build-stage2-final.log](../build-stage2-final.log)、
  [build-ansi-current2.log](../build-ansi-current2.log) 与
  [build-modern-current2.log](../build-modern-current2.log)。

## 8. Gate 2：测试与源码现代化

Gate 2 在 x86-64 Linux 上完成了发布质量检查，详细验收结果与决策见
[native-modern-mode-task.md](native-modern-mode-task.md) §5.1。

- 完整 SBCL 测试套件在固定 stage-2 上通过：0 个 Failure/Unhandled Error/
  Invalid exit status，仅保留上游已知 expected failure 和 skipped/broken；
  日志见 [gate2-tests-final.log](../gate2-tests-final.log)。
- 测试、源码和 contrib 中的 ANSI 大写符号 token 与 legacy 转义符号按现代
  小写语义现代化；工具见 [tools/modernize-lisp-case.py](../tools/modernize-lisp-case.py)、
  [tools/modernize-escaped-symbols.py](../tools/modernize-escaped-symbols.py) 与
  [tools/modernize-shell-tests.py](../tools/modernize-shell-tests.py)。
- 修复了现代 reader 下的字符串形式符号名/命令匹配问题，例如 readably 打印
  数组的 `:element-type`、build-script feature 检查的 `"t nil"`、最终 native
  镜像中 build-script designator 兼容层的自动启用，以及调试器命令大小写不敏感
  匹配。
- 性能基准见 [gate2-benchmark-native.log](../gate2-benchmark-native.log) 与
  [gate2-benchmark-converted.log](../gate2-benchmark-converted.log)：native
  `find-symbol`/`intern` 热路径 0 bytes consed；转换式 stage-0 的
  case-folded name-hash 包装仍有分配。保存/线程/大堆验证记录见
  [gate2-stress.log](../gate2-stress.log)。
- 独立副本中的当前源码 ANSI 与转换式 modern 构建回归通过，日志见
  [build-ansi-gate2.log](../build-ansi-gate2.log)、
  [build-modern-gate2.log](../build-modern-gate2.log) 及对应 core 检查
  [gate2-ansi-check.log](../gate2-ansi-check.log)、
  [gate2-modern-check.log](../gate2-modern-check.log)。
