;;;; miscellaneous impure tests of SYMBOL-related stuff

;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; While most of SBCL is derived from the CMU CL system, the test
;;;; files (like this one) were written from scratch after the fork
;;;; from CMU CL.
;;;;
;;;; This software is in the public domain and is provided with
;;;; absolutely no warranty. See the COPYING and CREDITS files for
;;;; more information.

(declaim (type (simple-array fixnum (*)) *foo*))
(with-test (:name :defvar-type-error)
  (assert (eq :ok
              (handler-case
                  (eval `(defvar *foo* (make-array 10 :element-type '(unsigned-byte 60)
                                                   :initial-element 0)))
                (type-error (e)
                  (when (and (typep e 'type-error)
                             (equal '(simple-array fixnum (*))
                                    (type-error-expected-type e)))
                    ;; Check that it prints without an error.
                    (let ((string (princ-to-string e)))
                      (assert (string/= "" string))
                      :ok)))))))

;;; This enforces the rules given in CLHS 11.1.2.1.1 Constraints on
;;; the COMMON-LISP Package for Conforming Implementations.

(defun classify-symbol (symbol)
  (let ((result 0)
        (position 0))
    (flet ((flip (value)
             (when value
               (setf (ldb (byte 1 position) result) 1))
             (incf position)))
      (flip (boundp symbol))
      (flip (fboundp symbol))
      (flip (eq (sb-int:info :variable :kind symbol) :constant))
      (flip (and (sb-int:info :type :kind symbol) t)))
    result))

(defun describe-symbol-classification (classification)
  (let ((position -1))
    (flet ((check (key)
             (incf position)
             (if (logbitp position classification)
                 key
                 (values))))
      (multiple-value-call #'list
        (check :bound)
        (check :fbound)
        (check :constant)
        (check :type)))))

(defparameter *cl-classification*
  '(&allow-other-keys 0 &aux 0 &body 0 &environment 0 &key 0 &optional 0 &rest 0
    &whole 0 * 11 ** 1 *** 1 *break-on-signals* 1 *compile-file-pathname* 1
    *compile-file-truename* 1 *compile-print* 1 *compile-verbose* 1 *debug-io* 1
    *debugger-hook* 1 *default-pathname-defaults* 1 *error-output* 1 *features* 1
    *gensym-counter* 1 *load-pathname* 1 *load-print* 1 *load-truename* 1
    *load-verbose* 1 *macroexpand-hook* 1 *modules* 1 cl:*package* 1 *print-array* 1
    *print-base* 1 *print-case* 1 *print-circle* 1 *print-escape* 1 *print-gensym*
    1 *print-length* 1 *print-level* 1 *print-lines* 1 *print-miser-width* 1
    *print-pprint-dispatch* 1 *print-pretty* 1 *print-radix* 1 *print-readably* 1
    *print-right-margin* 1 *query-io* 1 *random-state* 1 *read-base* 1
    *read-default-float-format* 1 *read-eval* 1 *read-suppress* 1 *readtable* 1
    *standard-input* 1 *standard-output* 1 *terminal-io* 1 *trace-output* 1 + 3 ++
    1 +++ 1 - 3 / 3 // 1 /// 1 /= 2 1+ 2 1- 2 < 2 <= 2 = 2 > 2 >= 2 abort 2 abs 2
    acons 2 acos 2 acosh 2 add-method 2 adjoin 2 adjust-array 2 adjustable-array-p
    2 allocate-instance 2 alpha-char-p 2 alphanumericp 2 and 2 append 2 apply 2
    apropos 2 apropos-list 2 aref 2 arithmetic-error 8 arithmetic-error-operands 2
    arithmetic-error-operation 2 array 8 array-dimension 2 array-dimension-limit 5
    array-dimensions 2 array-displacement 2 array-element-type 2
    array-has-fill-pointer-p 2 array-in-bounds-p 2 array-rank 2 array-rank-limit
    5 array-row-major-index 2 array-total-size 2 array-total-size-limit 5 arrayp
    2 ash 2 asin 2 asinh 2 assert 2 assoc 2 assoc-if 2 assoc-if-not 2 atan 2 atanh
    2 atom 10 base-char 8 base-string 8 bignum 8 bit 10 bit-and 2 bit-andc1 2
    bit-andc2 2 bit-eqv 2 bit-ior 2 bit-nand 2 bit-nor 2 bit-not 2 bit-orc1 2
    bit-orc2 2 bit-vector 8 bit-vector-p 2 bit-xor 2 block 2 boole 2 boole-1 5
    boole-2 5 boole-and 5 boole-andc1 5 boole-andc2 5 boole-c1 5 boole-c2 5
    boole-clr 5 boole-eqv 5 boole-ior 5 boole-nand 5 boole-nor 5 boole-orc1 5
    boole-orc2 5 boole-set 5 boole-xor 5 boolean 8 both-case-p 2 boundp 2 break 2
    broadcast-stream 8 broadcast-stream-streams 2 built-in-class 8 butlast 2 byte
    2 byte-position 2 byte-size 2 caaaar 2 caaadr 2 caaar 2 caadar 2 caaddr 2
    caadr 2 caar 2 cadaar 2 cadadr 2 cadar 2 caddar 2 cadddr 2 caddr 2 cadr 2
    call-arguments-limit 5 call-method 2 call-next-method 0 car 2 case 2 catch 2
    ccase 2 cdaaar 2 cdaadr 2 cdaar 2 cdadar 2 cdaddr 2 cdadr 2 cdar 2 cddaar 2
    cddadr 2 cddar 2 cdddar 2 cddddr 2 cdddr 2 cddr 2 cdr 2 ceiling 2 cell-error 8
    cell-error-name 2 cerror 2 change-class 2 char 2 char-code 2 char-code-limit
    5 char-downcase 2 char-equal 2 char-greaterp 2 char-int 2 char-lessp 2
    char-name 2 char-not-equal 2 char-not-greaterp 2 char-not-lessp 2 char-upcase
    2 char/= 2 char< 2 char<= 2 char= 2 char> 2 char>= 2 character 10 characterp 2
    check-type 2 cis 2 class 8 class-name 2 class-of 2 clear-input 2 clear-output
    2 close 2 clrhash 2 code-char 2 coerce 2 compilation-speed 0 compile 2
    compile-file 2 compile-file-pathname 2 compiled-function 8 compiled-function-p
    2 compiler-macro 0 compiler-macro-function 2 complement 2 complex 10 complexp
    2 compute-applicable-methods 2 compute-restarts 2 concatenate 2
    concatenated-stream 8 concatenated-stream-streams 2 cond 2 condition 8
    conjugate 2 cons 10 consp 2 constantly 2 constantp 2 continue 2 control-error
    8 copy-alist 2 copy-list 2 copy-pprint-dispatch 2 copy-readtable 2 copy-seq 2
    copy-structure 2 copy-symbol 2 copy-tree 2 cos 2 cosh 2 count 2 count-if 2
    count-if-not 2 ctypecase 2 debug 0 decf 2 declaim 2 declaration 0 declare 0
    decode-float 2 decode-universal-time 2 defclass 2 defconstant 2 defgeneric 2
    define-compiler-macro 2 define-condition 2 define-method-combination 2
    define-modify-macro 2 define-setf-expander 2 define-symbol-macro 2 defmacro 2
    cl:defmethod 2 defpackage 2 defparameter 2 defsetf 2 defstruct 2 deftype 2 defun
    2 defvar 2 delete 2 delete-duplicates 2 delete-file 2 delete-if 2
    delete-if-not 2 delete-package 2 denominator 2 deposit-field 2 describe 2
    describe-object 2 destructuring-bind 2 digit-char 2 digit-char-p 2 directory 2
    directory-namestring 2 disassemble 2 division-by-zero 8 do 2 do* 2
    do-all-symbols 2 do-external-symbols 2 do-symbols 2 documentation 2 dolist 2
    dotimes 2 double-float 8 double-float-epsilon 5 double-float-negative-epsilon
    5 dpb 2 dribble 2 dynamic-extent 0 ecase 2 echo-stream 8
    echo-stream-input-stream 2 echo-stream-output-stream 2 ed 2 eighth 2 elt 2
    encode-universal-time 2 end-of-file 8 endp 2 enough-namestring 2
    ensure-directories-exist 2 ensure-generic-function 2 eq 2 eql 10 equal 2
    equalp 2 error 10 etypecase 2 eval 2 eval-when 2 evenp 2 every 2 exp 2 export
    2 expt 2 extended-char 8 fboundp 2 fceiling 2 fdefinition 2 ffloor 2 fifth 2
    file-author 2 file-error 8 file-error-pathname 2 file-length 2 file-namestring
    2 file-position 2 file-stream 8 file-string-length 2 file-write-date 2 fill 2
    fill-pointer 2 find 2 find-all-symbols 2 find-class 2 find-if 2 find-if-not 2
    find-method 2 find-package 2 find-restart 2 find-symbol 2 finish-output 2
    first 2 fixnum 8 flet 2 float 10 float-digits 2 float-precision 2 float-radix
    2 float-sign 2 floating-point-inexact 8 floating-point-invalid-operation 8
    floating-point-overflow 8 floating-point-underflow 8 floatp 2 floor 2
    fmakunbound 2 force-output 2 format 2 formatter 2 fourth 2 fresh-line 2 fround
    2 ftruncate 2 ftype 0 funcall 2 function 10 function-keywords 2
    function-lambda-expression 2 functionp 2 gcd 2 generic-function 8 gensym 2
    gentemp 2 get 2 get-decoded-time 2 get-dispatch-macro-character 2
    get-internal-real-time 2 get-internal-run-time 2 get-macro-character 2
    get-output-stream-string 2 get-properties 2 get-setf-expansion 2
    get-universal-time 2 getf 2 gethash 2 go 2 graphic-char-p 2 handler-bind 2
    handler-case 2 hash-table 8 hash-table-count 2 hash-table-p 2
    hash-table-rehash-size 2 hash-table-rehash-threshold 2 hash-table-size 2
    hash-table-test 2 host-namestring 2 identity 2 if 2 ignorable 0 ignore 0
    ignore-errors 2 imagpart 2 import 2 cl:in-package 2 incf 2 initialize-instance 2
    inline 0 input-stream-p 2 inspect 2 integer 8 integer-decode-float 2
    integer-length 2 integerp 2 interactive-stream-p 2 intern 2
    internal-time-units-per-second 5 intersection 2 invalid-method-error 2
    invoke-debugger 2 invoke-restart 2 invoke-restart-interactively 2 isqrt 2
    keyword 8 keywordp 2 labels 2 lambda 2 lambda-list-keywords 5
    lambda-parameters-limit 5 last 2 lcm 2 ldb 2 ldb-test 2 ldiff 2
    least-negative-double-float 5 least-negative-long-float 5
    least-negative-normalized-double-float 5 least-negative-normalized-long-float
    5 least-negative-normalized-short-float 5
    least-negative-normalized-single-float 5 least-negative-short-float 5
    least-negative-single-float 5 least-positive-double-float 5
    least-positive-long-float 5 least-positive-normalized-double-float 5
    least-positive-normalized-long-float 5 least-positive-normalized-short-float 5
    least-positive-normalized-single-float 5 least-positive-short-float 5
    least-positive-single-float 5 length 2 let 2 let* 2 lisp-implementation-type 2
    lisp-implementation-version 2 list 10 list* 2 list-all-packages 2 list-length
    2 listen 2 listp 2 load 2 load-logical-pathname-translations 2 load-time-value
    2 locally 2 log 2 logand 2 logandc1 2 logandc2 2 logbitp 2 logcount 2 logeqv 2
    logical-pathname 10 logical-pathname-translations 2 logior 2 lognand 2 lognor
    2 lognot 2 logorc1 2 logorc2 2 logtest 2 logxor 2 long-float 8
    long-float-epsilon 5 long-float-negative-epsilon 5 long-site-name 2 loop 2
    loop-finish 2 lower-case-p 2 machine-instance 2 machine-type 2 machine-version
    2 macro-function 2 macroexpand 2 macroexpand-1 2 macrolet 2 make-array 2
    make-broadcast-stream 2 make-concatenated-stream 2 make-condition 2
    make-dispatch-macro-character 2 make-echo-stream 2 make-hash-table 2
    make-instance 2 make-instances-obsolete 2 make-list 2 make-load-form 2
    make-load-form-saving-slots 2 make-method 0 make-package 2 make-pathname 2
    make-random-state 2 make-sequence 2 make-string 2 make-string-input-stream 2
    make-string-output-stream 2 make-symbol 2 make-synonym-stream 2
    make-two-way-stream 2 makunbound 2 map 2 map-into 2 mapc 2 mapcan 2 mapcar 2
    mapcon 2 maphash 2 mapl 2 maplist 2 mask-field 2 max 2 member 2 member-if 2
    member-if-not 2 merge 2 merge-pathnames 2 method 8 method-combination 8
    method-combination-error 2 method-qualifiers 2 min 2 minusp 2 mismatch 2 mod
    10 most-negative-double-float 5 most-negative-fixnum 5
    most-negative-long-float 5 most-negative-short-float 5
    most-negative-single-float 5 most-positive-double-float 5 most-positive-fixnum
    5 most-positive-long-float 5 most-positive-short-float 5
    most-positive-single-float 5 muffle-warning 2 multiple-value-bind 2
    multiple-value-call 2 multiple-value-list 2 multiple-value-prog1 2
    multiple-value-setq 2 multiple-values-limit 5 name-char 2 namestring 2
    nbutlast 2 nconc 2 next-method-p 0 nil 13 nintersection 2 ninth 2
    no-applicable-method 2 no-next-method 2 not 2 notany 2 notevery 2 notinline 0
    nreconc 2 nreverse 2 nset-difference 2 nset-exclusive-or 2 nstring-capitalize
    2 nstring-downcase 2 nstring-upcase 2 nsublis 2 nsubst 2 nsubst-if 2
    nsubst-if-not 2 nsubstitute 2 nsubstitute-if 2 nsubstitute-if-not 2 nth 2
    nth-value 2 nthcdr 2 null 10 number 8 numberp 2 numerator 2 nunion 2 oddp 2
    open 2 open-stream-p 2 optimize 0 or 2 otherwise 0 output-stream-p 2 package 8
    package-error 8 package-error-package 2 package-name 2 package-nicknames 2
    package-shadowing-symbols 2 package-use-list 2 package-used-by-list 2 packagep
    2 pairlis 2 parse-error 8 parse-integer 2 parse-namestring 2 pathname 10
    pathname-device 2 pathname-directory 2 pathname-host 2 pathname-match-p 2
    pathname-name 2 pathname-type 2 pathname-version 2 pathnamep 2 peek-char 2
    phase 2 pi 5 plusp 2 pop 2 position 2 position-if 2 position-if-not 2 pprint 2
    pprint-dispatch 2 pprint-exit-if-list-exhausted 2))
(when (find-symbol "%load-truename" "sb-fasl") (remf *cl-classification* '*load-truename*))

(defun check-symbols (classification)
  (loop for (symbol expected) on classification by #'cddr
        for current = (classify-symbol symbol)
        do
        (when (/= expected current)
          (error "Symbol ~s is ~s; expected to be ~s"
                 symbol
                 (describe-symbol-classification current)
                 (describe-symbol-classification expected)))))

(with-test (:name :check-cl-symbols)
  (check-symbols *cl-classification*))

(with-test (:name :makunbound-constant)
  (let ((name (gensym)))
    (eval `(defconstant ,name 32))
    (handler-bind ((error #'continue))
      (makunbound name))
    (eval `(defvar ,name 33))
    (assert (= (symbol-value name) 33))))

(with-test (:name (:defvar :no-eval-of-docstring))
  (assert-error (defvar #.(gensym) 10 (print "docstring"))))

(with-test (:name (:defparameter :no-eval-of-docstring))
  (assert-error (defparameter #.(gensym) 10 (print "docstring"))))

(with-test (:name (:defconstant :no-eval-of-docstring))
  (assert-error (defconstant #.(gensym) 10 (print "docstring"))))

(defvar *always-bound* 10)
(declaim (sb-ext:always-bound *always-bound*))

(with-test (:name :progv-unbind-always-bound)
  (checked-compile-and-assert
   ()
   '(lambda (vars vals)
     (progv vars vals))
   (('(*always-bound*) nil) (condition 'error))))
