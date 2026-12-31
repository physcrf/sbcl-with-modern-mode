# 第三方 CL 库 modern 移植任务页

> 状态：`completed`（待效果确认）（2026-12-31 立案；2026-12-31 完成第三方闭包移植）。
> 来源：作者要求「查看 eikonal roadmap，准备移植里面提到的 CL 库」；
> 后续要求「开始移植，每个库一个目录，都放本目录下」；
> eikonal roadmap §6 的 SB1.1/SB1.2。
> 范围：eikonal editor 与 chat harness 依赖闭包中的第三方 CL 库，在 sbcl+
> 严格 modern 语义下可重复构建、可加载；固定版本并保留最小补丁。
> 本轮不做：不改 eikonal 源码（SB1.3）；不修改 Quicklisp dist；
> 不启用运行期全局大小写折叠；不重写 CFFI/CLIM/字体/HTTP/TLS/SQLite；
> 不删除 cl-autowrap/cl-plus-c/cl-json 生成链；不改数学/文档 DSL 语义；
> 不切换默认 SBCL 入口。
> 相关：[README](../README.md)、[native modern mode task](native-modern-mode-task.md)、
> [modern-mode-implementation](modern-mode-implementation.md)、
> [libraries.sexp](../../ports/libraries.sexp)、
> eikonal `~/.quicklisp/local-projects/eikonal/documentation/roadmap.md`。

## 0. 一句话

用「构建期小写读取编译 + 运行期严格 `:preserve` + 少量库级补丁」让
editor/harness 的第三方 CL 依赖闭包在 sbcl+ 上可重复构建和加载；运行期
不打开 `*fold-symbol-case*`，也不把兼容模式当作验收。

## 1. 现状与实施结果（2026-12-31）

- sbcl+ 本体 Gate 3 已完成，当前 stage-2 为 2.6.10，带 `:modern`；
  `(readtable-case *readtable*)` 为 `:preserve`，`*print-case*` 为 `:downcase`。
- eikonal roadmap §6.2 记录：eikonal 仍运行在标准 SBCL（本机 2.6.0.debian）
  和原版 Quicklisp 依赖上，本路线尚未开工。此前只在兼容模式（运行期
  `readtable-case :downcase` 加 `sb-impl::*fold-symbol-case*`）下验证过
  editor/harness 可加载；严格 modern 仍需逐库移植。
- 本轮已完成第三方闭包的物化：仓库根下 **50 个库目录**，对应 **55 个第三方
  ASDF 系统**；每个库一个目录。`ports/libraries.sexp` 记录目录、ASD 目录、
  Quicklisp 上游版本和系统名。
  - 多系统项目仍按一个上游项目一个目录：`cl-vectors/`（4 系统）、
    `cl-autowrap/`（`cl-autowrap` 与 `cl-plus-c`）、`cl+ssl/`（2 系统）；
    `com.inuoe.jzon/` 的 ASD 在 `src/` 下。
- 依赖闭包（feature-aware，Quicklisp dist `2026-01-01` 为基准，源码目录显式
  固定）：editor 90 个系统，harness 157 个系统；并集去重后第三方系统 55 个
  （名单见附录 A）。修正 `:feature` 条件后新增 `cl+ssl` 与 `cl+ssl/config`；
  修正前为 89/154、53 个第三方系统。
- 本轮补丁库：CFFI、trivial-garbage、log4cl、plump、static-vectors、
  trivial-backtrace、cl-autowrap（含 cl-plus-c）、cl-json。补丁方向和结果
  见 §4；cl+ssl 及由其带入的依赖只需构建期 downcase。
- Quicklisp 本身不在 55 个系统内：它是物化这些库的工具链，不是
  editor/harness 的 ASDF 依赖系统；本轮固定了 Quicklisp dist 与源码目录，
  物化后的构建/验证进程不再加载 Quicklisp。摸底中 `~/.quicklisp/setup.lisp`
  在隔离缓存下可于 sbcl+ 严格模式加载，失败来自旧 FASL 或依赖源码，不是
  Quicklisp 本身。
- 历史摸底中的关键风险已确认：
  - 共享 `~/.cache/common-lisp` 时，sbcl+ 加载到标准 SBCL 或其他镜像编译的
    FASL 会报 `KEYWORD` 包不存在；现在 `ports/cache` 按运行时分隔离。
  - 仅加载 Quicklisp 时，`local-projects` 扫描会把 `_reference/` 下 vendored
    的 alexandria 等当成源码；现在只注册 `ports/libraries.sexp` 中的目录。
  - 第一轮原型在修正 feature 依赖前编译 53 个第三方系统，48 个通过；5 个失败
    集中在 trivial-backtrace、plump、static-vectors（后两者连带 fast-io、
    dexador），已全部改为本地 fork 并修复。
- 额外发现（不属于本任务范围，但会影响后续完整启动）：eikonal.clim 有 2 个
  `.asd` 仍写 `(in-package "ASDF-USER")`，严格 modern 下需改成
  `#:asdf-user`；它属于 SB1.3 的 eikonal 自身清理，但会阻塞 editor 侧完整加载。

