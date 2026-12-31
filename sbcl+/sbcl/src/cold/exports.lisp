;;;; All the stuff necessary to export various symbols from various packages.

;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; This software is derived from the CMUCL system, which was
;;;; written at Carnegie Mellon University and released into the
;;;; public domain. The software is in the public domain and is
;;;; provided with absolutely no warranty. See the COPYING and CREDITS
;;;; files for more information.

;;;; the specification of the standard, non-SBCL-specific packages
;;;; COMMON-LISP, COMMON-LISP-USER, and KEYWORD are handled elsewhere

;;;; NOTE:
;;;; All uses of #+ and #- reader macros within this file refer to
;;;; the chosen target features, and not CL:*FEATURES*, but
;;;; it is generally not necessary to use reader conditionals
;;;; within this file. If A-NICE-FUNCTION is external in SB-KERNEL
;;;; but not defined for a particular backend, it will not get
;;;; interned during cold load, and hence will not exist in the target.
;;;; This is exactly as desired - it is not necessary for the writer
;;;; of architecture-specific code to clutter up the list of package
;;;; definitions to avoid exporting some stuff. You just export what you
;;;; need, and genesis will do the right thing. Most of the pre-existing
;;;; conditionals are historical baggage, and should be removed.
;;;; EXCEPTION: packages whose symbols are created mainly during
;;;; warm load might have a reason to use reader conditionals.
;;;; For those packages, all symbols listed here are interned during
;;;; genesis, since otherwise the symbols would all disappear,
;;;; and then warm load would intern them as internals, not externals.
;;;; This list of exceptional packages can be found in the
;;;; definition of the FINISH-SYMBOLS function.

(in-package :sb-cold)

(defpackage :sb-ext
  (:documentation "public: miscellaneous supported extensions to the ANSI Lisp spec")
  (:use "CL")
  (:export
   ;; Information about how the program was invoked is
   ;; nonstandard but very useful.
   :*posix-argv* :*core-pathname* :*runtime-pathname*
   :posix-getenv :posix-environ

   ;; Customizing initfile locations

   :*userinit-pathname-function*
   :*sysinit-pathname-function*

   :*default-external-format*
   :*default-source-external-format*
   :*default-c-string-external-format*

   ;; Compare and Swap support

   :cas
   :compare-and-swap
   :get-cas-expansion

   ;; Other atomic operations and types related to them

   :atomic-incf
   :atomic-decf
   :atomic-update
   :atomic-push
   :atomic-pop
   :word
   :most-positive-word

   ;; Not an atomic operation, but should be used with them

   :spin-loop-hint

   ;; Waiting for arbitrary events.

   :wait-for

   ;; Time related things

   :call-with-timing
   :get-time-of-day

   ;; People have various good reasons to mess with the GC.

   :heap-allocated-p
   :stack-allocated-p
   :*after-gc-hooks*
   :bytes-consed-between-gcs
   :gc :get-bytes-consed
   :*gc-run-time*
   :*gc-real-time*
   :purify
   :dynamic-space-size
   ;; Gencgc only, but symbols exist for manual building
   ;; convenience on all platforms.

   :generation-average-age
   :generation-bytes-allocated
   :generation-bytes-consed-between-gcs
   :generation-minimum-age-before-gc
   :generation-number-of-gcs
   :generation-number-of-gcs-before-promotion
   :gc-logfile

   ;; Stack allocation control

   :*stack-allocate-dynamic-extent*

   ;; Customizing printing of compiler and debugger messages

   :*compiler-print-variable-alist*
   :*debug-print-variable-alist*
   :compile-file-line
   :compile-file-position

   ;; Hooks into init & save sequences

   :*init-hooks* :*save-hooks* :*exit-hooks*
   :*forcibly-terminate-threads-on-exit*

   ;; Controlling exiting other threads.

   :*exit-timeout*

   ;; There is no one right way to report progress on
   ;; hairy compiles.

   :*compile-progress*

   ;; The default behavior for block compilation.

   :*block-compile-default*

   ;; It can be handy to be able to evaluate expressions involving
   ;; the thing under examination by CL:INSPECT.

   :*inspected*

   ;; There is no one right way to do efficiency notes.

   :*efficiency-note-cost-threshold* :*efficiency-note-limit*

   ;; There's no one right way to report errors.

   :*enclosing-source-cutoff*
   :*undefined-warning-limit*

   ;; and for dedicated users who really want to customize
   ;; error reporting, we have

   :define-source-context
   :with-current-source-form

   ;; and given how many users dislike strict treatment of
   ;; DEFCONSTANT, let's give them enough rope to escape by

   :defconstant-uneql :defconstant-uneql-name
   :defconstant-uneql-new-value :defconstant-uneql-old-value

   ;; global lexicals, access to global symbol values

   :defglobal
   :define-load-time-global
   :symbol-global-value

   :file-exists
   :file-does-not-exist
   :delete-file-error
   :supersede
   :overwrite
   :rename
   :create
   :retry

   ;; package extensions
   ;;
   ;; locks

   :package-locked-p
   :lock-package
   :unlock-package
   :package-implemented-by-list
   :package-implements-list
   :add-implementation-package
   :remove-implementation-package
   :with-unlocked-packages
   :package-lock-violation
   :package-locked-error
   :symbol-package-locked-error
   :package-locked-error-symbol
   :without-package-locks
   :disable-package-locks
   :enable-package-locks
   ;; local nicknames

   :add-package-local-nickname
   :remove-package-local-nickname
   :package-local-nicknames
   :package-locally-nicknamed-by-list

   :package-does-not-exist :reader-package-does-not-exist
   ;; behaviour on DEFPACKAGE variance

   :*on-package-variance*

   ;; Custom conditions & condition accessors for users to handle.

   :code-deletion-note
   :compiler-note
   :implicit-generic-function-name
   :implicit-generic-function-warning
   :invalid-fasl

   :name-conflict :name-conflict-function
   :name-conflict-datum :name-conflict-symbols
   :resolve-conflict

   ;; Deprecation stuff

   :deprecated              ; declaration

   :deprecation-condition
   :deprecation-condition-namespace
   :deprecation-condition-name
   :deprecation-condition-software
   :deprecation-condition-version
   :deprecation-condition-replacements
   :deprecation-condition-runtime-error
   :early-deprecation-warning
   :late-deprecation-warning
   :final-deprecation-warning
   :deprecation-error       ; condition and function


   :print-unreadably

   ;; Readtable normalization control

   :readtable-base-char-preference
   :readtable-normalization

   ;; and a mechanism for controlling same at compile time

   :muffle-conditions :unmuffle-conditions

   ;; and one for controlling same at runtime

   :*muffled-warnings*

   ;; specification which print errors to ignore ala *break-on-signal*

   :*suppress-print-errors*

   ;; extended declarations..

   :always-bound :freeze-type :global :inhibit-warnings
   :maybe-inline :start-block :end-block

   ;; ..and variables to control compiler policy

   :*inline-expansion-limit*
   :*derive-function-types*

   ;; ..and inspector of compiler policy

   :describe-compiler-policy
   :restrict-compiler-policy
   :set-macro-policy
   :fold-identical-code ; this is a verb, not a compiler policy

   ;; a special form for breaking out of our "declarations
   ;; are assertions" default

   :truly-the

   ;; Misc. array and vector tools.

   :array-storage-vector
   :primitive-object-size

   ;; This is something which must exist inside any Common
   ;; Lisp implementation, and which someone writing a
   ;; customized toplevel might well want. It seems perverse
   ;; to hide it from them..

   :interactive-eval

   ;; Used by LOAD and EVAL-WHEN to pass toplevel indexes
   ;; to compiler.

   :eval-tlf

   ;; weak pointers and finalization

   :cancel-finalization
   :finalize
   :make-weak-pointer
   :weak-pointer
   :weak-pointer-p
   :weak-pointer-value
   :make-weak-vector
   :weak-vector-p
   ;; todo: add WEAK-VECTOR-REF here once it's actually not the same as SVREF
   ;; (currently WEAK-VECTOR-REF is in SB-INT:)

   ;; Hash table extensions

   :define-hash-table-test
   :hash-table-synchronized-p
   :hash-table-weakness
   :with-locked-hash-table

   ;; If the user knows we're doing IEEE, he might reasonably
   ;; want to do this stuff.

   :float-denormalized-p
   :float-nan-p :float-trapping-nan-p
   :float-infinity-p
   :short-float-negative-infinity
   :short-float-positive-infinity
   :single-float-negative-infinity
   :single-float-positive-infinity
   :double-float-negative-infinity
   :double-float-positive-infinity
   :long-float-negative-infinity
   :long-float-positive-infinity

   ;; saving Lisp images

   :save-lisp-and-die

   ;; provided for completeness to make it more convenient
   ;; to use command-line --disable-debugger functionality
   ;; in oddball situations (like building core files using
   ;; scripts which run unattended, when the core files are
   ;; intended for interactive use)

   :disable-debugger
   :enable-debugger

   ;; the mechanism by which {en,dis}able-debugger works is
   ;; also exported for people writing alternative toplevels
   ;; (Emacs, CLIM interfaces, etc)

   :*invoke-debugger-hook*

   ;; miscellaneous useful supported extensions

   :quit :exit
   :*ed-functions*
   :*module-provider-functions*
   :map-directory
   :with-timeout :timeout
   :seed-random-state
   :typexpand-1 :typexpand :typexpand-all
   :defined-type-name-p :valid-type-specifier-p
   :delete-directory
   :set-sbcl-source-location
   :*disassemble-annotate*
   :print-symbol-with-prefix
   :*print-vector-length*
   :*print-circle-not-shared*
   :decimal-with-grouped-digits-width
   :unencapsulated-function
   ;;"OBJECT-SIZE"

   ;; stepping interface

   :step-condition :step-form-condition :step-finished-condition
   :step-values-condition
   :step-condition-form :step-condition-result
   :step-continue :step-next :step-into
   :step-condition-args :*stepper-hook* :step-out

   ;; RUN-PROGRAM is not only useful for users, but also
   ;; useful to implement parts of SBCL itself, so we're
   ;; going to have to implement it anyway, so we might
   ;; as well support it. And then once we're committed
   ;; to implementing RUN-PROGRAM, it's nice to have it
   ;; return a PROCESS object with operations defined on
   ;; that object.

   :run-program
   :process-alive-p :process-close
   :process-core-dumped :process-error :process-exit-code
   :process-input :process-kill :process-output :process-p
   :process-pid :process-plist :process-pty :process-status
   :process-status-hook :process-wait

   ;; pathnames

   :native-pathname
   :parse-native-namestring
   :native-namestring

   ;; external-format support

   :octets-to-string :string-to-octets

   ;; Whether to use the interpreter or the compiler for EVAL

   :*evaluator-mode*

   ;; timer

   :timer :make-timer :timer-name :timer-scheduled-p
   :schedule-timer :unschedule-timer :list-all-timers

   ;; versioning utility

   :assert-version->=
   :unknown-keyword-argument
   :unknown-keyword-argument-name)
  ;; SIMD pack
  #+sb-simd-pack
  (:export
   :simd-pack
   :simd-pack-p
   :%make-simd-pack-ub32
   :%make-simd-pack-ub64
   :%make-simd-pack-double
   :%make-simd-pack-single)
  #+sb-simd-pack-256
  (:export
   :simd-pack-256
   :simd-pack-256-p
   :%make-simd-pack-256-ub32
   :%make-simd-pack-256-ub64
   :%make-simd-pack-256-double
   :%make-simd-pack-256-single)
  #+sb-simd-pack-512
  (:export
   :simd-pack-512
   :simd-pack-512-p
   :simd-pack-512-mask
   :simd-pack-512-mask-p
   :%make-simd-pack-512-mask
   :%make-simd-pack-512-ub32
   :%make-simd-pack-512-ub64
   :%make-simd-pack-512-double
   :%make-simd-pack-512-single))

