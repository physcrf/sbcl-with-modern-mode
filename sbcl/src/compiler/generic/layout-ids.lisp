;;; This is a semi-machine-generated file

;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; This software is derived from the CMUCL system, which was
;;;; written at Carnegie Mellon University and released into the
;;;; public domain. The software is in the public domain and is
;;;; provided with absolutely no warranty. See the COPYING and CREDITS
;;;; files for more information.

(in-package "SB-KERNEL")

;;; These are the most commonly occurring structure-object subtypes sorted in
;;; in descending dynamic frequency of occurrence of the typep test of the type.
;;; The list was obtained from a regression run containing a modified
;;; 'structure-is-a' vop which counts executions in the manner of :SB-DYNCOUNT.
;;; Presumably this correlates well with the number of "static" insertions of
;;; each type test also. So it can decrease code size and increase instruction
;;; decode throughput since these all get IDs that encode as imm8 for x86.

;;; [Some manual editing here was necessary due to not having all the packages
;;; in all build configurations.]
;;; Also note that some types are here to force consistent assignment of
;;; a layout ID between both genesis passes. In particular, without HASHSET
;;; we'd get the rarely-seen header diff failure:
;;;   //testing for consistency of first and second GENESIS passes
;;;   diff -r src/runtime/genesis/instance.h output/genesis-2/instance.h
;;;   62,63c62,63
;;;   < #define HASHSET_LAYOUT_ID 135
;;;   < #define HASHSET_STORAGE_LAYOUT_ID 136
;;;   ---
;;;   > #define HASHSET_LAYOUT_ID 283
;;;   > #define HASHSET_STORAGE_LAYOUT_ID 284
;;;
(defglobal *popular-structure-types* (mapcar 'list '(
sb-kernel:ctype
hash-table
package
sb-impl::robinhood-hashset
sb-impl::robinhood-hashset-storage
sb-impl::general-hash-table
sb-lockless::linked-list
sb-lockless::finalizer-node
sb-c::node
sb-c::global-conflicts
sb-c::global-var
sb-c::functional
sb-c::leaf
sb-kernel:ansi-stream
sb-c::ir2-block
sb-c::valued-node
random-state
cast
sb-kernel::type-context
sb-kernel:values-type
sb-sys:fd-stream
sb-c::basic-combination
sb-int:sset-element
sb-c:tn-ref
sb-kernel:args-type
sb-c::vop
sb-c:storage-base
sb-c:storage-class
sb-kernel:lexenv
sb-assem::annotation
sb-kernel:intersection-type
sb-c:primitive-type
#+sb-fasteval sb-interpreter:basic-env
sb-kernel:numeric-type
sb-kernel:classoid
sb-kernel:union-type
sb-c::constraint
sb-c::template
sb-assem:label
sb-c::ir2-component
sb-c::vop-info
sb-c::ir2-lvar
sb-impl::info-hashtable
sb-int:form-tracking-stream
sb-pretty:pretty-stream
sb-c::conset
sb-kernel:array-type
sb-kernel:compound-type
sb-kernel:negation-type
sb-regalloc::vertex
sb-thread:thread
sb-thread::avlnode
sb-c::abstract-lexenv
sb-kernel:unknown-type
sb-kernel:cons-type
sb-c::ir2-environment
sb-c::basic-var
sb-kernel:fun-designator-type
sb-pretty::queued-op
sb-kernel:member-type
sb-c::fun-info
sb-c::compiled-debug-fun
sb-c::location-info
sb-c::transform
sb-pretty::section-start
sb-kernel:named-type
sb-c::core-object
sb-c::equality-constraint
sb-c::entry-info
sb-di::compiled-code-location
sb-c::return-info
sb-c::source-info
sb-kernel:host
two-way-stream
sb-alien-internals:alien-type
sb-di:frame
sb-c::compiled-debug-info
sb-di::compiled-debug-fun
sb-c::fun-type-annotation
sb-c::cloop
sb-di:debug-fun
sb-c::compiled-debug-fun-optional
sb-c::compiled-debug-fun-more
sb-c::compiled-debug-fun-external
sb-alien::alien-type-class
sb-pcl::cache
sb-kernel::condition-slot
sb-pcl::class-precedence-description
sb-kernel:fun-type
sb-c::file-info
sb-kernel:character-set-type
sb-impl::pattern
sb-c::lvar-annotation
sb-di::compiled-debug-block
sb-c::arg-info
sb-c::compiled-debug-fun-toplevel
sb-c::compiled-debug-fun-cleanup
sb-di::compiled-frame
sb-disassem:segment
sb-alien-internals:alien-pointer-type
sb-c::debug-source
sb-c::debug-info
sb-alien-internals:alien-record-type
sb-c::lvar-proper-sequence-annotation
sb-di:code-location
sb-kernel:structure-classoid
sb-c::lvar-function-designator-annotation
sb-c::lvar-modified-annotation
sb-di::bogus-debug-fun
#+sb-simd-pack sb-kernel:simd-pack-type
#+sb-simd-pack-256 sb-kernel:simd-pack-256-type
#+sb-simd-pack-512 sb-kernel:simd-pack-512-type
#+sb-fasteval sb-interpreter::sexpr
sb-c::modular-class
sb-di:debug-block
sb-c::lvar-hook
sb-kernel:hairy-type
#+sb-fasteval sb-interpreter::frame
sb-c::local-call-context
sb-c::ir2-nlx-info
sb-c::lvar-function-annotation
sb-c::core-debug-source
sb-regalloc::interference-graph
sb-c::restart-location
#+sb-fasteval sb-interpreter::lambda-frame
sb-c::lvar-lambda-var-annotation
sb-kernel::undefined-classoid
sb-alien-internals:alien-integer-type
sb-c::lvar-type-annotation
sb-c:definition-source-location
sb-di:debug-var
sb-di::compiled-debug-var
sb-alien-internals:alien-fun-type
sb-pcl::dfun-info
timer
#+sb-fasteval sb-interpreter::decl-scope
sb-c::undefined-warning
sb-c::modular-fun-info
sb-kernel:defstruct-description
sb-pcl::accessor-dfun-info
sb-c::compiler-error-context
sb-c::definition-source-location+plist
sb-kernel:alien-type-type
sb-kernel:defstruct-slot-description
sb-vm:primitive-object
sb-pcl::one-index-dfun-info
sb-c::debug-fun
sb-alien::alien-c-string-type
sb-disassem:instruction
sb-c::approximate-key-info
sb-alien-internals:alien-record-field
sb-kernel:constant-type
sb-alien-internals:alien-float-type
sb-c::approximate-fun-type
sb-alien-internals:local-alien-info
sb-alien-internals:alien-array-type
sb-kernel::condition-classoid
sb-impl::encapsulation-info
sb-c::vop-parse
sb-alien-internals:alien-values-type
sb-disassem::source-form-cache
sb-impl::sharp-equal-wrapper
sb-disassem::location-group
sb-fasl::circularity
sb-loop::loop-collector
sb-impl::comma
sb-alien-internals:alien-single-float-type
sb-debug::trace-info
sb-alien-internals:alien-double-float-type
sb-vm::specialized-array-element-type-properties
sb-di:breakpoint
sb-kernel:logical-host
restart
sb-alien-internals:heap-alien-info
sb-di::breakpoint-data
sb-pretty::pprint-dispatch-entry
sb-impl::external-format
sb-pcl::method-combination-info
sb-alien-internals:alien-enum-type
#+sb-fasteval sb-interpreter::symbol-macro-scope
sb-int:deprecation-info
sb-di::fun-end-cookie
sb-alien::shared-object
sb-pcl::fast-method-call
sb-c::dxable-args
)))