## 2. 目标与验收口径

目标：

1. 55 个第三方系统（含其相互依赖）在干净的 sbcl+ FASL 缓存下可构建；
2. 严格 `:preserve` 运行期可加载，且不使用任何运行期全局大小写折叠；
3. 每个需要源码改动的库都有固定版本、固定 fork/补丁和清单；
4. 对 CFFI、cl-autowrap/cl-plus-c、cl-json、log4cl 有最小 smoke 验证；
5. 标准 SBCL 开发回退仍可用，直到阶段 C 再切默认入口。

验收：

- 从干净缓存重复构建第三方闭包，记录通过/失败系统及日志；
- 另起严格模式进程加载整个第三方闭包，无重新编译，无 PCL
  `CLASS-WRAPPER NIL` / `Problem forcing cache flushes` 之类内部错误；
- 检查运行期没有 `*fold-symbol-case*`、没有全局 `readtable-case :downcase`；
- 第三方补丁集中在少数库，补丁说明包含版本、上游来源和改动理由；
- 不把“兼容模式能加载”或“单个库能加载”当作全闭包完成。

本轮已按上述口径验收，结果见 §7。

## 3. 计划（已执行）

### 阶段 B1：基线与依赖清单（完成）

- 固定 sbcl+ 版本/镜像（当前为 stage-2 2.6.10）与 Quicklisp dist；
- 生成并保存 editor/harness 的第三方闭包清单：系统名、版本、源码目录；
- 隔离 FASL 缓存，明确并不与标准 SBCL、stage-0/stage-1 混用；
- 固定源码注册方式，避开 `_reference/` 等 vendored 副本的遮蔽。

### 阶段 B2：构建期 downcase 管线（完成）

- 用独立构建进程，以 `:downcase` 读取并编译旧式第三方源码；
- 运行期进程保持 `:preserve`，不绑定或开启 `*fold-symbol-case*`；
- 构建脚本输出逐系统状态，失败可定位到具体库和文件；
- 只对确实无法靠 reader 解决的库改动源码。

### 阶段 B3：首批阻塞库补丁（完成）

- CFFI：读取期大写包名/符号名探测；
- trivial-garbage：读取期 `"SB-EXT"` 探测；
- log4cl：`safe-intern` 对包名/符号名做 `string-upcase`；
- plump：包命名和 `"KEYWORD"` intern；
- static-vectors：读取期 `"SB-IMPL"` 探测；
- trivial-backtrace：读取期 `"*DEBUG-PRINT-VARIABLE-ALIST*"` 探测及其回退路径。

### 阶段 B4：语义型库补丁（完成）

- cl-autowrap / cl-plus-c：C 名到 Lisp 绑定名的生成改为按目标 Lisp 符号
  大小写（modern 下小写），C 符号名字符串保持不变；类型标签、异常名、
  结构体构造器名和 `MAKE-` 前缀同步处理；
- cl-json：默认 `camel-case-to-lisp` 在 modern 下生成小写符号名，
  JSON 数据仍按原字符串往返；
- 用 SDL3 绑定生成/加载和 JSON 往返做语义验证，不只验证编译通过。

### 阶段 B5：全闭包严格验证（完成）

- 干净缓存重建全部 55 个第三方系统；
- 另起严格模式进程加载该闭包；
- 记录通过/失败清单和平台、版本、命令；
- 未出现 PCL 内部错误。

### 阶段 B6：清单、集成与移交（清单完成）

- 固定库目录、版本清单和补丁说明（`ports/libraries.sexp`）；
- 明确 eikonal 消费方式的任务留待后续接入；本轮按作者要求不修改 eikonal；
- 记录仍未解决项，交给 SB1.3 或后续依赖缩减；
- 不在此任务中切换默认入口、不移除标准 SBCL 回退。

## 4. 已确认的阻塞点与处理结果