(defpackage :sb-int
  (:documentation
   "private: miscellaneous unsupported extensions to the ANSI spec. Much of
the stuff in here originated in CMUCL's EXTENSIONS package and is retained,
possibly temporarily, because it might be used internally.")
  (:use "CL")
  (:export ;; lambda list keyword extensions
   :&more

   ;; utilities for floating point zero handling

   :fp-zero-p

   ;; Advice to the compiler that it doesn't need to assert types.

   :explicit-check

   :with-system-mutex
   :hash-table-lock

   ;; generic set implementation backed by a list that upgrades
   ;; to a hashtable if a certain size is exceeded.

   :add-to-xset
   :alloc-xset
   :map-xset
   :xset
   :xset-count
   :xset-elts-hash
   :xset-empty-p
   :xset-every
   :xset-intersection
   :xset-member-p
   :xset-members
   :xset-subset-p
   :xset-union
   :xset=

   ;; sparse set implementation backed by a lightweight hashtable

   :copy-sset
   :do-sset-elements
   :make-sset
   :sset :sset-element
   :sset-adjoin :sset-delete :sset-empty :sset-count
   :sset-member :sset-difference

   ;; key-only hash lookup which saves space over a hash-table
   :make-hashset :hashset-insert :hashset-remove :hashset-find
   :hashset-insert-if-absent :hashset-count
   :hashset-mutex :map-hashset
   ;; useful for DX keys that should persist to the heap
   :ensure-heap-list
   :sys-copy-struct
   :sys-tlab-adjoin-eq
   :sys-tlab-append

   ;; communication between the runtime and Lisp

   :*core-string*

   ;; INFO stuff doesn't belong in a user-visible package, we
   ;; should be able to change it without apology.

   :*info-environment*
   :*recognized-declarations*
   :+infos-per-word+
   :+fdefn-info-num+
   :packed-info
   :+nil-packed-infos+
   :atomic-set-info-value
   :call-with-each-globaldb-name
   :clear-info
   :clear-info-values
   :define-info-type
   :find-fdefn
   :get-info-value-initializing
   :globaldb-sxhashoid
   :global-ftype
   :info
   :info-find-aux-key/packed
   :info-gethash
   :info-maphash
   :info-number
   :info-number-bits
   :packed-info-fdefn
   :make-info-hashtable
   :meta-info
   :meta-info-number
   :packed-info-field
   :packed-info-insert
   :pcl-methodfn-name-p
   :set-info-value
   :show-info
   :update-symbol-info
   :with-globaldb-name
   :%boundp
   :ensure-linkage-index

   ;; Calling a list of hook functions, plus error handling.

   :call-hooks
   ;; Constant form evaluation

   :constant-form-value

   ;; stepping control

   :*stepping*

   ;; packages grabbed once and for all

   :*keyword-package* :*cl-package*

   ;; hash mixing operations

   :mix :mixf :word-mix
   :murmur-hash-word/fixnum
   :murmur-hash-word/+fixnum
   :symbol-name-hash

   ;; Macroexpansion that doesn't touch special forms

   :%macroexpand
   :%macroexpand-1

   :*setf-compiler-macro-function-hook*
   :*setf-fdefinition-hook*
   :*setf-macro-function-hook*

   ;; error-reporting facilities

   :binary-input-stream-p :binary-output-stream-p
   :character-input-stream-p :character-output-stream-p
   :closed-stream-error :closed-saved-stream-error
   :compiled-program-error
   :compiler-macro-keyword-problem
   :encapsulated-condition
   :invalid-array-error
   :invalid-array-index-error
   :invalid-array-p
   :simple-control-error :simple-file-error
   :simple-parse-error
   :simple-program-error :%program-error
   :simple-reader-error
   :simple-reader-package-error
   :simple-reference-error
   :simple-reference-warning
   :simple-stream-error
   :simple-storage-condition
   :simple-style-warning
   :stream-error-position-info
   :try-restart

   :broken-pipe

   ;; error-signalling facilities

   :standard-readtable-modified-error
   :standard-pprint-dispatch-table-modified-error
   :array-bounding-indices-bad-error
   :circular-list-error
   :sequence-bounding-indices-bad-error
   :special-form-function
   :style-warn :simple-compiler-note
   :two-arg-char-equal :two-arg-char-not-equal
   :two-arg-char-lessp :two-arg-char-not-lessp
   :two-arg-char-greaterp :two-arg-char-not-greaterp
   :char-case-info

   ;; FIXME: potential SB-EXT exports
   :character-coding-error
   :character-decoding-error :character-decoding-error-octets
   :character-encoding-error :character-encoding-error-code
   :stream-decoding-error :stream-encoding-error
   :c-string-encoding-error
   :c-string-decoding-error
   :attempt-resync :force-end-of-file
   :form-source-bounds

   ;; not potential SB-EXT exports
   :get-external-format :get-external-format-or-lose
   :maybe-defaulted-external-format

   ;; bootstrapping magic, to make things happen both in
   ;; the cross-compilation host compiler's environment and
   ;; in the cross-compiler's environment

   :def!struct :def!type
   :*!removable-symbols*

   ;; bootstrapping macro whose effect is to delay until warm load.

   :!set-load-form-method

   ;; stuff for hinting to the compiler

   :named-ds-bind
   :named-lambda

   ;; other variations on DEFFOO stuff useful for bootstrapping
   ;; and cross-compiling

   :defconstant-eqx
   :define-unsupported-fun

   ;; messing with PATHNAMEs

   :make-trivial-default-pathname
   :make-trivial-default-logical-pathname
   :physicalize-pathname
   :sane-default-pathname-defaults
   :sbcl-homedir-pathname
   :simplify-namestring

   :*n-bytes-freed-or-purified*

   ;; Deprecating stuff

   :define-deprecated-function
   :define-deprecated-variable
   :deprecation-state
   :deprecation-info :make-deprecation-info
   :deprecation-info-state
   :deprecation-info-software
   :deprecation-info-version
   :deprecation-info-replacements
   :print-deprecation-message
   :check-deprecated-thing :check-deprecated-type
   :deprecated-thing-p
   :deprecation-warn
   :loader-deprecation-warn

   ;; miscellaneous non-standard but handy user-level functions..

   :assq :delq :delq1 :memq :posq :neq
   :adjust-list
   :align-up
   :%find-package-or-lose :find-undeleted-package-or-lose
   :sane-package
   :coalesce-tree-p
   :compound-object-p
   :swapped-args-fun
   :and/type :not/type
   :any/type :every/type
   :list-elts-eq
   :list-elements-eql
   :type-bound-number :coerce-numeric-bound
   :constantly-t :constantly-nil :constantly-0
   :psxhash
   :%break
   :%simple-error :%simple-type-error
   :bit-vector-=
   :pathname=
   :%hash-table-alist
   :hash-table-equalp
   :read-evaluated-form :read-evaluated-form-of-type
   :pick-best-sxhash-bits

   :make-unprintable-object
   :possibly-base-stringize :possibly-base-stringize-to-heap
   :power-of-two-ceiling
   :print-not-readable-error
   :hash-table-replace
   :hash-cons :recons
   :set-closure-name

   ;; ..and macros..

   :collect
   :copy-list-macro
   :do-anonymous :dovector :dohash :doplist
   :ensure-gethash
   :get-similar
   :named-let
   :once-only
   :defenum
   :defprinter
   :*print-ir-nodes-pretty*
   :aver
   :dx-flet :dx-let
   :awhen :acond :it
   :binding* :extract-var-decls
   :!def-boolean-attribute
   :funarg-bind/call-forms
   :quasiquote
   :comma-p
   :comma-expr
   :comma-kind
   :unquote
   :package-iter-step
   :with-rebound-io-syntax
   :with-sane-io-syntax
   :with-progressive-timeout

   ;; ..and CONDITIONs..

   :bug
   :unsupported-operator

   :bootstrap-package-name
   :bootstrap-package-not-found
   :debootstrap-package
   :system-package-p

   :reference-condition :reference-condition-references
   :*print-condition-references*

   :duplicate-definition :duplicate-definition-name
   :same-file-redefinition-warning
   :package-at-variance
   :package-at-variance-error
   :array-initial-element-mismatch
   :initial-element-mismatch-style-warning
   :type-warning :type-style-warning
   :slot-initform-type-style-warning
   :local-argument-mismatch
   :format-args-mismatch :format-too-few-args-warning
   :format-too-many-args-warning :extension-failure
   :structure-initarg-not-keyword :constant-modified

   ;; ..and DEFTYPEs..

   :hash-code
   :index :load/store-index
   :signed-byte-with-a-bite-out
   :unsigned-byte-with-a-bite-out
   :sfunction
   :constant-displacement
   :extended-function-designator
   :extended-function-designator-p
   ;; ..and type predicates

   :double-float-p
   :logical-pathname-p
   :long-float-p
   :single-float-p
   :fixnump
   :bignump
   :ratiop
   :unbound-marker-p

   ;; encapsulation

   :encapsulate :encapsulated-p
   :unencapsulate
   :encapsulate-funobj

   ;; various CHAR-CODEs

   :%char-code                 ; the type formerly known as CHAR-CODE
   :backspace-char-code :bell-char-code :escape-char-code
   :form-feed-char-code :line-feed-char-code
   :return-char-code :rubout-char-code :tab-char-code

   ;; symbol-hacking idioms

   :gensymify :gensymify* :keywordicate :symbolicate
   :symbolicate!
   :interned-symbol-p :package-symbolicate
   :logically-readonlyize

   ;; certainly doesn't belong in public extensions
   ;; FIXME: maybe belongs in %KERNEL with other typesystem stuff?

   :constant-arg

   ;; various internal defaults

   :*load-source-default-type* :base-char-code-limit

   ;; hash caches

   :defun-cached
   :drop-all-hash-caches

   ;; time

   :format-decoded-time
   :format-universal-time
   :unix-to-universal-time

   ;; used for FORMAT tilde paren

   :make-case-frob-stream

   ;; helpers for C library calls

   :strerror :simple-perror

   ;; debuggers' little helpers

   #+sb-show :*/show*
   #+sb-show :hexstr
   :/show  :/noshow
   :/show0 :/noshow0

   ;; cross-compilation bootstrap hacks which turn into
   ;; placeholders in a target system

   :uncross :cross

   ;; might as well be shared among the various files which
   ;; need it:

   :*eof-object*

   ;; allocation to static space

   :make-static-vector

   ;; alien interface utilities

   :c-strings->string-list
   :newcharstar-string

   ;; misc. utilities used internally

   :address-based-counter-val
   :define-function-name-syntax :valid-function-name-p ; should be SB-EXT?
   :permanent-fname-p :fset

   :legal-variable-name-p
   :legal-fun-name-p :legal-fun-name-or-type-error
   :legal-class-name-p
   :fun-name-block-name
   :fun-name-inline-expansion
   :listen-skip-whitespace
   :package-internal-symbol-count :package-external-symbol-count
   :parse-body :parse-lambda-list :make-lambda-list
   :check-designator
   :check-lambda-list-names
   :lambda-list-keyword-mask
   :parse-key-arg-spec :parse-optional-arg-spec
   :ll-kwds-restp :ll-kwds-keyp :ll-kwds-allowp
   :make-macro-lambda
   :proper-list-of-length-p :proper-list-p
   :list-of-length-at-least-p :sequence-of-length-at-least-p
   :singleton-p :ensure-list
   :missing-arg
   :featurep
   :flush-standard-output-streams
   :with-unique-names :make-gensym-list
   :about-to-modify-symbol-value
   :self-evaluating-p
   :print-pretty-on-stream-p
   :array-readably-printable-p
   :looks-like-name-of-special-var-p
   :positive-primep
   :eval-in-lexenv
   :simple-eval-in-lexenv
   :force :delay :promise-ready-p
   :find-restart-or-control-error
   :load-as-source
   :descriptor-sap
   :do-packed-varints

   :closure-extra-values
   :pack-closure-extra-values
   :set-closure-extra-values
   :+closure-name-index+
   :weak-vector
   :weak-vector-len
   :weak-vector-ref

   ;; These could be moved back into SB-EXT if someone has
   ;; compelling reasons, but hopefully we can get by
   ;; without supporting them, at least not as publicly
   ;; accessible things with fixed interfaces.

   :get-floating-point-modes
   :set-floating-point-modes
   :with-float-traps-masked

   ;; a sort of quasi-unbound tag for use in hash tables

   :+empty-ht-slot+

   ;; low-level i/o stuff

   :done-with-fast-read-char
   :fast-read-byte
   :fast-read-byte-refill
   :fast-read-char
   :fast-read-char-refill
   :fast-read-s-integer
   :fast-read-u-integer
   :file-name
   :form-tracking-stream
   :form-tracking-stream-observer
   :form-tracking-stream-p
   :form-tracking-stream-form-start-byte-pos
   :form-tracking-stream-form-start-char-pos
   :line/col-from-charpos
   :%intern
   :with-fast-read-byte
   :prepare-for-fast-read-char
   :out-stream-from-designator
   :stringify-object
   :%write

   ;; hackery to help set up for cold init

   :!begin-collecting-cold-init-forms
   :!cold-init-forms
   :!defun-from-collected-cold-init-forms

   ;; catch tags

   :toplevel-catcher

   ;; hooks for contrib/ stuff we're insufficiently sure
   ;; about to add to SB-EXT

   :*repl-prompt-fun*
   :*repl-read-form-fun*

   ;; an experimental thing
   :stdio-file
   :make-stdio-file

   ;; for SB-COVER

   :*code-coverage-info*

   ;; Character database access

   :misc-index
   :clear-flag

   :binary-search))

(defpackage :sb-gray
  (:documentation
   "public: an implementation of the stream-definition-by-user
Lisp extension proposal by David N. Gray")
  (:use "CL" :sb-ext :sb-int)
  (:export :fundamental-binary-stream
           :fundamental-binary-input-stream
           :fundamental-binary-output-stream :fundamental-character-stream
           :fundamental-character-input-stream
           :fundamental-character-output-stream
           :fundamental-input-stream :fundamental-output-stream
           :fundamental-stream
           :stream-advance-to-column :stream-clear-input
           :stream-clear-output :stream-file-position :stream-finish-output :stream-force-output
           :stream-fresh-line :stream-line-column :stream-line-length
           :stream-listen :stream-peek-char :stream-read-byte
           :stream-read-char :stream-read-char-no-hang :stream-read-line
           :stream-read-sequence :stream-start-line-p :stream-terpri
           :stream-unread-char
           :stream-write-byte :stream-write-char :stream-write-sequence
           :stream-write-string))

(defpackage :sb-alien-internals
  (:documentation "private: stuff for implementing ALIENs and friends")
  (:use "CL")
  (:export :%alien-value
           :%cast
           :%deref-addr :%heap-alien :%heap-alien-addr
           :%local-alien-addr :%local-alien-forced-to-memory-p :%sap-alien
           :%naturalize-c-string :%naturalize-base-string/word
           :%set-deref :%set-heap-alien :%set-local-alien :%set-slot
           :%slot-addr :*saved-fp* :*values-type-okay*
           :*alien-type-hashsets*
           :alien-array-type
           :alien-array-type-dimensions :alien-array-type-element-type
           :alien-array-type-p :alien-boolean-type :alien-boolean-type-p
           :alien-callback
           :alien-callback-accessor-form
           :alien-callback-assembler-wrapper
           :alien-double-float-type :alien-double-float-type-p
           :alien-enum-type :alien-enum-type-p :alien-float-type
           :alien-float-type-p :alien-fun-type
           :alien-fun-type-arg-types :alien-fun-type-p
           :alien-fun-type-result-type :alien-integer-type
           :alien-integer-type-p :alien-integer-type-signed
           :alien-long-float-type :alien-long-float-type-p
           :alien-pointer-type :alien-pointer-type-p
           :alien-pointer-type-to :alien-record-field
           :alien-record-field-name :alien-record-field-offset
           :alien-record-field-p :alien-record-field-type
           :alien-record-type :alien-record-type-fields
           :alien-record-type-p :alien-single-float-type
           :alien-single-float-type-p :alien-subtype-p :alien-type
           :alien-type-= :alien-type-alignment :alien-type-bits
           :alien-type-p :alien-typep
           :alien-value
           :alien-value-type
           :alien-value-typep
           :alien-value-sap :alien-value-p
           :alien-values-type :alien-values-type-p
           :alien-values-type-values :align-offset :alien-void-type-p
           :compute-alien-rep-type :compute-deport-alloc-lambda
           :compute-deport-lambda :compute-deposit-lambda
           :compute-extract-lambda :compute-lisp-rep-type
           :compute-naturalize-lambda :define-alien-type-method
           :deport :deport-alloc
           :enter-alien-callback
           :heap-alien-info :heap-alien-info-p :heap-alien-info-sap-form
           :heap-alien-info-type :invoke-alien-type-method
           :invoke-with-saved-fp :local-alien
           :local-alien-info :local-alien-info-force-to-memory-p
           :local-alien-info-p :local-alien-info-type
           :make-alien-fun-type :make-alien-pointer-type
           :maybe-with-pinned-objects
           :make-local-alien :naturalize
           :note-local-alien-type
           :parse-alien-type :unparse-alien-type))

(defpackage :sb-sys
  (:documentation
   "private: In theory, this \"contains functions and information
necessary for system interfacing\" (said cmu-user.tex at the time of
the SBCL code fork). That probably was and is a good idea, but in
practice, the distinctions between this package and `SB-KERNEL` and even
`SB-VM` seem to have become somewhat blurred over the years. Some
anomalies (e.g. SB-IMPL::FIND-IF-IN-CLOSURE being in `SB-IMPL` instead
of `SB-KERNEL`) have been undone, but probably more remain.")
  (:use "CL" :sb-ext :sb-int)
  (:export
   ;; FIXME: %PRIMITIVE shouldn't be here. (I now know that %SYS
   ;; is for OS-dependent stuff. %PRIMITIVE should probably be in
   ;; SB-KERNEL.)
   :%primitive
   :%standard-char-p
   :*exit-error-handler*
   :*exit-in-progress*
   :*allow-with-interrupts*
   :*interrupts-enabled*
   :*interrupt-pending*
   #+sb-safepoint :*thruption-pending*
   :*linkage-info*
   :*long-site-name* :*short-site-name*
   :*machine-version*
   :*periodic-polling-function*
   :*periodic-polling-period*
   :*runtime-dlhandle*
   :*shared-objects*
   :*stderr* :*stdin*
   :*stdout*
   :*tty*
   :add-fd-handler
   :allocate-system-memory
   :allow-with-interrupts
   :beep
   :breakpoint-error
   :cancel-deadline
   :close-shared-objects
   :deadline-timeout
   :deallocate-system-memory
   :decode-timeout
   :decode-internal-time
   :defer-deadline
   :dlopen-or-lose
   :enable-interrupt
   :extern-alien-name
   :exit-code
   :fd-stream :fd-stream-fd :fd-stream-p
   :find-dynamic-foreign-symbol-address
   :find-foreign-symbol-address
   #+(and win32 x86-64) :foreign-heap-corruption
   :foreign-symbol-sap
   :foreign-symbol-address
   :foreign-symbol-dataref-sap
   :get-machine-version :get-system-info
   :in-interruption
   :interactive-interrupt
   :int-sap
   :invalidate-descriptor
   :invoke-interruption
   :io-timeout
   :macro :make-fd-stream
   :memory-fault-error
   :memmove
   :nlx-protect
   :os-exit
   :os-cold-init-or-reinit :os-deinit
   :os-context-t
   :read-cycle-counter :elapsed-cycles
   :read-n-bytes
   :remove-fd-handler
   :reopen-shared-objects
   :sap+ :sap-
   :sap-foreign-symbol
   :sap-int
   :sap-ref-16 :sap-ref-32 :sap-ref-64 :sap-ref-word
   :sap-ref-8
   :sap-ref-double :sap-ref-lispobj :sap-ref-long
   :sap-ref-sap :sap-ref-single
   ;; The "internal" sap ref accessors are only to aid compiling DEREF
   ;; and not for users.
   :%sap-ref-16-indexed :%signed-sap-ref-16-indexed
   :%sap-ref-32-indexed :%signed-sap-ref-32-indexed
   :%sap-ref-64-indexed :%signed-sap-ref-64-indexed
   :sap< :sap<= :sap= :sap> :sap>=
   :scrub-control-stack :serve-all-events
   :signal-deadline
   :serve-event
   :signed-sap-ref-16 :signed-sap-ref-32
   :signed-sap-ref-64 :signed-sap-ref-word :signed-sap-ref-8
   :system-area-pointer :system-area-pointer-p
   :system-condition :system-condition-address
   :system-condition-context
   :reinit-internal-real-time
   :system-internal-run-time
   :update-alien-linkage-table :vector-sap
   :wait-until-fd-usable
   :with-code-pages-pinned
   :with-deadline
   :with-fd-handler
   :with-interrupts :with-local-interrupts
   :with-pinned-objects :without-gcing
   :without-interrupts
   :with-interrupt-bindings))

(defpackage :sb-assem
  (:documentation "private: the assembler, used by the compiler")
  (:use "CL" :sb-ext :sb-int)
  (:intern :branch :flushable)
  (:export :assembly-unit
           :assembly-unit-bits
           :+inst-alignment-bytes+

           :assem-scheduler-p
           :+assem-max-locations+

           :*asmstream* :make-asmstream
           :asmstream-data-section
           :asmstream-code-section
           :asmstream-elsewhere-section
           :asmstream-elsewhere-label
           :asmstream-constant-table
           :asmstream-constant-vector
           :append-sections :assemble-sections
           :emit ".ALIGN" ".BYTE" ".BYTES" ".LISPWORDS" ".SKIP"
           ".COMMENT"
           :emit-alignment :emit-byte :emit-back-patch
           :emit-chooser :define-bitfield-emitter
           :define-instruction :define-instruction-macro
           :emit-postit
           :any-alignment-between-p

           :make-segment :segment-origin :assemble
           :segment-buffer
           :segment-encoder-state
           :segment-header-skew
           :inst :inst* :label :label-p :gen-label
           :emit-label :label-position :label-usedp
           :finalize-segment
           :segment-contents-as-vector :write-segment-contents
           :reads :writes :segment
           :without-scheduling
           :variable-length
           :segment-collect-dynamic-statistics
           :section-start
           :stmt-labels :stmt-prefix :stmt-op :stmt-operands
           :stmt-plist
           :stmt-prev :stmt-next
           :add-stmt-labels :delete-stmt
           :replace-prefixed :replace-stmt :replace-operands
           :labeled-statement-p
           :defpattern))

(defpackage :sb-alien
  ;; FIXME: This nickname is a deprecated hack for backwards
  ;; compatibility with code which assumed the CMUCL-style
  ;; SB-ALIEN/SB-C-CALL split. That split went away and was deprecated
  ;; in 0.7.0, so we should get rid of this nickname after a while.
  (:nicknames :sb-c-call)
  (:documentation "public: the `ALIEN` foreign function interface (If you're
porting CMUCL code, note that this package corresponds roughly to a union
of the packages `ALIEN` and `C-CALL` at the time of the SBCL fork. `SB-C-CALL`
is a deprecated nickname to help ease the transition from older versions
of SBCL which maintained the CMUCL-style split into two packages.)")
  (:use "CL" :sb-ext :sb-int :sb-sys :sb-alien-internals)
  (:import-from "CL" "*" :array :char :double-float :float :function
                :boolean :integer :long-float :single-float :union :values)
  (:import-from :sb-sys :system-area-pointer)
  (:export "*" :addr :alien :alien-funcall :alien-funcall-into :alien-sap
           :alien-size :array :boolean :cast :char :c-string
           :define-alien-routine :define-alien-type :define-alien-variable
           :deref :double-float :double :enum :extern-alien
           :float :free-alien :function
           :long-float
           :get-errno :set-errno
           :int
           :integer
           :load-1-foreign :load-foreign :load-shared-object :long :long-long
           :make-alien
           :make-alien-string
           :null-alien
           :off-t
           :sap-alien :short :signed
           :single-float
           :size-t :ssize-t
           :slot :struct
           :system-area-pointer
           :undefined-alien-error
           :union
           :unload-shared-object
           :unsigned
           :unsigned-char :unsigned-int :unsigned-long :unsigned-long-long :unsigned-short
           :word :signed-word
           :utf8-string
           :values
           :void
           :with-alien))

(defpackage :sb-unix
  (:documentation
   "private: a wrapper layer for SBCL itself to use when talking with
an underlying Unix-y operating system.  This was a public package in
CMUCL, but that was different.  CMUCL's UNIX package tried to
provide a comprehensive, stable Unix interface suitable for the end
user.  This package only tries to implement what happens to be needed
by the current implementation of SBCL, and makes no guarantees of
interface stability.")
  (:use "CL" :sb-alien :sb-ext :sb-int :sb-sys)
  (:export
   ;; wrappers around Unix stuff to give just what Lisp needs
   :nanosleep
   :uid-username
   :uid-homedir
   :user-homedir
   :sb-mkstemp
   :unix-offset
   :fd-type

   :size-t
   :off-t
   ;; Most of this is random detritus worthy of deletion,
   ;; and the ordering is not alphabetical or anything sane.

   ;; stuff with a one-to-one mapping to Unix constructs

   :f_ok
   :unix-access :unix-setitimer :unix-getitimer
   :l_incr :l_set :l_xtnd :o_append :o_creat :o_noctty :o_excl
   :o_rdonly :o_rdwr :o_trunc :o_wronly :posix-getcwd
   :posix-getcwd/
   :ru-idrss :ru-inblock :ru-isrss :ru-ixrss
   :ru-majflt :ru-maxrss :ru-minflt :ru-msgrcv :ru-msgsnd
   :ru-nivcsw :ru-nsignals :ru-nswap :ru-nvcsw :ru-oublock
   :ru-stime :ru-utime :rusage_children :rusage_self
   :r_ok :s-ifdir :s-iflnk :s-ifmt
   :s-ifreg
   :st-atime :st-blksize :st-blocks
   :st-ctime :st-dev :st-gid :st-mode :st-mtime :st-nlink
   :st-rdev :st-size :st-uid :stat :time-t
   :timeval
   :clock-gettime :tv-sec :tv-usec
   :unix-close
   :unix-closedir :unix-dirent-name :unix-dup :unix-fclose
   :unix-file-mode :unix-fstat
   :unix-gethostname :unix-getpid :unix-getrusage
   :unix-gettimeofday :unix-getuid :unix-gid
   :unix-exit
   :unix-isatty :unix-lseek :unix-lstat :unix-mkdir
   :unix-open :unix-opendir :unix-pathname :unix-pid
   :unix-pipe :unix-poll :unix-simple-poll
   :unix-tmpfile
   :unix-read :unix-readdir :unix-readlink :unix-realpath
   :unix-rename :unix-stat :unix-uid
   :unix-unlink :unix-write
   :wcontinued :wnohang :wuntraced
   :w_ok :x_ok
   :sc-nprocessors-onln
   :void-syscall
   :clock-thread-cputime-id :clock-process-cputime-id :clock-realtime
   :clock-monotonic :clock-monotonic-raw :clock-monotonic-coarse

   ;; signals

   :sigalrm :sigbus :sigchld :sigcont :sigemt :sigfpe
   :sighup :sigill :sigint :sigio :sigkill
   :sigpipe :sigprof :sigquit :sigsegv :sigstop :sigsys
   :sigterm :sigtrap :sigtstp :sigttin :sigttou :sigurg
   :sigusr1 :sigusr2 :sigvtalrm :sigwinch
   :sigxcpu :sigxfsz

   ;; errors

   :eagain :ebadf :eexist :eintr :eio :eloop :enoent
   :epipe :ewouldblock

   :pollfd :pollin :pollout :pollhup :pollnval :pollerr
   :fd :events :revents
   :fd-isset :fd-set :unix-fast-select
   :pthread-kill :raise :unix-kill :unix-killpg
   :fd-zero :fd-clr
   :fd-setsize))

#+win32
(defpackage :sb-win32
  (:documentation "private: a wrapper layer for Win32 functions needed by
SBCL itself")
  (:use "CL" :sb-alien :sb-ext :sb-int :sb-sys)
  (:export :bool
           :close-handle
           :create-file
           :create-file-mapping
           :crypt-gen-random
           :dword
           :exception
           :exception-record
           :exception-context
           :exception-code
           :file-create-always
           :file-create-new
           :file-open-always
           :file-open-existing
           :file-truncate-existing
           :flush-console-input-buffer
           :flush-view-of-file
           :format-system-message
           :get-file-attributes
           :get-file-size-ex
           :get-file-type
           :get-last-error
           :get-osfhandle
           :get-version-ex
           :handle
           :handle-clear-input
           :handle-listen
           :int-ptr
           :invalid-handle
           :lseeki64
           :map-view-of-file
           :millisleep
           :peek-console-input
           :peek-named-pipe
           :read-file
           :unixlike-close
           :unixlike-open
           :unmap-view-of-file
           :wait-object-or-signal
           :write-file
           :with-process-times))

(defpackage :sb-bignum
  (:documentation "private: bignum implementation")
  (:use "CL" :sb-int :sb-ext)
  (:export :%add-with-carry
           :%allocate-bignum :%ashl :%ashr
           :%bignum-length :%bignum-ref :%bignum-ref-with-offset
           :%bignum-set
           #+bignum-assertions :%%bignum-set
           :%bignum-set-length :%digit-0-or-plusp
           :%digit-logical-shift-right
           :%fixnum-digit-with-correct-sign
           :%bigfloor
           :%multiply :%multiply-and-add
           :%subtract-with-borrow :add-bignums :add-bignum-fixnum
           :bignum-ashift-left :bignum-ashift-left-fixnum
           :bignum-ashift-right
           :bignum-compare
           :bignum-element-type :bignum-gcd :bignum-index
           :bignum-length
           :bignum-integer-length
           :bignum-logbitp
           :bignum-logcount :bignum-logical-and
           :bignum-logical-ior :bignum-logical-not
           :bignum-logical-xor :bignum-plus-p
           :bignum-to-single-float :bignum-to-double-float
           :bignum-truncate :bignum-truncate-single-digit
           :bit-index
           :make-small-bignum :maximum-bignum-length
           :multiply-bignum-and-fixnum :multiply-bignums
           :multiply-fixnums :negate-bignum
           :%random-bignum
           :subtract-bignum :subtract-fixnum-bignum :subtract-bignum-fixnum
           :sxhash-bignum
           :sxhash-bignum-double-float :sxhash-bignum-single-float
           :half-bignum-element-type :half-bignum-index :half-bignum-length
           :%half-bignum-ref :%half-bigfloor
           :unary-truncate-single-float-to-bignum
           :unary-truncate-double-float-to-bignum
           :unary-truncate-single-float-to-bignum-div
           :unary-truncate-double-float-to-bignum-div
           :%unary-truncate-single-float-to-bignum
           :%unary-truncate-double-float-to-bignum))

;;; FIXME: This package is awfully huge. It'd probably be good to
;;; split it. There's at least one natural way to split it: the
;;; implementation of the Lisp type system (e.g. TYPE-INTERSECTION and
;;; SPECIFIER-TYPE) could move to a separate package SB-TYPE. (There's
;;; lots of stuff which currently uses the SB-KERNEL package which
;;; doesn't actually use the type system stuff.) And maybe other
;;; possible splits too:
;;;   * Pull GC stuff (*GC-INHIBIT*, *GC-PENDING*, etc.)
;;;     out into SB-GC.
;;;   * Pull special case implementations of sequence functions (e.g.
;;;     %MAP-TO-LIST-ARITY-1 and %FIND-POSITION-IF-NOT) and
;;;     other sequence function implementation grot into SB-SEQ.
;;;   * Pull all the math stuff (%ACOS, %COSH, WORD-LOGICAL-AND...)
;;;     into SB-MATH.
;;;   * Pull all the array stuff (%ARRAY-DATA,
;;;     WITH-ARRAY-DATA, ALLOCATE-VECTOR, HAIRY-DATA-VECTOR-REF...)
;;;     into SB-ARRAY.
;;;   * Pull all the streams stuff out into SB-STREAM.
;;;   * Pull all the OBJECT-NOT-FOO symbols out. Maybe we could even
;;;     figure out a way to stop exporting them? Failing that,
;;;     they could be in SB-INTERR.
;;;     Or better still, since error names are basically meaningless except
;;;     for the ~18 errors that are _not_ object-not-<x>, stop naming them.
;;;     C just needs a map from number -> string-to-show.
(defpackage :sb-kernel
  (:documentation
   "private: Theoretically this 'hides state and types used for package
integration' (said CMUCL architecture.tex) and that probably was and
is a good idea, but see SB-SYS re. blurring of boundaries.")
  (:use "CL" :sb-alien :sb-alien-internals :sb-bignum
        :sb-ext :sb-int :sb-sys :sb-gray)
  #+sb-simd-pack
  (:import-from :sb-ext
                :simd-pack
                :simd-pack-p
                :%make-simd-pack-ub32
                :%make-simd-pack-ub64
                :%make-simd-pack-double
                :%make-simd-pack-single)
  (:export :%%data-vector-reffers%%
           :%%data-vector-setters%%
           :%acos :%acosh
           :%acosf :%acoshf
           :%adjoin
           :%adjoin-eq
           :%adjoin-key
           :%adjoin-key-eq
           :%adjoin-key-test
           :%adjoin-key-test-not
           :%adjoin-test
           :%adjoin-test-not
           :%array-available-elements
           :%array-data
           :%array-data-vector     ; DO NOT USE !!!

           :%array-dimension :%array-displaced-p
           :%array-displaced-from
           :%array-displacement :%array-fill-pointer
           :%array-rank :array-rank=
           :simple-array-header-of-rank-p
           :%array-atomic-incf/word
           :%ash/right
           :%assoc
           :%assoc-eq
           :%assoc-if
           :%assoc-if-key
           :%assoc-if-not
           :%assoc-if-not-key
           :%assoc-key
           :%assoc-key-eq
           :%assoc-key-test
           :%assoc-key-test-not
           :%assoc-test
           :%assoc-test-not
           :%asin :%asinh :%atan :%atan2 :%atanh
           :%asinf :%asinhf :%atanf :%atan2f :%atanhf
           :%atomic-dec-car :%atomic-inc-car
           :%atomic-dec-cdr :%atomic-inc-cdr
           :%atomic-dec-symbol-global-value
           :%atomic-inc-symbol-global-value
           :%caller-frame
           :%caller-pc
           :%check-bound :check-bound
           :%check-generic-sequence-bounds
           :%check-vector-sequence-bounds
           :%cas-symbol-global-value
           :%copy-instance :%copy-instance-slots
           :%compare-and-swap-car
           :%compare-and-swap-cdr
           :%compare-and-swap-svref
           :%compare-and-swap-symbol-value
           :%concatenate-to-base-string :%concatenate-to-base-string-subseq
           :%concatenate-to-string :%concatenate-to-string-subseq
           :%concatenate-to-simple-vector :%concatenate-to-simple-vector-subseq
           :%concatenate-to-list :%concatenate-to-list-subseq
           :%concatenate-to-vector :%concatenate-to-vector-subseq
           :contains-hairy-type-p :contains-unknown-type-p :opaque-type-p
           :%cos :%cosh :%cosf :%coshf
           :%data-vector-and-index :%data-vector-and-index/check-bound
           :%data-vector-and-index/known
           :%data-vector-pop :%data-vector-push
           :%deposit-field
           :%double-float :%dpb :%eql
           :%exit
           :%exp :%expm1
           :%expf :%expm1f
           :ash-right :ash-right-two-words
           :ash-left-add :ash-left-word-add
           :count-trailing-zeros
           :fill-pointer-error
           :%find-position
           :%find-position-vector-macro :%find-position-if
           :%find-position-if-vector-macro :%find-position-if-not
           :%find-position-if-not-vector-macro
           :fp> :fp>= :fp< :fp<=
           :reduce-append
           :%hypot :%hypotf
           :%instance-cas
           :%ldb
           :%log :%log10
           :%logf :%log10f
           :%last0
           :%last1
           :%lastn/fixnum
           :%lastn/bignum
           :%log1p :%log2 :%log1pf :%log2f
           :log-double-float :log-single-float
           :log-double-float2 :log-single-float2
           :sqrt-double-float :sqrt-single-float
           :expt-double-float :expt-single-float
           #+long-float :%long-float
           :%make-array
           :%make-complex :%make-funcallable-instance
           :%make-funcallable-structure-instance-allocator
           :%make-instance :%make-instance/mixed
           :%make-lisp-obj
           :%make-list
           :unaligned-dx-cons
           :%make-ratio
           #+sb-simd-pack :%make-simd-pack
           #+sb-simd-pack-256 :%make-simd-pack-256
           #+sb-simd-pack-512 :%make-simd-pack-512
           #+sb-simd-pack-512 :%make-simd-pack-512-mask
           :%make-structure-instance
           :%make-structure-instance-allocator
           :%map :%map-for-effect-arity-1
           :%map-to-list-arity-1 :%map-to-simple-vector-arity-1
           :%mask-field
           :%member
           :%member-eq
           :%member-if
           :%member-if-key
           :%member-if-not
           :%member-if-not-key
           :%member-key
           :%member-key-eq
           :%member-key-test
           :%member-key-test-not
           :%member-test
           :%member-test-not
           :%multiply-high :%signed-multiply-high
           :rotate-right-word
           :%negate
           :%pow :%powf
           :%new-instance
           :%other-pointer-widetag
           :%pcl-instance-p
           :%puthash
           :%rassoc
           :%rassoc-eq
           :%rassoc-if
           :%rassoc-if-key
           :%rassoc-if-not
           :%rassoc-if-not-key
           :%rassoc-key
           :%rassoc-key-eq
           :%rassoc-key-test
           :%rassoc-key-test-not
           :%rassoc-test
           :%rassoc-test-not
           :%vector-raw-bits
           :%raw-instance-atomic-incf/word
           :%raw-instance-cas/word :%raw-instance-xchg/word
           :%raw-instance-ref/word :%raw-instance-set/word
           :%raw-instance-cas/signed-word
           :%raw-instance-ref/signed-word :%raw-instance-set/signed-word
           :%raw-instance-ref/single :%raw-instance-set/single
           :%raw-instance-ref/double :%raw-instance-set/double
           :%raw-instance-ref/complex-single
           :%raw-instance-set/complex-single
           :%raw-instance-ref/complex-double
           :%raw-instance-set/complex-double
           :round-double :round-single
           :%set-array-dimension :%set-funcallable-instance-info
           :%set-vector-raw-bits
           :%set-sap-ref-16 :%set-sap-ref-32 :%set-sap-ref-64
           :%set-sap-ref-word :%set-sap-ref-8 :%set-sap-ref-double
           :%set-sap-ref-lispobj :%set-sap-ref-long :%set-sap-ref-sap
           :%set-sap-ref-single :%set-signed-sap-ref-16
           :%set-signed-sap-ref-32 :%set-signed-sap-ref-64
           :%set-signed-sap-ref-word
           :%set-signed-sap-ref-8 :%set-stack-ref
           :%sin :%sinh :%sinf :%sinhf
           :%sqrt :%sqrtf
           :%single-float :%single-float-no-double-float
           :%sxhash-bit-vector :%sxhash-simple-bit-vector
           :%sxhash-string :%sxhash-simple-string
           :%sxhash-simple-substring :%tan :%tanh :%tanf :%tanhf
           :the*
           :%unary-round :%unary-ceiling :%unary-floor
           :%unary-truncate :unary-truncate
           :%unary-truncate/single-float
           :%unary-truncate/double-float
           :%unary-fround

           :%with-array-data
           :%with-array-data/fp
           :%with-array-data-macro
           :*current-internal-error-context*
           :*current-level-in-print*
           :*empty-type*
           :*eval-calls*
           :*gc-inhibit* :*gc-pending*
           :*gc-pin-code-pages*
           #+sb-thread :*stop-for-gc-pending*
           :*in-without-gcing*
           :*universal-type*
           :*universal-fun-type* :*unparse-fun-type-simplify*
           :*wild-type* :word-logical-and :word-logical-andc1
           :word-logical-andc2 :word-logical-eqv
           :word-logical-nand :word-logical-nor :word-logical-not
           :word-logical-or :word-logical-orc1 :word-logical-orc2
           :word-logical-xor
           :alien-type-type :alien-type-type-alien-type :alien-type-type-p
           :allocate-vector :allocate-static-vector
           :array-dimensions-equal :array-dimensions-equal-list
           :assert-symbol-home-package-unlocked
           :build-ratio
           :program-assert-symbol-home-package-unlocked
           :with-single-package-locked-error
           :args-type :args-type-allowp :args-type-keyp
           :args-type-keywords :args-type-optional :args-type-p
           :args-type-required :args-type-rest
           :array-header-p :simple-array-header-p
           :array-type :array-type-complexp
           :array-type-dimensions :array-type-element-type
           :array-type-p :array-type-specialized-element-type
           :array-underlying-widetag
           :assert-error
           #+sb-unicode :base-char-p
           :base-string-p
           :bind :binding-stack-pointer-sap
           :bogus-arg-to-values-list-error :boole-code
           :bounding-indices-bad-error :byte-specifier :%byte-blt
           :boolean-or
           :function-designator
           :car-eq-if-listp
           :case-body-error
           :character-set :character-set-type
           :character-set-type-pairs
           #+sb-unicode :character-string-p
           :charpos
           :check-for-circularity
           :check-type-error :check-type-error-trap
           :closed-flame
           :class-classoid
           :code-component :code-component-p
           :code-header-ref :code-header-set :code-header-words
           :code-jump-table-words
           :code-instructions :code-n-unboxed-data-bytes
           :code-object-size :code-trailer-ref
           :coerce-symbol-to-fun
           :coerce-to-extended-sequence
           :coerce-to-fun :coerce-to-lexenv :coerce-to-list
           :coerce-to-values :coerce-to-vector
           :complex-double-float :complex-double-float-p
           :complex-float-p
           #+long-float (:complex-long-float :complex-long-float-p)
           :complex-rational-p
           :complex-single-float :complex-single-float-p
           :complex-vector-p :compound-type :compound-type-p
           :compound-type-types
           :condition-designator-head
           :cons-type :cons-type-car-type
           :cons-type-cdr-type :cons-type-p :consed-sequence
           :constant :constant-type :constant-type-p
           :constant-type-type :containing-integer-type
           :control-stack-pointer-sap
           :csubtypep :ctype :type-hash-value :ctype-of
           :ctype-p :ctypep
           :ctype-array-dimensions :ctype-array-specialized-element-types
           :current-fp :current-sp
           :data-nil-vector-ref
           :data-vector-ref :data-vector-ref-with-offset
           :data-vector-set :data-vector-set-with-offset
           :declaration-type-conflict-error
           :decode-double-float
           #+long-float :decode-long-float
           :decode-single-float
           :define-error-wrapper
           :define-structure-slot-addressor
           :defined-ftype-matches-declared-ftype-p
           :!defstruct-with-alternate-metaclass :descend-into
           :division-by-zero-error
           :do-rest-arg
           :do-instance-tagged-slot
           :do-layout-bitmap
           :double-float-exponent
           :double-float-bits
           :double-float-high-bits :double-float-int-exponent
           :double-float-low-bits :double-float-significand
           :dsd-accessor-name :dsd-always-boundp :dsd-default :dsd-index
           :dsd-name :dsd-raw-type :dsd-read-only :dsd-primitives :dsd-type
           :dsd-reader
           :dynamic-space-obj-p
           :dynbind
           :float-wait :dynamic-space-free-pointer :dynamic-usage
           :effective-find-position-test
           :effective-find-position-key
           :ensure-symbol-tls-index
           :error-number-or-lose
           :external-format-designator
           :fast-&rest-nth
           :filename
           :fill-array
           :fill-data-vector
           :find-defstruct-description
           :find-or-create-fdefn
           :float-exponent
           :float-format-name
           :float-format-max :float-int-exponent
           :float-infinity-or-nan-p
           :float-sign-bit :float-sign-bit-set-p
           :floating-point-exception :form :format-control
           :*free-interrupt-context-index* :funcallable-instance-p
           :fsc-instance-hash
           :%fun-code-offset :fun-code-header
           :fun-designator-type :fun-designator-type-p
           :fun-type :fun-type-allowp
           :fun-type-keyp :fun-type-keywords :fun-type-nargs
           :fun-type-optional :fun-type-p :fun-type-required
           :fun-type-rest :fun-type-returns :fun-type-wild-args
           :fun-type-change-return
           :generalized-boolean
           :generic-abstract-type-function
           :get-closure-length :get-header-data
           :function-header-word
           :instance-header-word
           :get-lisp-obj-address :generation-of :object-card-marks
           :lowtag-of :widetag-of :widetag=
           :hairy-data-vector-ref
           :hairy-data-vector-ref/check-bounds  :hairy-data-vector-set
           :hairy-data-vector-set/check-bounds
           :vector-hairy-data-vector-ref
           :vector-hairy-data-vector-ref/check-bounds :vector-hairy-data-vector-set
           :vector-hairy-data-vector-set/check-bounds
           :string-hairy-data-vector-ref
           :string-hairy-data-vector-ref/check-bounds :string-hairy-data-vector-set
           :string-hairy-data-vector-set/check-bounds
           :hairy-type :hairy-type-p :hairy-type-specifier
           :handle-circularity :host :ill-bin
           :ill-bout :ill-in :ill-out :index-or-minus-1
           :index-too-large-error :*!initial-assembler-routines*
           :*!initial-symbols*
           :integer-decode-double-float
           #+long-float :integer-decode-long-float
           :integer-decode-single-float :internal-error
           #+win32 :handle-win32-exception
           :internal-time :internal-seconds
           :internal-seconds-limit :safe-internal-seconds-limit
           :interpreted-function
           :intersection-type :intersection-type-p
           :intersection-type-types :invalid-arg-count-error
           :local-invalid-arg-count-error
           :invalid-unwind-error
           :irrational :key-info
           :key-info-name :key-info-p :key-info-type
           :layout-bitmap
           :layout-classoid-name
           :layout-depthoid
           :layout-slot-table
           :layout-equalp-impl
           :bitmap-nwords
           :layout-depthoid
           :layout-id :ensure-layout-id
           :layout-for-pcl-obj-p
           #+(or x86-64 x86) :%lea
           :lexenv :lexenv-designator :line-length
           :list-abstract-type-function
           :list-copy-seq
           :list-fill
           :list-subseq
           :list-reverse-into-vector :list-reverse-into-vector-cddr
           :ansi-stream
           :ansi-stream-bin :ansi-stream-bout
           :ansi-stream-in
           :ansi-stream-in-buffer :ansi-stream-in-index
           :ansi-stream-misc
           :ansi-stream-n-bin
           :ansi-stream-cout :ansi-stream-sout
           :complex-vector
           :list-to-vector :list-to-weak-vector :vector-to-list
           :logical-host :logical-host-designator
           :make-alien-type-type
           :make-array-header :make-array-type :make-cons-type
           :%make-double-float
           :make-double-float :make-fun-type :make-key-info
           :make-lisp-obj
           #+long-float :make-long-float
           :make-member-type :make-null-lexenv
           :make-eql-type :member-type-from-list
           :make-negation-type :type-negation
           :make-numeric-type :make-numeric-union-type
           :make-single-float
           :make-unbound-marker
           :make-short-values-type :make-single-value-type
           :make-value-cell :make-values-type
           :mapc-member-type-members :mapcar-member-type-members
           :member-type :member-type-members :member-type-p
           :member-type-size
           :modified-numeric-type
           :most-negative-exactly-double-float-integer
           :most-negative-exactly-single-float-integer
           :most-positive-exactly-double-float-integer
           :most-positive-exactly-single-float-integer
           :named-type :named-type-name :named-type-p
           :negate :negation-type :negation-type-type :negation-type-p
           :nil-array-accessed-error
           :nil-fun-returned-error
           :non-null-symbol-p
           :numeric-contagion :numeric-type
           :numeric-type-class :numeric-type-complexp
           :numtype-aspects-eq :numeric-type-format
           :numeric-type-high :numeric-type-low :numeric-type-p
           :numeric-union-type :numeric-union-type-p
           :numeric-union-type-low :numeric-union-type-high
           :flatten-numeric-union-types
           :object-not-array-error :object-not-character-error
           :object-not-base-string-error :object-not-bignum-error
           :object-not-bit-vector-error
           #+sb-unicode :object-not-character-string-error
           :object-not-complex-error
           :object-not-complex-float-error
           :object-not-complex-single-float-error
           #+long-float :object-not-complex-long-float-error
           :object-not-complex-double-float-error
           :object-not-complex-rational-error
           ;; FIXME: It's confusing using "complex" to mean both
           ;; "not on the real number line" and "not of a
           ;; SIMPLE-ARRAY nature". Perhaps we could rename all the
           ;; uses in the second sense as "hairy" instead?

           :object-not-complex-vector-error :object-not-cons-error
           :object-not-double-float-error :object-not-fixnum-error
           :object-not-float-error :object-not-function-error
           :object-not-instance-error :object-not-integer-error
           :object-not-list-error
           #+long-float :object-not-long-float-error
           :object-not-number-error :object-not-ratio-error
           :object-not-rational-error :object-not-real-error
           :object-not-sap-error :object-not-signed-byte-32-error
           :object-not-signed-byte-64-error
           :object-not-simple-array-complex-double-float-error
           #+long-float
           :object-not-simple-array-complex-long-float-error
           #+sb-simd-pack     :object-not-simd-pack-error
           #+sb-simd-pack-256 :object-not-simd-pack-256-error
           #+sb-simd-pack-512 :object-not-simd-pack-512-error
           #+sb-simd-pack-512 :object-not-simd-pack-512-mask-error
           :object-not-simple-array-complex-single-float-error
           :object-not-simple-array-double-float-error
           :object-not-simple-array-error
           #+long-float :object-not-simple-array-long-float-error
           :object-not-simple-array-nil-error
           :object-not-simple-array-single-float-error
           :object-not-simple-array-unsigned-byte-15-error
           :object-not-simple-array-unsigned-byte-16-error
           :object-not-simple-array-unsigned-byte-2-error
           ;; KLUDGE: 32-bit and 64-bit ports implement a different
           ;; set of specialized array types.  Various bits of code
           ;; in SBCL assume that symbols connected to the
           ;; specialized array types are exported.  But there's not
           ;; a good way at this point to know whether the port for
           ;; which we're building is 32-bit or 64-bit.  Granted, we
           ;; could hardcode the particulars (or even come up with a
           ;; special :64BIT feature), but that seems a little
           ;; inelegant.  For now, we brute-force the issue by
           ;; always exporting all the names required for both
           ;; 32-bit and 64-bit ports.  Other bits connected to the
           ;; same issue are noted throughout the code below with
           ;; the tag "32/64-bit issues".  --njf, 2004-08-09

           :object-not-simple-array-unsigned-fixnum-error
           :object-not-simple-array-unsigned-byte-31-error
           :object-not-simple-array-unsigned-byte-32-error
           :object-not-simple-array-unsigned-byte-4-error
           :object-not-simple-array-unsigned-byte-63-error
           :object-not-simple-array-unsigned-byte-64-error
           :object-not-simple-array-unsigned-byte-7-error
           :object-not-simple-array-unsigned-byte-8-error
           :object-not-simple-array-signed-byte-16-error
           :object-not-simple-array-fixnum-error
           :object-not-simple-array-signed-byte-32-error
           :object-not-simple-array-signed-byte-64-error
           :object-not-simple-array-signed-byte-8-error
           :object-not-simple-bit-vector-error
           :object-not-simple-base-string-error
           #+sb-unicode :object-not-simple-character-string-error
           :object-not-simple-string-error
           :object-not-simple-vector-error
           :object-not-single-float-error :object-not-string-error
           :object-not-symbol-error
           :object-not-type-error
           :object-not-unsigned-byte-32-error
           :object-not-unsigned-byte-64-error
           :object-not-vector-error
           :object-not-vector-nil-error
           :object-not-weak-pointer-error
           :odd-key-args-error :output-object :output-ugly-object
           :overflow* :overflow+ :overflow-
           :overflow-ash :overflow-negate
           :*-by-fixnum-to-fixnum
           :package-designator :package-doc-string
           :package-internal-symbols :package-external-symbols
           :parse-unknown-type
           :parse-unknown-type-specifier
           :pathname-designator :pathname-component-case
           :descriptor-hash32
           :pointerp
           #+(or x86 x86-64) :*pseudo-atomic-bits*
           :punt-print-if-too-long
           :read-only-space-obj-p
           :reader-impossible-number-error
           :reader-eof-error
           :restart-designator
           :run-pending-finalizers
           :scale-double-float
           #+long-float :scale-long-float
           :scale-single-float
           :schwartzian-stable-sort-list :schwartzian-stable-sort-vector
           :scrub-power-cache
           :sequencep :sequence-count :sequence-end
           :set-array-header :set-header-data
           :stack-allocated-object-overflows-stack-error
           :assign-vector-flags :logior-header-bits :reset-header-bits
           :logior-array-flags :reset-array-flags
           :test-header-data-bit
           :shift-towards-end
           :shift-towards-start :shrink-vector :%shrink-vector
           :signed-byte-8-p :signed-byte-16-p
           :signed-byte-32-p :signed-byte-64-p
           :simple-rank-1-array-*-p
           :simple-array-complex-double-float-p
           #+long-float :simple-array-complex-long-float-p
           :simple-array-complex-single-float-p
           :simple-array-double-float-p
           #+long-float :simple-array-long-float-p
           :simple-array-nil-p :simple-array-p
           :simple-array-single-float-p
           :simple-array-unsigned-byte-15-p
           :simple-array-unsigned-byte-16-p
           :simple-array-unsigned-byte-2-p
           :simple-array-unsigned-fixnum-p
           :simple-array-unsigned-byte-31-p
           :simple-array-unsigned-byte-32-p
           :simple-array-unsigned-byte-4-p
           :simple-array-unsigned-byte-63-p
           :simple-array-unsigned-byte-64-p
           :simple-array-unsigned-byte-7-p
           :simple-array-unsigned-byte-8-p
           :simple-array-signed-byte-16-p
           :simple-array-fixnum-p
           :simple-array-signed-byte-32-p
           :simple-array-signed-byte-64-p
           :simple-array-signed-byte-8-p :simple-base-string-p
           :simple-character-string
           #+sb-unicode :simple-character-string-p
           :simple-package-error :simple-unboxed-array
           :single-float-bits :single-float-exponent
           :single-float-int-exponent :single-float-significand
           :single-float-sign :single-float-copysign
           :single-value-type :single-value-specifier-type
           :specifier-type
           :stack-ref :stream-designator :string-designator
           :string-fill
           :struct-slot-sap
           :structure-ctor-lambda-parts
           :structure-instance-accessor-p
           :sub-gc
           :symbol-tls-index
           :symbols-designator
           :%instance-length
           :%instance-ref :%instance-ref-eq :%instance-types=
           :%instance-set
           :testable-type-p
           :tls-exhausted-error
           :too-many-return-values-error
           :*top-level-form-p*
           :two-arg-* :two-arg-+ :two-arg-- :two-arg-/
           :two-arg-/= :two-arg-< :two-arg-<= :two-arg-=
           :two-arg-> :two-arg->= :two-arg-and :two-arg-eqv
           :two-arg-gcd :two-arg-ior :two-arg-lcm :two-arg-xor
           :two-arg-string= :two-arg-string-equal :two-arg-string<
           :two-arg-string> :two-arg-string<= :two-arg-string>=
           :two-arg-string/= :two-arg-string-lessp :two-arg-string-greaterp
           :two-arg-string-not-lessp :two-arg-string-not-greaterp :two-arg-string-not-equal
           :range< :range<= :range<<= :range<=<
           :check-range<= :check-range<<= :check-range<=<
           :type-*-to-t
           :type-difference :type-intersection
           :type-intersection2
           :type-singleton-p
           :type-single-value-p :type-specifier :type-union
           :type/= :type= :types-equal-or-intersect
           :type-or-nil-if-unknown
           :type-error-datum-stored-type
           :unbound-symbol-error :unboxed-array
           :undefined-fun-error :undefined-alien-fun-error
           :union-type :union-type-p
           :union-type-types :unknown-error
           :uninitialized-element-error ; for Lisp arrays

           :uninitialized-memory-error  ; for SAPs

           :unknown-key-arg-error :unknown-type :unknown-type-p
           :unknown-type-specifier :unseen-throw-tag-error
           :unsigned-byte-32-p :unsigned-byte-64-p
           :update-object-layout
           :valid-macroexpand-hook
           :value-cell-ref :value-cell-set :values-specifier-type
           :values-specifier-type-cache-clear :values-subtypep
           :values-type :values-type-in
           :values-type-intersection :values-type-nth
           :values-type-min-value-count :values-type-max-value-count
           :values-type-may-be-single-value-p :values-type-optional
           :values-type-out :values-type-p :values-type-required
           :values-type-rest :values-type-union
           :values-type-types :values-types
           :values-types-equal-or-intersect

           :*vector-without-complex-typecode-infos*
           :vector-single-float-p :vector-double-float-p
           :vector-unsigned-byte-2-p :vector-unsigned-byte-4-p
           :vector-unsigned-byte-7-p :vector-unsigned-byte-8-p
           :vector-unsigned-byte-15-p :vector-unsigned-byte-16-p
           :vector-unsigned-byte-31-p :vector-unsigned-byte-32-p
           :vector-unsigned-byte-63-p :vector-unsigned-byte-64-p
           :vector-signed-byte-8-p :vector-signed-byte-16-p
           :vector-fixnum-p :vector-signed-byte-32-p
           :vector-signed-byte-64-p :vector-complex-single-float-p
           :vector-complex-double-float-p :vector-t-p

           :vector-nil-p
           :vector-fill :vector-fill/t
           :vector-subseq
           :vector-to-vector
           :with-array-data
           :with-circularity-detection
           :with-world-lock

           ;; bit bash fillers

           :ub1-bash-fill
           :ub2-bash-fill
           :ub4-bash-fill
           :ub8-bash-fill
           :ub16-bash-fill
           :ub32-bash-fill
           :ub64-bash-fill

           :ub1-bash-fill-with-ub1 :ub1-bash-fill-with-sb1
           :ub2-bash-fill-with-ub2 :ub2-bash-fill-with-sb2
           :ub4-bash-fill-with-ub4 :ub4-bash-fill-with-sb4
           :ub8-bash-fill-with-ub8 :ub8-bash-fill-with-sb8
           :ub16-bash-fill-with-ub16 :ub16-bash-fill-with-sb16
           :ub32-bash-fill-with-ub32 :ub32-bash-fill-with-sb32
           :ub64-bash-fill-with-sb64
           :ub32-bash-fill-with-fixnum :ub64-bash-fill-with-fixnum
           :ub32-bash-fill-with-single-float
           :ub64-bash-fill-with-double-float
           :ub64-bash-fill-with-complex-single-float

           ;; bit bash copiers

           :system-area-ub8-copy
           :copy-ub8-to-system-area :copy-ub8-from-system-area
           :ub1-bash-copy
           :ub2-bash-copy
           :ub4-bash-copy
           :ub8-bash-copy
           :ub16-bash-copy
           :ub32-bash-copy
           :ub64-bash-copy

           ;; Bit bashing position for bit-vectors

           :%bit-position :%bit-pos-fwd :%bit-pos-rev
           :%bit-position/0 :%bit-pos-fwd/0 :%bit-pos-rev/0
           :%bit-position/1 :%bit-pos-fwd/1 :%bit-pos-rev/1

           ;; SIMPLE-FUN type and accessors

           :simple-fun
           :simple-fun-p
           :%simple-fun-arglist
           :%simple-fun-doc
           :%simple-fun-info
           :%simple-fun-lexpr
           :%simple-fun-name
           :%simple-fun-text-len
           :%simple-fun-source
           :%simple-fun-type
           :%simple-fun-xrefs

           ;; CLOSURE type and accessors

           :closure
           :closurep
           :do-closure-values
           :%closure-fun
           :%closure-index-ref
           :%closure-index-set
           :%closure-values

           ;; Abstract function accessors

           :%fun-fun
           :%fun-lambda-list
           :%fun-name

           :fdefn :make-fdefn :fdefn-p :fdefn-name :fdefn-fun
           #-linkage-space :fdefn-makunbound ; tree shaker won't delete an external symbol
           :%coerce-callable-to-fun
           :%coerce-callable-for-call
           :%fun-pointer-widetag
           :*maximum-error-depth* :%set-symbol-plist
           :infinite-error-protect
           :find-caller-of-named-frame
           :find-caller-frame
           :find-interrupted-frame
           :%set-symbol-value :%set-symbol-global-value :%set-symbol-package
           :set-symbol-global-value
           :output-symbol :%coerce-name-to-fun
           :default-structure-print
           :layout :layout-length
           :defstruct-description :undeclare-structure
           :undefine-fun-name :dd-type :classoid-state :instance
           :*type-system-initialized* :find-layout
           :%typep :%%typep :dd-flags :dd-name :classoid-subclasses
           :classoid-all-subclassoids
           :+dd-varylen+
           :classoid-layout :classoid-name :classoid-p :classoid-wrapper
           :note-name-defined
           :%code-code-size :%code-text-size
           :%code-serialno
           :dd-slots :dd-has-raw-slot-p :dd-include
           :slot-access-transform
           :%imagpart :%code-debug-info
           :layout-classoid :layout-invalid
           :layout-flags
           :%instancep :defstruct-slot-description
           :dd-predicate-name
           :classoid-proper-name :%note-type-defined :layout-info
           :layout-dd
           :%set-instance-layout
           :dd-constructors :dd-default-constructor
           :layout-of
           :%realpart
           :structure-classoid :structure-classoid-p
           :get-dsd-index
           :%instance-layout :layout-clos-hash :%instanceoid-layout
           :proclaim-as-fun-name :become-defined-fun-name
           :%numerator :classoid-typep
           :layout-inherits :dd-length
           :set-layout-inherits
           :%code-entry-point
           :%code-fun-offset
           :code-n-entries
           :code-n-named-calls
           :%denominator
           :%other-pointer-p
           :%other-pointer-subtype-p
           :immobile-space-addr-p
           :immobile-space-obj-p

           :standard-classoid :classoid-of
           :make-standard-classoid
           :classoid-cell-classoid
           :classoid-cell-name
           :classoid-cell-pcl-class
           :classoid-cell-typep
           :%clear-classoid
           :find-classoid-cell
           :%random-double-float
           #+long-float :%random-long-float
           :%random-single-float :static-classoid
           :%funcallable-instance-info :random-chunk :big-random-chunk
           :n-random-chunk-bits
           :built-in-classoid-direct-superclasses
           :built-in-classoid-translation :hash-layout-name
           :classoid-pcl-class :funcallable-structure
           :function-with-layout-p
           :%fun-layout :%set-fun-layout
           :register-layout
           :funcallable-instance
           :make-static-classoid
           :%make-symbol
           :%funcallable-instance-fun
           :symbol-hash :hash-as-if-symbol-name
           :symbol-%info :symbol-dbinfo :%info-ref
           :%symbol-function
           :symbol-package-id :%symbol-package

           :extended-sequence :*extended-sequence-type*
           :extended-sequence-p

           :built-in-classoid :condition-classoid-p
           :condition-classoid-slots :make-undefined-classoid
           :find-classoid :classoid :classoid-direct-superclasses
           :make-layout
           :insured-find-classoid :order-layout-inherits
           :std-compute-class-precedence-list
           :+structure-layout-flag+
           :+pcl-object-layout-flag+
           :+condition-layout-flag+
           :+pathname-layout-flag+
           :+stream-layout-flag+
           :+simple-stream-layout-flag+
           :+file-stream-layout-flag+
           :+string-stream-layout-flag+
           :+sequence-layout-flag+
           :+strictly-boxed-flag+
           :+layout-all-tagged+
           :**primitive-object-layouts**

           :*handler-clusters* :*restart-clusters*
           :with-simple-condition-restarts
           :case-failure :ecase-failure :etypecase-failure
           :namestring-parse-error
           :namestring-parse-error-offset
           :no-namestring-error :no-native-namestring-error
           :make-restart :restart-associated-conditions
           :coerce-to-condition

           :allocate-condition

           :condition-slot-value
           :set-condition-slot-value
           :condition-slot-boundp
           :condition-slot-makunbound

           :condition-slot-allocation
           :condition-slot-documentation
           :condition-slot-initargs
           :condition-slot-initform
           :condition-slot-initform-p
           :condition-slot-initfunction
           :condition-slot-name :condition-slot-readers
           :condition-slot-writers

           :redefinition-warning
           :redefinition-with-defun
           :redefinition-with-defmacro
           :redefinition-with-defgeneric
           :redefinition-with-defmethod
           :uninteresting-ordinary-function-redefinition-p
           :uninteresting-generic-function-redefinition-p
           :uninteresting-method-redefinition-p
           :uninteresting-redefinition
           :redefinition-with-deftransform

           :dubious-asterisks-around-variable-name
           :asterisks-around-lexical-variable-name
           :asterisks-around-constant-variable-name
           :&optional-and-&key-in-lambda-list
           :undefined-alien-style-warning
           :lexical-environment-too-complex
           :character-decoding-error-in-comment
           :deprecated-eval-when-situations
           :proclamation-mismatch
           :proclamation-mismatch-name
           :proclamation-mismatch-new
           :proclamation-mismatch-old
           :type-proclamation-mismatch
           :type-proclamation-mismatch-warning
           :ftype-proclamation-mismatch
           :ftype-proclamation-mismatch-warning
           :ftype-proclamation-mismatch-error

           :!cold-init
           :!type-class-cold-init
           :!classes-cold-init
           :!type-cold-init
           :!fixup-type-cold-init
           :!random-cold-init
           :!loader-cold-init
           :!policy-cold-init-or-resanify
           :!late-proclaim-cold-init :!class-finalize

           :float-cold-init-or-reinit
           :gc-reinit
           :time-reinit
           :signal-cold-init-or-reinit
           :stream-cold-init-or-reset

           ;; Cleanups to run before saving a core

           :float-deinit
           :foreign-deinit
           :profile-deinit

           ;; Note: These are out of lexicographical order
           ;; because in CMUCL they were defined as
           ;; internal symbols in package "CL" imported
           ;; into package "C", as opposed to what we're
           ;; doing here, defining them as external symbols
           ;; in a package which is used by both "SB-C" and
           ;; "SB-IMPL". (SBCL's "SB-C" is directly
           ;; analogous to CMUCL's "C"; and for this
           ;; purpose, SBCL's "SB-IMPL" is analogous to CMU
           ;; CL's "CL".) As far as I know there's nothing
           ;; special about them, so they could be merged
           ;; into the same order as everything else in the
           ;; in this package. -- WHN 19990911

           :string>=* :string>* :string=* :string<=*
           :string<* :string/=* :%svset
           :simple-base-string=
           #+sb-unicode :simple-character-string=
           :%sp-string-compare :%sp-string=
           :%setnth
           :%setelt :%setelt-list
           :elt-list
           :%set-row-major-aref :%set-fill-pointer
           :%set-fdefinition :%scharset
           :%rplacd :%rplaca :%put :%charset
           :%with-output-to-string
           :inline-vop
           :wrap-if :cond-dispatch
           :make-defs
           :copy-remove :copy-remove-if :copy-remove-if-not
           :quiet= :quiet<)
  #+sb-simd-pack
  (:export :simd-pack
           :simd-pack-p
           :%make-simd-pack-ub32
           :%make-simd-pack-ub64
           :%make-simd-pack-double
           :%make-simd-pack-single)
  #+sb-simd-pack
  (:export :%simd-pack-tag
           :%simd-pack-low
           :%simd-pack-high)
  #+sb-simd-pack-256
  (:export :%simd-pack-256-tag
           :%simd-pack-256-0 :%simd-pack-256-1
           :%simd-pack-256-2 :%simd-pack-256-3)
  #+sb-simd-pack-512
  (:export :%simd-pack-512-tag
           :%simd-pack-512-mask-value
           :%simd-pack-512-0 :%simd-pack-512-1
           :%simd-pack-512-2 :%simd-pack-512-3
           :%simd-pack-512-4 :%simd-pack-512-5
           :%simd-pack-512-6 :%simd-pack-512-7)
  #+sb-simd-pack
  (:export :simd-pack-single
           :simd-pack-double
           :simd-pack-int
           :simd-pack-type
           :simd-pack-type-tag-mask
           :+simd-pack-element-types+)
  #+sb-simd-pack-256
  (:export :simd-pack-256-single
           :simd-pack-256-double
           :simd-pack-256-int
           :simd-pack-256-type
           :simd-pack-256-type-tag-mask)
  #+sb-simd-pack-512
  (:export :simd-pack-512-single
           :simd-pack-512-double
           :simd-pack-512-int
           :simd-pack-512-type
           :simd-pack-512-type-tag-mask)
  #+long-float
  (:export :long-float-exponent :long-float-exp-bits
           :long-float-high-bits :long-float-low-bits
           :long-float-mid-bits))

(defpackage :sb-sequence
  (:documentation "semi-public: implements something which might eventually
be submitted as a \\CDR")
  (:use)
  (:export :protocol-unimplemented
           :protocol-unimplemented-operation

           :dosequence

           :make-sequence-iterator :make-simple-sequence-iterator

           :iterator-step :iterator-endp :iterator-element
           :iterator-index :iterator-copy

           :with-sequence-iterator :with-sequence-iterator-functions

           :canonize-test :canonize-key

           :emptyp :length :elt
           :make-sequence-like :adjust-sequence

           :map
           :count :count-if :count-if-not
           :find :find-if :find-if-not
           :position :position-if :position-if-not
           :subseq :copy-seq :fill
           :nsubstitute :nsubstitute-if :nsubstitute-if-not
           :substitute :substitute-if :substitute-if-not
           :replace :reverse :nreverse :concatenate :reduce
           :mismatch :search
           :delete :delete-if :delete-if-not
           :remove :remove-if :remove-if-not
           :delete-duplicates :remove-duplicates

           :sort :stable-sort :merge))

;; This package is a grab bag for things which used to be internal
;; symbols in package COMMON-LISP. Lots of these symbols are accessed
;; with explicit SB-IMPL:: prefixes in the code. It would be nice to
;; reduce the use of this practice, so if symbols from here which are
;; accessed that way are found to belong more appropriately in an
;; existing package (e.g. SB-KERNEL or SB-SYS or SB-EXT or SB-FASL),
;; I (WHN 19990223) encourage maintainers to move them there..
(defpackage :sb-impl
  (:documentation "private: a grab bag of implementation details")
  (:intern :find-or-maybe-make-deferred-package :with-loader-package-names
           :*!load-time-values*
           :*!cold-toplevels*)
  (:export :format-microseconds :format-milliseconds ; for ~/fmt/

           :print-type :print-type-specifier
           :print-lambda-list
           ;; protect from tree shaker so we can test this function

           :expand-symbol-case
           ;; symbols used by sb-simple-streams

           :ansi-stream-clear-input
           :ansi-stream-listen
           :ansi-stream-read-byte :ansi-stream-read-char
           :ansi-stream-read-char-no-hang :ansi-stream-read-line
           :ansi-stream-read-sequence :ansi-stream-peek-char
           :ansi-stream-unread-char
           :dispatch-tables :character-macro-hash-table :character-macro-array
           :token-delimiterp :whitespace[2]p :with-read-buffer
           ;; other

           :+internal-features+
           :install-hash-table-lock
           :define-thread-local
           :%makunbound)
  (:use "CL" :sb-alien :sb-bignum :sb-ext
        :sb-gray :sb-int :sb-kernel :sb-sys))

#+sb-eval
(defpackage :sb-eval
  (:documentation "internal: the evaluator implementation used to execute code without compiling it.")
  (:use "CL" :sb-kernel :sb-ext :sb-int)
  (:export :interpreted-function-name
           :interpreted-function-debug-name
           :interpreted-function-lambda-list
           :interpreted-function-debug-lambda-list
           :interpreted-function-declarations
           :interpreted-function-documentation
           :interpreted-function-body
           :interpreted-function-source-location
           :eval-in-environment
           :make-null-environment
           :eval-in-native-environment
           :*eval-level*))

(defpackage :sb-fasl
  (:documentation "private: stuff related to fasload logic (and GENESIS)")
  (:use "CL" :sb-alien :sb-ext :sb-int :sb-kernel :sb-sys)
  (:intern :+fixup-kinds+)
  (:import-from :sb-impl :find-or-maybe-make-deferred-package :with-loader-package-names
                :*!load-time-values*
                :*!cold-toplevels*)
  (:export :*assembler-routines*
           :%asm-routine-table
           :+backend-fasl-file-implementation+
           :compute-features-affecting-fasl-format
           :*fasl-file-type*
           :+fasl-file-version+
           :*fasl-header-string-start-string*
           :+fasl-header-string-stop-char-code+
           :*fop-name-to-opcode*
           :**fop-signatures**
           :get-asm-routine
           :known-layout-fop))

#+sb-dyncount
(defpackage :sb-dyncount
  (:documentation "private: some somewhat-stale code for collecting runtime statistics")
  (:use "CL" :sb-alien-internals :sb-alien :sb-bignum
        :sb-ext :sb-int :sb-kernel :sb-assem :sb-sys)
  (:export :*collect-dynamic-statistics*
           :count-me
           :dyncount-info-counts :dyncount-info-costs
           :ir2-component-dyncount-info
           :dyncount-info :dyncount-info-p))

(defpackage :sb-c
  (:documentation "private: implementation of the compiler")
  ;; (It seems strange to have the compiler USE SB-ALIEN-INTERNALS,
  ;; but the point seems to be to be able to express things like
  ;; SB-C:DEFTRANSFORM SB-ALIEN-INTERNALS:MAKE-LOCAL-ALIEN without
  ;; having to use a bunch of package prefixes, by putting them
  ;; in the SB-C package. Maybe it'd be tidier to define an SB-ALIEN-COMP
  ;; package for this? But it seems like a fairly low priority.)
  ;; (Probably the same considerations also explain why BIGNUM is
  ;;in the USE list.)
  (:use "CL" :sb-alien-internals :sb-alien :sb-assem :sb-bignum
        #+sb-dyncount :sb-dyncount :sb-ext :sb-fasl :sb-int
        :sb-kernel :sb-sys)
  (:import-from :sb-fasl :+fixup-kinds+)
  (:import-from :sb-assem :branch :flushable)
  ;; These are for SB-DEBUG.
  (:intern :sb-c
           :debug-source :debug-source-namestring
           :debug-source-created :debug-source-p
           :debug-source-start-positions :make-debug-source
           :core-debug-source :core-debug-source-p
           :core-debug-source-form)
  ;; These are all for SB-REGALLOC.
  (:intern :sb-c
           :block-info :block-last :block-loop :block-next
           :clear-bit-vector :component-head :component-tail
           :defevent :delete-vop :do-ir2-blocks :do-live-tns
           :emit-load-template :event :find-in
           :finite-sb :finite-sb-always-live
           :finite-sb-wired-map :finite-sb-conflicts
           :finite-sb-current-size :finite-sb-last-block-count
           :finite-sb-last-offset :finite-sb-live-tns
           :finite-sb-size-alignment :finite-sb-size-increment
           :get-operand-info :global-conflicts-block
           :global-conflicts-conflicts :global-conflicts-kind
           :global-conflicts-next-tnwise :global-conflicts-number
           :global-conflicts-next-blockwise :global-conflicts-tn
           :ir2-block :ir2-block-count :ir2-block-global-tns
           :ir2-block-last-vop :ir2-block-live-in
           :ir2-block-local-tn-count :ir2-block-local-tns
           :ir2-block-next :ir2-block-number :ir2-block-prev
           :ir2-block-start-vop :ir2-component
           :ir2-component-global-tn-counter
           :ir2-component-normal-tns :ir2-component-restricted-tns
           :ir2-component-spilled-tns :ir2-component-spilled-vops
           :ir2-component-wired-tns
           :lexenv-lambda :listify-restrictions
           :local-tn-bit-vector :local-tn-count :local-tn-limit
           :local-tn-number :local-tn-vector
           :loop-depth :make-tn :move-operand :node :node-lexenv
           :operand-parse-name :position-in
           :primitive-type-scs :print-tn-guts
           :sb-kind :sb-size
           :sc-locations :make-sc-locations :sc-offset-to-sc-locations
           :sc-locations-count :sc-locations-first :sc-locations-member
           :do-sc-locations
           :sc-alignment :sc-allowed-by-primitive-type
           :sc-alternate-scs :sc-constant-scs :sc-element-size
           :sc-locations :sc-move-funs :sc-reserve-locations
           :sc-save-p :sc-vector
           :set-bit-vector
           :template-name
           :tn-cost :tn-global-conflicts :tn-leaf
           :tn-local :tn-local-conflicts :tn-local-number
           :tn-next :tn-number :tn-primitive-type
           :tn-reads :tn-save-tn :tn-vertex :tn-writes
           :tns-conflict :tns-conflict-global-global
           :tns-conflict-local-global
           :vop :vop-args :vop-info :vop-info-arg-load-scs
           :vop-info-move-args
           :vop-info-result-load-scs :vop-info-save-p
           :vop-node
           :vop-parse-or-lose :vop-parse-temps :vop-prev
           :vop-refs :vop-results :vop-save-set :vop-temps)
  (:export :%alien-funcall
           :%catch-breakup :%continue-unwind :%unwind
           :%listify-rest-args :%more-arg :%more-arg-values
           :%unwind-protect-breakup

           :*backend-byte-order*
           :+backend-internal-errors+ :+backend-page-bytes+
           :*backend-register-save-penalty*
           :*backend-sbs*              ; storage bases

           :*backend-sc-names* :*backend-sc-numbers*
           :*backend-subfeatures*
           :*backend-t-primitive-type*

           :*compilation*
           :*compile-to-memory-space*
           :*lexenv*

           #+x86 :set-fpu-word-for-c
           #+x86 :set-fpu-word-for-lisp
           :align-stack-pointer
           :alien-funcall-saves-fp-and-pc
           :alloc-alien-stack-space :alloc-number-stack-space
           :allocate-code-object :allocate-frame
           :allocate-full-call-frame
           #+tls-based-mv-return
           :allocate-direct-mv-call-frame
           #+tls-based-mv-return
           :call-direct
           #+tls-based-mv-return
           :call-direct-named
           #+tls-based-mv-return
           :mv-call-direct
           #+tls-based-mv-return
           :mv-call-direct-named
           :always-translatable
           :ancestor-frame-ref :ancestor-frame-set
           :any
           :attributes :attributes-intersection :attributes-union
           :attributes=
           :branch
           :call :call-local :call-named :call-variable
           :call-out :call-out-named
           :callee-nfp-tn
           :catch-block :unwind-block
           :closure-init :closure-ref :closure-init-from-fp
           :code-immobile-p
           :compare-and-swap-slot
           :compile-in-lexenv
           :compile-files :compile-form-to-file
           :compile-file-to-tempfile
           :%compiler-defun :compiler-error :fatal-compiler-error
           :compiler-notify
           :compiler-style-warn :compiler-warn
           :component :component-header-length
           :component-info :component-live-tn
           :component-n-jump-table-entries
           :compute-fun :compute-old-nfp :copy-more-arg
           :compute-udiv32-magic
           :compute-fastrem-coefficient
           :covered-file-executed :covered-file-lines :covered-file-locations
           :covered-file-paths
           :current-binding-pointer :current-nfp-tn
           :current-stack-pointer
           :*alien-stack-pointer*
           :current-nsp :set-nsp
           :dealloc-number-stack-space
           :debug-catch-tag
           :def-ir1-translator
           :!def-primitive-type :!def-primitive-type-alias
           :define-source-transform
           :definition-source-location
           :definition-source-location-namestring
           :definition-source-location-toplevel-form-number
           :definition-source-location-form-number
           :definition-source-location-plist
           :define-modular-fun
           :define-move-fun
           :define-move-vop :!define-storage-bases
           :!define-storage-class :define-vop
           :define-cond-sc
           :defknown :defoptimizer
           :deftransform :derive-type
           :dis
           :do-forms-from-info
           :emit-block-header
           :environment-debug-live-tn :environment-live-tn
           :eval-with-compile-in-lexenv
           :fast-symbol-value
           :fast-symbol-global-value
           :fixup-note-kind
           :fixup-note-fixup
           :fixup-note-position
           :flushable :foldable
           :force-tn-to-stack
           :fun-info-derive-type :fun-info-ir2-convert
           :fun-info-ltn-annotate :fun-info-optimizer
           :get-toplevelish-file-info
           :halt
           :if-eq
           :constant-lvar-p
           :constant-tn-p
           :insert-safepoints
           :compiler-macro-application-missed-warning
           :inlining-dependency-failure
           :insert-array-bounds-checks
           :insert-step-conditions
           :instrument-consing
           :ir2-component-constants :ir2-convert
           :ir2-environment-number-stack-p
           :known-call-local :known-return
           :lambda-var-ignorep
           :lambda-with-lexenv :lexenv-find
           :location= :ltn-annotate
           :lvar-value
           :macro-policy-decls
           :make-alias-tn :make-catch-block
           :make-closure :make-constant-tn
           :make-fixup-note
           :make-load-time-constant-tn :make-n-tns :make-normal-tn
           :make-perfect-hash-lambda
           :make-random-tn
           :make-representation-tn :make-restricted-tn
           :make-stack-pointer-tn :make-tn-ref :make-unwind-block
           :make-wired-tn :maybe-compiler-notify
           :inline-syntactic-closure-lambda
           :msan-unpoison
           :movable :move :multiple-call
           :multiple-call-local :multiple-call-named
           :multiple-call-variable
           :%%nip-values
           :nlx-entry :nlx-entry-multiple :nlx-entry-single
           :node-stack-allocate-p
           :non-descriptor-stack :note-environment-start
           :note-this-location :*location-context*
           :make-restart-location
           :optimizer
           :pack-code-fixup-locs
           :parse-eval-when-situations
           :policy
           :primitive-type :primitive-type-of
           :primitive-type-or-lose
           :primitive-type-name
           :primitive-type-indirect-cell-type
           :proclaim-ftype :proclaim-type
           :push-values
           :read-packed-bit-vector
           :read-var-integer :read-var-integerf
           :sap-read-var-integer :sap-read-var-integerf
           :read-var-string
           :reference-tn :reference-tn-list
           :register-inline-constant
           :reset-stack-pointer :restore-dynamic-state
           :return-multiple :save-dynamic-state :storage-base
           :sb-allocated-size :sb-name :sb-or-lose
           :storage-class :sc-case :sc-operand-size
           :sc-is :sc-name :sc-number :sc-sb
           :sc-or-lose :sc-number-or-lose
           :sc+offset :make-sc+offset :sc+offset-offset :sc+offset-scn
           :set-unwind-protect
           :setup-closure-environment
           :source-location
           :specify-save-tn
           :static-call-named :static-multiple-call-named :static-tail-call-named
           :store-coverage-data :store-source-form
           :tail-call :tail-call-named
           :tail-call-variable :template-or-lose
           :tn :tn-offset :tn-p :tn-ref :tn-ref-across :tn-ref-load-tn
           :tn-ref-next :tn-ref-next-ref :tn-ref-p :tn-ref-target
           :tn-ref-tn :tn-ref-type :tn-ref-vop :tn-ref-write-p :tn-sc
           :tn-ref-memory-access
           :tn-kind :tn-value
           :type-check-error :unbind :unbind-n :unbind-to-here
           :unsafe :unsafely-flushable :unwind :uwp-entry
           :unpack-code-fixup-locs
           :verify-arg-count :write-packed-bit-vector
           :write-var-integer :write-var-string :xep-allocate-frame
           :xep-setup-sp
           :label-id :fixup :fixup-flavor :fixup-name :fixup-offset
           :fixup-p :make-fixup
           :def-alloc
           :var-alloc
           :safe-fdefn-fun
           :note-fixup
           :def-casser
           :def-reffer
           :emit-constant
           :emit-nop
           :def-setter
           :fixed-alloc
           :return-single
           :note-next-instruction
           :set-slot
           :location-number
           :*component-being-compiled*
           :block-number
           :ir2-block-block
           :vop-block
           :vop-next :next-vop-is :replace-vops
           :vop-name :vop-codegen-info
           :change-vop-flags :conditional-flags-flags
           :immediate-constant-sc
           :boxed-immediate-sc-p
           :convert-conditional-move-p
           :location-print-name
           :make-call-out-tns
           :standard-arg-location
           :standard-arg-location-sc
           :arg-count-sc
           :closure-sc
           :make-return-pc-passing-location
           :make-old-fp-passing-location
           :make-old-fp-save-location
           :return-pc-passing-offset
           :old-fp-passing-offset
           :make-return-pc-save-location
           :make-arg-count-location
           :make-nfp-tn
           :make-number-stack-pointer-tn
           :make-unknown-values-locations
           :make-nlx-sp-tn
           :make-dynamic-state-tns
           :make-nlx-entry-arg-start-location
           :generate-call-sequence
           :generate-return-sequence
           :with-compiler-error-resignalling
           :xdefun                     ; extended defun for defstruct


           :branch-if :multiway-branch-if-eq
           :jump-table :case-to-jump-table
           ;; for SB-INTROSPECT

           :map-packed-xref-data :map-simple-funs))

#+adaptive-conset
(defpackage :sb-integer-sparse-set
  (:use "CL" :sb-int :sb-ext)
  (:import-from :sb-c :insert-array-bounds-checks)
  (:export :make-int-sset :copy-int-sset
           :do-int-sset-elements :int-sset=
           :int-sset-adjoin :int-sset-delete :int-sset-member
           :int-sset-union :int-sset-intersection :int-sset-difference
           :int-sset-empty :int-sset-count))

(defpackage :sb-regalloc
  (:documentation "private: implementation of the compiler's register allocator")
  (:use "CL" :sb-ext :sb-int :sb-kernel :sb-sys :sb-c)
  (:import-from :sb-c
                :block-info :block-last :block-loop :block-next
                :clear-bit-vector :component-head :component-tail
                :defevent :delete-vop :do-ir2-blocks :do-live-tns
                :emit-load-template :event :find-in
                :finite-sb :finite-sb-always-live
                :finite-sb-wired-map :finite-sb-conflicts
                :finite-sb-current-size :finite-sb-last-block-count
                :finite-sb-last-offset :finite-sb-live-tns
                :finite-sb-size-alignment :finite-sb-size-increment
                :get-operand-info :global-conflicts-block
                :global-conflicts-conflicts :global-conflicts-kind
                :global-conflicts-next-tnwise :global-conflicts-number
                :global-conflicts-next-blockwise :global-conflicts-tn
                :ir2-block :ir2-block-count :ir2-block-global-tns
                :ir2-block-last-vop :ir2-block-live-in
                :ir2-block-local-tn-count :ir2-block-local-tns
                :ir2-block-next :ir2-block-number :ir2-block-prev
                :ir2-block-start-vop :ir2-component
                :ir2-component-global-tn-counter
                :ir2-component-normal-tns :ir2-component-restricted-tns
                :ir2-component-spilled-tns :ir2-component-spilled-vops
                :ir2-component-wired-tns
                :lexenv-lambda :listify-restrictions
                :local-tn-bit-vector :local-tn-count :local-tn-limit
                :local-tn-number :local-tn-vector
                :loop-depth :make-tn :move-operand :node :node-lexenv
                :operand-parse-name :position-in
                :primitive-type-scs :print-tn-guts
                :sb-kind :sb-size
                :sc-locations :make-sc-locations :sc-offset-to-sc-locations
                :sc-locations-count :sc-locations-first :sc-locations-member
                :do-sc-locations
                :sc-alignment :sc-allowed-by-primitive-type
                :sc-alternate-scs :sc-constant-scs :sc-element-size
                :sc-locations :sc-move-funs :sc-reserve-locations
                :sc-save-p :sc-vector
                :set-bit-vector
                :template-name
                :tn-cost :tn-global-conflicts :tn-leaf
                :tn-local :tn-local-conflicts :tn-local-number
                :tn-next :tn-number :tn-primitive-type
                :tn-reads :tn-save-tn :tn-vertex :tn-writes
                :tns-conflict :tns-conflict-global-global
                :tns-conflict-local-global
                :vop :vop-args :vop-info :vop-info-arg-load-scs
                :vop-info-move-args
                :vop-info-result-load-scs :vop-info-save-p
                :vop-node
                :vop-parse-or-lose :vop-parse-temps :vop-prev
                :vop-refs :vop-results :vop-save-set :vop-temps)
  (:export :pack :target-if-desirable :*register-allocation-method*
           :*pack-iterations*
           :*pack-assign-costs* :*pack-optimize-saves*
           :*tn-write-cost* :*tn-loop-depth-multiplier*))

(defpackage :sb-vm
  (:documentation
   "internal: the default place to hide information about the hardware and data
structure representations")
  (:use "CL" :sb-alien :sb-alien-internals :sb-assem :sb-c
        :sb-ext :sb-int :sb-kernel :sb-sys :sb-unix)
  (:import-from :sb-c :vop-args :vop-results)
  (:import-from :sb-fasl :+fixup-kinds+)
  (:export :*primitive-objects*
           :+highest-normal-generation+
           :+pseudo-static-generation+
           :+array-fill-pointer-p+
           :+vector-shareable+
           :+vector-shareable-nonstd+
           :%compiler-barrier :%data-dependency-barrier
           :%memory-barrier :%read-barrier :%write-barrier
           :after-breakpoint-trap
           #+(and gencgc sparc) :allocation-trap
           :any-reg-sc-number :array-data-slot :array-dimensions-offset
           :array-displaced-p-slot :array-displacement-slot
           :array-displaced-from-slot
           :array-elements-slot
           :array-fill-pointer-slot
           :array-rank-position :array-flags-position
           :array-flags-data-position
           :character-reg-sc-number
           :character-stack-sc-number :character-widetag
           :bignum-digits-offset :bignum-widetag :binding-size
           :binding-symbol-slot :binding-value-slot :breakpoint-trap
           :n-byte-bits
           :catch-block-code-slot
           :catch-block-cfp-slot :catch-block-uwp-slot
           :catch-block-entry-pc-slot :catch-block-previous-catch-slot
           :catch-block-sc-number :catch-block-size
           :catch-block-tag-slot :cerror-trap
           :closure-fun-slot
           :closure-widetag
           :closure-info-offset
           :code-boxed-size-slot
           :code-constants-offset :code-slots-per-simple-fun
           :code-fixups-slot :code-linkage-elts-slot
           :code-debug-info-slot
           :code-header-size-shift
           :code-header-widetag :complex-array-widetag
           :complex-bit-vector-widetag :complex-double-float-filler-slot
           :complex-double-float-imag-slot :complex-double-float-real-slot
           :complex-double-float-size :complex-double-float-widetag
           :complex-double-reg-sc-number :complex-double-stack-sc-number
           :complex-imag-slot :complex-real-slot
           #+long-float :complex-long-float-imag-slot
           #+long-float :complex-long-float-real-slot
           #+long-float :complex-long-float-size
           #+long-float :complex-long-float-widetag
           #+long-float :complex-long-reg-sc-number
           #+long-float :complex-long-stack-sc-number
           #-64-bit :complex-single-float-imag-slot
           #-64-bit :complex-single-float-real-slot
           #+64-bit :complex-single-float-data-slot
           :complex-single-float-size :complex-single-float-widetag
           :complex-single-reg-sc-number :complex-single-stack-sc-number
           :complex-size :complex-base-string-widetag
           #+sb-unicode :complex-character-string-widetag
           :complex-rational-widetag
           :complex-vector-widetag :cons-car-slot :cons-cdr-slot
           :cons-size :constant-sc-number
           :context-floating-point-modes :context-float-register
           :context-pc :context-register :boxed-context-register
           :control-stack-sc-number
           :copy-number-to-heap
           #+sb-safepoint :csp-safepoint-trap
           :*current-catch-block*
           :current-float-trap
           :descriptor-reg-sc-number
           :do-referenced-object
           :double-float-bias
           :double-float-digits :double-float-exponent-byte
           :double-float-hi-exponent-byte :double-float-hi-significand-byte
           :double-float-hidden-bit
           :double-float-normal-exponent-max
           :double-float-normal-exponent-min :double-float-significand-byte
           :double-float-size
           :double-float-widetag :double-float-value-slot
           :double-reg-sc-number
           :double-stack-sc-number
           :dsd-index-shift
           :dsd-raw-type-mask
           :emit-long-nop :error-trap :even-fixnum-lowtag
           :fdefn-fun-slot :fdefn-name-slot :fdefn-raw-addr-slot
           :fdefn-size :fdefn-widetag
           :filler-widetag
           :fixnumize
           :fixnum-tag-mask
           :fixup-code-object :float-denormal-trap-bit
           :float-divide-by-zero-trap-bit
           :float-invalid-trap-bit
           :float-overflow-trap-bit :float-sign-shift
           :float-underflow-trap-bit :floating-point-modes
           :float-sticky-bits
           :float-traps-byte
           :fp-constant-sc-number
           :funcallable-instance-trampoline-slot
           :funcallable-instance-widetag
           :funcallable-instance-info-offset
           :simple-fun-arglist-slot :simple-fun-insts-offset
           :fun-end-breakpoint-trap
           :simple-fun-widetag
           :simple-fun-name-slot
           :simple-fun-entry-sap
           :fun-pointer-lowtag
           :function-layout
           :simple-fun-info-slot
           :simple-fun-self-slot
           :simple-fun-source-slot
           :gencgc-card-bytes
           :gencgc-page-bytes
           :gencgc-alloc-granularity
           #+(or arm64 ppc ppc64 sparc riscv loongarch64) :pseudo-atomic-interrupted-flag
           #+(or arm64 ppc ppc64 sparc riscv loongarch64) :pseudo-atomic-flag
           #+sb-safepoint :global-safepoint-trap
           :halt-trap :ignore-me-sc-number
           :immediate-sc-number
           :canonicalize-inline-constant
           :inline-constant-value
           :sort-inline-constants
           :emit-inline-constant
           :hexdump
           :instance-data-start
           :instance-widetag :instance-pointer-lowtag
           :instance-slots-offset :instance-usage
           :internal-error-args
           :is-lisp-pointer
           :large-object-size
           :ldb-monitor
           :list-allocated-objects :list-pointer-lowtag
           ;; FIXME: Possibly these other parameters (see
           ;; compiler/{x86,sparc}/parms.lisp) should be defined
           ;; conditionally on #+LONG-FLOAT)

           :long-float-bias :long-float-digits :long-float-exponent-byte
           :long-float-hidden-bit :long-float-normal-exponent-max
           :long-float-normal-exponent-min :long-float-significand-byte
           #+long-float :long-float-size
           :long-float-trapping-nan-bit
           #+long-float :long-float-widetag
           #+long-float :long-float-value-slot
           #+long-float :long-reg-sc-number
           #+long-float :long-stack-sc-number
           :lowtag-limit :lowtag-mask
           :lra-save-offset
           :map-allocated-objects
           :map-code-objects
           :max-interrupts
           #+c-stack-is-control-stack :memory-fault-emulation-trap
           :uninitialized-load-trap
           :memory-usage
           :n-lowtag-bits
           :n-fixnum-tag-bits
           :n-fixnum-bits
           :n-linkage-index-bits
           :n-positive-fixnum-bits
           :nil-value
           :nfp-save-offset
           :non-descriptor-reg-sc-number
           :null-sc-number
           :ocfp-save-offset
           :odd-fixnum-lowtag
           :other-immediate-0-lowtag
           :other-immediate-1-lowtag
           :other-immediate-2-lowtag
           :other-immediate-3-lowtag
           :other-pointer-lowtag
           :pad0-lowtag :pad1-lowtag :pad2-lowtag
           :pad3-lowtag :pad4-lowtag :pad5-lowtag
           :pad-data-block :pending-interrupt-trap
           :primitive-object :primitive-object-widetag
           :primitive-object-lowtag :primitive-object-name
           :primitive-object-p
           :primitive-object-length :primitive-object-slots
           :primitive-object-variable-length-p
           :print-allocated-objects
           :ratio-denominator-slot :ratio-numerator-slot
           :ratio-size :ratio-widetag
           :*read-only-space-free-pointer*
           :return-pc-return-point-offset :return-pc-save-offset
           :saetp-ctype :saetp-initial-element-default
           :saetp-n-bits :saetp-typecode :saetp-primitive-type-name
           :saetp-n-pad-elements :saetp-n-bits-shift
           :saetp-specifier
           :saetp-complex-typecode
           :saetp-fixnum-p
           :valid-bit-bash-saetp-p
           :*specialized-array-element-type-properties*
           :sanctify-for-execution
           :sap-pointer-slot :sap-reg-sc-number :sap-size
           :sap-stack-sc-number :sap-widetag
           :sc-number-limit :sc-number-bits ; SC-NUMBER in package "SB-C"

           :sc-offset-limit :sc-offset-bits :sc-offset
           :finite-sc-offset-limit :finite-sc-offset-bits :finite-sc-offset
           :finite-sc-offset-map
           :short-header-max-words
           :sigfpe-handler :signed-reg-sc-number :signed-stack-sc-number
           :signed-word
           :simple-array-complex-double-float-widetag
           #+long-float :simple-array-complex-long-float-widetag
           :simple-array-complex-single-float-widetag
           :simple-array-double-float-widetag
           #+long-float :simple-array-long-float-widetag
           :simple-array-nil-widetag
           :simple-array-single-float-widetag
           :simple-array-widetag
           :simple-array-unsigned-byte-15-widetag
           :simple-array-unsigned-byte-16-widetag
           :simple-array-unsigned-byte-2-widetag
           :simple-array-unsigned-fixnum-widetag
           :simple-array-unsigned-byte-31-widetag
           :simple-array-unsigned-byte-32-widetag
           :simple-array-unsigned-byte-63-widetag
           :simple-array-unsigned-byte-64-widetag
           :simple-array-unsigned-byte-4-widetag
           :simple-array-unsigned-byte-7-widetag
           :simple-array-unsigned-byte-8-widetag
           :simple-array-signed-byte-16-widetag
           :simple-array-fixnum-widetag
           :simple-array-signed-byte-32-widetag
           :simple-array-signed-byte-64-widetag
           :simple-array-signed-byte-8-widetag
           :simple-bit-vector-widetag
           :simple-base-string-widetag
           #+sb-unicode :simple-character-string-widetag
           :simple-vector-widetag :single-float-bias
           :single-float-digits :single-float-exponent-byte
           :single-float-hidden-bit :single-float-normal-exponent-max
           :single-float-normal-exponent-min :single-float-significand-byte
           :single-float-size
           :single-float-widetag
           #-64-bit :single-float-value-slot
           :single-reg-sc-number :single-stack-sc-number
           :single-step-around-trap
           :single-step-before-trap
           :single-step-breakpoint-trap
           :invalid-arg-count-trap
           :single-value-return-byte-offset
           :slot-name :slot-offset
           :slot-special
           :+static-fdefns+ :static-fun-offset
           :%space-bounds :space-bytes
           :stable-hash-required-flag
           :hash-slot-present-flag
           :static-symbol-offset :static-symbol-p
           :+static-symbols+
           :symbol-hash-slot :symbol-widetag :symbol-name-slot
           :symbol-package-id-slot :symbol-info-slot :symbol-fdefn-slot
           :symbol-size :symbol-value-slot :symbol-tls-index-slot
           :symbol-from-tls-index
           :*binding-stack-start*
           :*control-stack-start* :*control-stack-end*
           :control-stack-pointer-valid-p
           :dynamic-space-start
           :page-table
           :find-page-index
           :next-free-page
           :read-only-space-start :read-only-space-end
           :static-space-start :static-space-size :*static-space-free-pointer*
           :static-code-space-start :static-code-space-end :*static-code-space-free-pointer*
           :alien-linkage-space-start
           :alien-linkage-space-size
           :alien-linkage-table-entry-size
           #+sb-safepoint :gc-safepoint-trap-offset
           :thread-state-word-slot
           :thread-sprof-data-slot
           :tls-size :n-widetag-bits :widetag-mask
           :instance-length-shift
           :instance-length-mask
           :unbound-marker-widetag
           :undefined-function-trap
           :no-tls-value-marker
           :unsigned-reg-sc-number :unsigned-stack-sc-number
           :unwind-block-code-slot :unwind-block-cfp-slot
           :unwind-block-uwp-slot :unwind-block-entry-pc-slot
           :unwind-block-size :value-cell-widetag :value-cell-size
           :value-cell-value-slot :vector-data-offset :vector-length-slot
           :+vector-alloc-mixed-region-bit+
           :vector-weak-flag
           :vector-weak-visited-flag
           :vector-hashing-flag
           :vector-addr-hashing-flag
           #+(and win32 x86-64) :win64-seh-data-addr
           :weak-pointer-next-slot
           :weak-pointer-size :weak-pointer-widetag
           :weak-pointer-value-slot
           :n-word-bits :n-word-bytes :n-machine-word-bits :n-machine-word-bytes
           :with-pseudo-atomic-foreign-calls
           :with-arena :without-arena :find-containing-arena
           :thread-current-arena
           :word :word-reg-sc-number :word-shift
           #+win32 :context-restore-trap
           :zero-sc-number)
  (:export :text-space-start :*text-space-free-pointer*)
  #+permgen
  (:export :*permgen-space-free-pointer* :permgen-space-start :permgen-space-size)
  #+immobile-space
  (:export
   :immobile-card-bytes
   :fixedobj-space-start
   :fixedobj-space-size
   :text-space-size
   :*fixedobj-space-free-pointer*)
  #+sb-simd-pack
  (:export
   :simd-pack-tag-slot
   :simd-pack-hi-value-slot
   :simd-pack-lo-value-slot
   :simd-pack-size
   :simd-pack-widetag)
  #+sb-simd-pack-256
  (:export
   :simd-pack-256-tag-slot
   :simd-pack-256-p0-slot
   :simd-pack-256-p1-slot
   :simd-pack-256-p2-slot
   :simd-pack-256-p3-slot
   :simd-pack-256-size
   :simd-pack-256-widetag)
  #+sb-simd-pack-512
  (:export
   :simd-pack-512-tag-slot
   :simd-pack-512-p0-slot
   :simd-pack-512-p1-slot
   :simd-pack-512-p2-slot
   :simd-pack-512-p3-slot
   :simd-pack-512-p4-slot
   :simd-pack-512-p5-slot
   :simd-pack-512-p6-slot
   :simd-pack-512-p7-slot
   :simd-pack-512-size
   :simd-pack-512-widetag
   :simd-pack-512-mask-widetag
   :simd-pack-512-mask-size
   :simd-pack-512-mask-value-slot))

(defpackage :sb-disassem
  (:documentation "private: stuff related to the implementation of the disassembler")
  (:use "CL" :sb-ext :sb-int :sb-sys :sb-kernel)
  (:export :*disassem-note-column* :*disassem-opcode-column-width*
           :*disassem-location-column-width*
           :align ;;  prevent it from being removed, older Slime versions are using it

           :arg-value :disassem-state
           :disassemble-code-component
           :disassemble-fun :disassemble-memory
           :disassemble-instruction
           :disassemble-segment :disassemble-segments
           :dstate-byte-order
           :dstate-getprop
           :dstate-setprop
           :dstate-segment-sap
           :dstate-operands
           :find-inst
           :get-code-segments :get-fun-segments
           :get-inst-space :handle-break-args
           :label-segments
           :maybe-note-assembler-routine
           :maybe-note-associated-storage-ref
           :maybe-note-nil-indexed-object
           :maybe-note-nil-indexed-symbol-slot-ref
           :maybe-note-single-storage-ref
           :maybe-note-static-symbol
           :note
           :note-code-constant
           :operand
           :prin1-quoted-short
           :prin1-short :print-bytes
           :print-current-address :print-inst
           :print-notes-and-newline
           :sap-ref-int
           :seg-code :seg-length :segment
           :sign-extend
           :make-dstate
           :define-arg-type
           :read-signed-suffix
           :make-memory-segment
           :make-segment :seg-virtual-location
           :dchunk :dchunk-zero :*default-dstate-hooks*
           :make-code-segment :make-offs-hook
           :dstate-segment :dstate-cur-offs
           :princ16 :instruction :define-instruction-format
           :dstate-next-offs
           :seg-sap-maker :disassemble-assem-segment
           :read-suffix
           :map-segment-instructions
           :set-location-printing-range :make-vector-segment
           :dstate-cur-addr :dstate-next-addr
           :snarf-error-junk))

(defpackage :sb-debug
  (:documentation
   "sorta public: Eventually this should become the debugger interface, with
basic stuff like BACKTRACE and ARG. For now, the actual supported
interface is still mixed indiscriminately with low-level internal
implementation stuff like SB-DEBUG:*STACK-TOP-HINT* and unsupported
stuff like SB-DEBUG::*TRACED-FUNS*.")
  (:use "CL" :sb-ext :sb-int :sb-sys :sb-kernel)
  (:export :*backtrace-frame-count*
           :*debug-beginner-help-p*
           :*debug-condition*
           :*debug-readtable* :*debug-help-string*
           :*debug-print-variable-alist*
           :*flush-debug-errors* :*in-the-debugger*
           :*method-frame-style*
           :*trace-indentation-step* :*max-trace-indentation*
           :arg
           :internal-debug :var
           :*stack-top-hint*
           :*trace-encapsulate-default*
           :*trace-report-default*
           :frame-has-debug-tag-p
           :unwind-to-frame-and-call
           ;; Deprecated

           :backtrace :backtrace-as-list
           ;; Replaced by

           :map-backtrace :print-backtrace :list-backtrace))

(defpackage :sb-di
  (:documentation "private: primitives used to write debuggers")
  (:use "CL" :sb-ext :sb-int :sb-kernel :sb-sys :sb-vm)
  (:import-from :sb-c
                :debug-source :debug-source-namestring
                :debug-source-created :debug-source-p
                :debug-source-start-positions :make-debug-source
                :core-debug-source :core-debug-source-p
                :core-debug-source-form)
  (:export :activate-breakpoint
           :ambiguous-debug-vars :ambiguous-var-name :breakpoint
           :breakpoint-active-p :breakpoint-hook-fun :breakpoint-info
           :breakpoint-kind :breakpoint-p :breakpoint-what :code-location
           :code-location-debug-block :code-location-debug-fun
           :code-location-debug-source :code-location-form-number
           :code-location-p :code-location-toplevel-form-offset
           :code-location-context
           :code-location-unknown-p :code-location= :deactivate-breakpoint
           :debug-block :debug-block-elsewhere-p :debug-block-p
           :debug-block-successors :debug-condition :debug-error
           :debug-fun :debug-fun-fun :debug-fun-kind
           :debug-fun-lambda-list :debug-fun-more-args
           :debug-fun-name :debug-fun-closure-name
           :debug-fun-p :debug-fun-start-location
           :debug-fun-symbol-vars  :debug-source
           :debug-source-created :debug-source-namestring
           :debug-source-p :debug-source-start-positions
           :debug-var :debug-var-id :debug-var-info-available
           :debug-var-name :debug-var-p :debug-var-package
           :debug-var-symbol
           :debug-var-validity :debug-var-value
           :delete-breakpoint
           :do-debug-block-locations :do-debug-fun-blocks
           :do-debug-fun-vars
           :error-context
           :form-number-translations
           :frame :frame-catches :frame-code-location
           :frame-debug-fun :frame-down
           :frame-fun-mismatch :frame-number :frame-p :frame-up
           :get-toplevel-form
           :replace-frame-catch-tag
           :fun-debug-fun :fun-end-cookie-valid-p
           :invalid-control-stack-pointer :invalid-value
           :lambda-list-unavailable :make-breakpoint :no-debug-blocks
           :no-debug-fun-returns :preprocess-for-eval
           :eval-in-frame :return-from-frame :source-path-context
           :top-frame :unhandled-debug-condition
           :unknown-debug-var
           :code-location-kind :flush-frames-above))

(defpackage :sb-pretty
  (:documentation "private: implementation of pretty-printing")
  (:use "CL" :sb-ext :sb-int :sb-kernel)
  (:export :note-significant-space
           :output-pretty-object
           :pretty-stream :pretty-stream-p
           :pprint-dispatch-table
           :*pprint-quote-with-syntactic-sugar*
           :!pprint-cold-init))

#+(and x86-64 sb-thread)
(defpackage :sb-aprof
  (:documentation "public: the interface to the deterministic consing profiler")
  (:use "CL" :sb-ext :sb-int :sb-kernel :sb-alien :sb-sys))

(defpackage :sb-profile
  (:documentation "public: the interface to the profiler")
  (:use "CL" :sb-ext :sb-int :sb-kernel)
  (:export :profile :report :reset :unprofile))

(defpackage #.(backend-asm-package-name)
  (:documentation "private: backend-specific assembler mnemonics")
  (:use "CL" :sb-assem :sb-disassem
        :sb-int :sb-ext :sb-kernel :sb-vm
        :sb-sys :sb-c)
  (:shadow :segment :make-segment))

(defpackage :sb-thread
  (:documentation "public (but low-level): native thread support")
  (:use "CL" :sb-alien :sb-int :sb-sys :sb-kernel)
  (:export :%dispose-thread-structs
           :*current-thread*
           :current-thread-sap
           :destroy-thread
           :interrupt-thread
           :interrupt-thread-error
           :interrupt-thread-error-thread
           :*interrupt-handler*
           :return-from-thread
           :abort-thread
           :main-thread-p
           :main-thread
           :join-thread
           :join-thread-error
           :join-thread-error-thread
           :join-thread-problem
           :list-all-threads
           :make-thread
           :symbol-value-in-thread
           :symbol-value-in-thread-error
           :terminate-thread
           :thread
           :thread-deadlock
           :thread-deadlock-cycle
           :thread-error
           :thread-error-thread
           :thread-alive-p
           ;; Can we delete this export? The original change is sketchy. It claimed that "the
           ;; thread will be started and stopped by the runtime ... as needed" but it exposed
           ;; :EPHEMERAL as an argument to MAKE-THREAD, meaning that users could specify it.
           ;; Lacking a notification, how would users know to stop such a thread for S-L-A-D?
           :thread-ephemeral-p
           :thread-name
           :thread-os-tid
           :thread-yield
           :foreign-thread
           ;; Memory barrier

           :barrier
           ;; Mutexes

           :get-mutex
           :grab-mutex
           :holding-mutex-p
           :make-mutex
           :mutex
           :mutex-name
           :mutex-owner
           :mutex-value
           :release-mutex
           :with-mutex
           :with-recursive-lock
           ;; Condition variables

           :condition-broadcast
           :condition-notify
           :condition-wait
           :make-waitqueue
           :waitqueue
           :waitqueue-name
           ;; Sessions

           :make-listener-thread
           :get-foreground
           :release-foreground
           :with-new-session
           ;; Semaphores

           :make-semaphore
           :semaphore
           :semaphore-name
           :semaphore-count
           :signal-semaphore
           :try-semaphore
           :wait-on-semaphore
           ;; Semaphore notification objects

           :clear-semaphore-notification
           :make-semaphore-notification
           :semaphore-notification
           :semaphore-notification-status))

(defpackage :sb-walker
  (:documentation "internal: a code walker used by PCL")
  (:use "CL" :sb-int :sb-ext)
  (:shadow :recons)
  (:export :define-walker-template
           :macroexpand-all
           :walk-form
           :*walk-form-expand-macros-p*
           :var-lexical-p :var-special-p
           :var-globally-special-p
           :var-declaration))

(defpackage :sb-unicode
  (:documentation "public: algorithms for Unicode data")
  (:use "CL" :sb-int)
  (:export :normalize-string :normalized-p))

(defpackage :sb-mop
  (:documentation
   "public: the MetaObject Protocol interface, as defined by
The Art of the Metaobject Protocol, by Kiczales, des Rivieres and Bobrow:
ISBN 0-262-61074-4, with exceptions as noted in the User Manual.")
  (:use "CL")
  (:import-from "CL"
                :add-method
                :allocate-instance
                :class-name :compute-applicable-methods
                :ensure-generic-function :make-instance
                :method-qualifiers :remove-method
                :built-in-class :class
                :function :generic-function
                :method :method-combination
                :standard-class :standard-generic-function
                :standard-method :standard-object :t)
  (:export :add-dependent
           :add-direct-method
           :add-direct-subclass
           :add-method
           :allocate-instance
           :built-in-class
           :class
           :class-default-initargs
           :class-direct-default-initargs
           :class-direct-slots
           :class-direct-subclasses
           :class-direct-superclasses
           :class-finalized-p
           :class-name
           :class-precedence-list
           :class-prototype
           :class-slots
           :compute-applicable-methods
           :compute-applicable-methods-using-classes
           :compute-class-precedence-list
           :compute-default-initargs
           :compute-discriminating-function
           :compute-effective-method
           :compute-effective-slot-definition
           :compute-slots
           :direct-slot-definition
           :direct-slot-definition-class
           :effective-slot-definition
           :effective-slot-definition-class
           :ensure-class
           :ensure-class-using-class
           :ensure-generic-function
           :ensure-generic-function-using-class
           :eql-specializer
           :eql-specializer-object
           :extract-lambda-list
           :extract-specializer-names
           :finalize-inheritance
           :find-method-combination
           :forward-referenced-class
           :funcallable-standard-class
           :funcallable-standard-instance-access
           :funcallable-standard-object
           :function
           :generic-function-argument-precedence-order
           :generic-function
           :generic-function-declarations
           :generic-function-lambda-list
           :generic-function-method-class
           :generic-function-method-combination
           :generic-function-methods
           :generic-function-name
           :intern-eql-specializer
           :make-instance
           :make-method-lambda
           :map-dependents
           :metaobject
           :method
           :method-combination
           :method-function
           :method-generic-function
           :method-lambda-list
           :method-qualifiers
           :method-specializers
           :accessor-method-slot-definition
           :reader-method-class
           :remove-dependent
           :remove-direct-method
           :remove-direct-subclass
           :remove-method
           :set-funcallable-instance-function
           :slot-boundp-using-class
           :slot-definition
           :slot-definition-allocation
           :slot-definition-initargs
           :slot-definition-initform
           :slot-definition-initfunction
           :slot-definition-location
           :slot-definition-name
           :slot-definition-readers
           :slot-definition-writers
           :slot-definition-type
           :slot-makunbound-using-class
           :slot-value-using-class
           :specializer
           :specializer-direct-generic-functions
           :specializer-direct-methods
           :standard-accessor-method
           :standard-class
           :standard-direct-slot-definition
           :standard-effective-slot-definition
           :standard-generic-function
           :standard-instance-access
           :standard-method
           :standard-object
           :standard-reader-method
           :standard-slot-definition
           :standard-writer-method
           :t
           :update-dependent
           :validate-superclass
           :writer-method-class))

(defpackage :sb-pcl
  (:documentation
   "semi-public: This package includes useful meta-object protocol
extensions, but even they are not guaranteed to be present in later
versions of SBCL, and the other stuff in here is definitely not
guaranteed to be present in later versions of SBCL.  Use of this
package is deprecated in favour of SB-MOP.")
  (:use "CL" :sb-mop :sb-int :sb-ext :sb-walker :sb-kernel)
  ;; experimental SBCL-only (for now) symbols
  (:export :system-class

           :make-method-lambda-using-specializers
           :make-method-specializers-form

           :specializer-type-specifier
           :make-specializer-form-using-class
           :parse-specializer-using-class
           :unparse-specializer-using-class

           :+slot-unbound+

           :ensure-class-finalized

           :illegal-class-name-error
           :class-not-found-error
           :specializer-name-syntax-error

           :no-primary-method))

(defpackage :sb-loop
  (:documentation "private: implementation details of LOOP")
  (:use "CL" :sb-int :sb-kernel))

(defpackage :sb-format
  (:documentation "private: implementation of FORMAT and friends")
  (:use "CL" :sb-ext :sb-int :sb-kernel)
  (:export :%compiler-walk-format-string :format-error :tokens))

(defpackage :sb-brothertree
  (:use "CL" :sb-ext :sb-int)
  (:documentation "internal: 1-2-Brother tree")
  (:shadow :delete)
  (:export :insert :delete :find<= :find>= :find=))

(defpackage :sb-lockless
  (:documentation "internal: lockfree lists")
  (:use "CL" :sb-int :sb-ext :sb-sys :sb-kernel)
  (:export :+tail+ :%node-next :get-next
           :make-so-set/string :make-so-set/fixnum :make-so-set/addr
           :make-so-map/string :make-so-map/fixnum :make-so-map/addr
           :multiplicative-hash
           :%so-eq-set-phase1-insert :%so-eq-set-phase2-insert
           :so-insert :so-delete :so-find
           :c-so-find/addr
           :so-key :so-data :so-maplist)
  (:shadow :endp))

#+sb-fasteval
(defpackage :sb-interpreter
  (:documentation "internal: a new EVAL implementation with semantic preprocessing.")
  (:use "CL" :sb-kernel :sb-ext :sb-int)
  (:import-from :sb-c
                :parse-eval-when-situations
                :*lexenv*)
  (:import-from :sb-alien :%heap-alien :alien-value)
  (:import-from :sb-kernel :%%typep)
  (:export :basic-env
           :env-policy
           :eval-in-environment
           :find-lexical-fun
           :find-lexical-var
           :fun-lambda-expression
           :fun-lambda-list
           :fun-proto-fn
           :fun-source-location
           :%fun-ftype
           :lexenv-from-env
           :list-locals
           :proto-fn-docstring
           :proto-fn-name
           :proto-fn-pretty-arglist
           :type-check))