;;; The rationale for using (signed-byte 8) for small IDs on the x86
;;; is that imm8 operands are sign-extended.
;;; The rationale for using (unsigned-byte 8) for small IDs on ARM
;;; is that imm8 operands are NOT sign-extended.
;;; This condition should probably be x86[-64] and everybody else.
;;; I suspect that nobody else benefits from sign-extended immediates.

(defconstant layout-id-type
  #+(or arm mips) 'unsigned-byte
  #-(or arm mips) 'signed-byte)

;;; There are a few wired IDs:
;;; (I doubt that these numbers need to be hand-chosen now. It should be enough
;;; to list them in compiler/generic/layout-ids)
;;;   0 = T
;;;   1 = STRUCTURE-OBJECT
;;;   2 = unused : FIXME
;;;   3 = LAYOUT
;;;   4 = SB-LOCKLESS::LIST-NODE
;;;   5 = SB-BROTHERTREE::UNARY-NODE
(ecase layout-id-type
  (unsigned-byte
   ;; Assign all the above an (UNSIGNED-BYTE 8) layout-id.
   (let ((id 5)) ; pre-increment when using
     (dolist (item *popular-structure-types*)
       ;; Because of (MAPCAR #'LIST ...) it is ok to modify this list.
       (rplacd item (incf id)))))
  (signed-byte
   ;; Assign all the above a (SIGNED-BYTE 8) layout-id.
   ;; There is room for more types that are encodable as one byte.
   ;; It might be interesting to figure out a way to allow user code
   ;; to avail itself of some of that encoding space.
   (let ((id -128))
     (dolist (item *popular-structure-types*)
       ;; Because of (MAPCAR #'LIST ...) it is ok to modify this list.
       (rplacd item id)
       (setq id (if (= id -1) 6 ; hop over the wired IDs
                    (1+ id)))))))

(defglobal *general-layout-uniqueid-counter*  ; incremented before use
  (ecase sb-kernel::layout-id-type
    (signed-byte 127) ; predefined IDs range from -128 to 127
    (unsigned-byte 255))) ; all IDs are unsigned integers
;;; Conditions are numbered from -128 downward,
;;; but only if layout IDs can be negative.
(defglobal *condition-layout-uniqueid-counter* -128) ; decremented before use

#-sb-xc
(defun choose-layout-id (name conditionp)
  (case name
    ((t) nil)
    (structure-object 1)
    (sb-impl::buffer 2)
    (layout 3)
    (sb-lockless::list-node 4)
    (sb-brothertree::unary-node 5)
    (t (or (cdr (assq name sb-kernel::*popular-structure-types*))
           (ecase sb-kernel::layout-id-type
             (unsigned-byte
              (incf *general-layout-uniqueid-counter*))
             (signed-byte
              (if conditionp
                  ;; It doesn't really matter what ID is assigned to a CONDITION subtype
                  ;; because we don't use the IDs for type testing. Nor for standard-object.
                  ;; But I'd like to a have a quick visual scan of the IDs assigned during
                  ;; genesis by giving them negative values which can't otherwise occur.
                  (decf *condition-layout-uniqueid-counter*)
                  (incf *general-layout-uniqueid-counter*))))))))