| 库 | 现象/位置 | 处理 | 本轮结果 |
| :--- | :--- | :--- | :--- |
| CFFI | `src/cffi-sbcl.lisp` 读取期 `find-symbol "UNLOAD-SHARED-OBJECT" "SB-ALIEN"`；modern 下 `"SB-ALIEN"` 包不存在 | 从 `'#:unload-shared-object` / `'#:sb-alien` 读取名派生 | 干净重建、严格加载与 `foreign-funcall "strlen"` 通过 |
| trivial-garbage | 读取期 `#.` 探测 `(find-symbol "HASH-TABLE-WEAKNESS" "SB-EXT")` | 同上派生命名 | 干净重建、严格加载通过 |
| log4cl | `src/naming-sbcl.lisp` 的 `safe-intern` 对 `name` 做 `string-upcase` 后 `find-package`，modern 下查出 `nil` 包 | modern 下按小写名查到包/符号，旧模式保持大写 | 干净重建、严格加载与 log smoke 通过 |
| plump | `package.lisp` 的 `find-package "PLUMP"` 等；`lexer.lisp` 的 `"PLUMP-LEXER"`、`(intern ... "KEYWORD")` | 包提示符改成符号/正确关键字，避免大写字面量 | 干净重建、严格加载通过 |
| static-vectors | `src/impl-sbcl.lisp` 读取期探测 `"%VECTOR-WIDETAG-AND-N-BITS..."` 与 `"SB-IMPL"` | 从符号和 `'#:sb-impl` 派生；注意 sbcl+ 实际符号位置 | 干净重建、fast-io/dexador 路径通过 |
| trivial-backtrace | `dev/backtrace.lisp` 读取期 `find-symbol "*DEBUG-PRINT-VARIABLE-ALIST*"`；旧回退引用不存在的 `sb-debug:*debug-print-level*` | 修正探测名，使 modern 走 `*debug-print-variable-alist*` 路径 | 干净重建、严格加载通过 |
| cl-autowrap / cl-plus-c | C 名到 Lisp 名、符号异常、类型标签和 `MAKE-` 构造器名使用大写字符串 | modern 下 Lisp 名称小写；C 符号字符串保持原样；类型标签按目标大小写 | SDL3 FFI 绑定生成与加载通过，无 `MAKE-` 未定义函数 |
| cl-json | 默认 JSON key 转成大写关键字，与 cl-autowrap 的小写 `:tag` 等查找不匹配 | `camel-case-to-lisp` / `simplified-camel-case-to-lisp` 在 modern 下生成小写符号名；JSON 字符串键往返保持原大小写 | JSON 往返与 cl-autowrap 消费通过 |
| cl+ssl（由 `:feature` 依赖引入） | 修正闭包遍历后新增；无需源码补丁 | 随闭包物化，构建期 downcase | 严格加载与 `ensure-initialized` smoke 通过 |

## 5. 决策与剩余风险

- 布局已定：每个库一个目录，全部放在仓库根（与 `sbcl+/` 并列）；由
  `ports/libraries.sexp` 显式注册，不依赖 Quicklisp 的 local-projects 扫描。
- 哪些库只需构建期 downcase，哪些改成现代源码/本地 fork；是否把
  `#+modern` 补丁提交上游，仍待后续决策。
- cl-autowrap/cl-plus-c/cl-json 现保留在构建链中；按 roadmap 阶段 B 再评估
  是否改为提交固定生成物并移除生成链。
- eikonal 自身 `.asd` 的 `"ASDF-USER"`、以及 workspace 内 vendored 依赖遮蔽
  问题，需要在 SB1.3/集成阶段处理。
- FASL/core 缓存不能与标准 SBCL 混用；本轮已验证干净缓存重建；切换依赖后的
  首次重建仍应作为独立场景保留日志。
- 本轮不修改 eikonal 源码；SDL3 FFI 只作为 cl-autowrap/cl-json 的消费端验证。
- 未纳入本轮：roadmap 未来方向中的 cl-harfbuzz、cl-pdf；CLIM/Silex 与 SDL3
  绑定位于 eikonal 侧仓库，不在本任务闭包内。

## 6. 下一步

第三方闭包移植已完成，等待作者确认。后续 eikonal 侧接入（SB1.3 eikonal 自身
大小写清理、SB1.4 utility 收敛、阶段 C 入口切换）另案推进；本轮保持标准
SBCL 默认入口不变。

## 7. 实施记录（2026-12-31）

- 目录：仓库根 50 个库目录；清单 `ports/libraries.sexp`；工具和缓存
  `ports/tools/`、`ports/cache/`。
- 干净缓存构建命令：
  `ports/tools/run-sbcl+.sh --load ports/tools/build.lisp`
  结果：`built 55/55 systems, 0 failures`。
- 严格模式验证命令：
  `ports/tools/run-sbcl+.sh --load ports/tools/verify.lisp`
  结果：`loaded 55/55 systems`、`failures: 0`、日志无 `compiling file`。
- Smoke：CFFI `strlen`、cl-json 往返、autowrap/plus-c 包、log4cl 日志、
  cl+ssl 初始化均通过。
- 消费端验证：用上述端口库加载 `eikonal.clim.sdl3.ffi`，生成并加载 SDL3
  绑定成功；未修改 eikonal 源码。
- 证据日志：`ports/build-clean.log`、`ports/verify-clean.log`、
  `ports/verify-sdl3-ffi-clean.log`。

## 附录 A：55 个第三方系统

```
alexandria array-utils babel bordeaux-threads cffi chipz chunga cl+ssl
cl+ssl/config cl-aa cl-autowrap cl-base64 cl-cookie cl-dejavu cl-json cl-paths
cl-paths-ttf cl-plus-c cl-ppcre cl-utilities cl-vectors closer-mop
com.inuoe.jzon cosmokit defpackage-plus dexador documentation-utils fast-http
fast-io flexi-streams float-features global-vars idna local-time log4cl
lparallel plump proc-parse quri salza2 smart-buffer split-sequence
static-vectors trivial-backtrace trivial-channels trivial-features
trivial-garbage trivial-gray-streams trivial-indent trivial-mimes
trivial-timeout usocket xsubseq zpb-ttf zpng
```
