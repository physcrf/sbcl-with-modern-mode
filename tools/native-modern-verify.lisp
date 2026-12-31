;;;; Native modern image verification.
;;;;
;;;; Run with a native modern core, e.g.:
;;;;   stage1/run.sh --noinform --no-sysinit --no-userinit \
;;;;     --non-interactive --load tools/native-modern-verify.lisp
;;;;
;;;; This checks the Gate-1 image invariants that distinguish a native
;;;; modern image from a converted one.

(in-package "CL-USER")

(defun check (name actual expected)
  (unless (equal actual expected)
    (error "~A: got ~S, expected ~S" name actual expected))
  (format t "  ok: ~A~%" name))

(format t "Native modern image verification:~%")

;; Public/private feature split.
(check "modern feature present"
       (not (null (member :modern *features*)))
       t)
(check "modern-native is internal only"
       (list (not (null (member :modern-native *features*)))
             (not (null (member :modern-native
                                sb-impl::+internal-features+))))
       '(nil t))

;; Reader/printer/build-state defaults.
(check "readtable-case" (readtable-case *readtable*) :preserve)
(check "print-case" *print-case* :downcase)
(check "modernized flag" sb-impl::*modernized* t)
(check "build-time folding is off"
       (symbol-value 'sb-impl::*fold-symbol-case*)
       nil)

;; Standard symbol lookup is case-sensitive.
(check "NIL uppercase lookup"
       (multiple-value-list (find-symbol "NIL" "cl"))
       '(nil nil))
(check "lowercase nil lookup"
       (list (eq (find-symbol "nil" "cl") 'cl:nil)
             (nth-value 1 (find-symbol "nil" "cl")))
       '(t :external))
(check "BACKQ-LIST uppercase lookup"
       (multiple-value-list (find-symbol "BACKQ-LIST" "sb-impl"))
       '(nil nil))
(check "backq-list lowercase lookup"
       (nth-value 1 (find-symbol "backq-list" "sb-impl"))
       :internal)

;; Every target symbol and package name is lowercase from creation.
(let ((cased 0)
      (mixed 0))
  (do-all-symbols (symbol)
    (let ((name (symbol-name symbol)))
      (when (some #'alpha-char-p name)
        (incf cased))
      (when (some #'upper-case-p name)
        (incf mixed)
        (when (< mixed 5)
          (format t "~&  uppercase symbol: ~S~%" symbol)))))
  (format t "  cased symbols: ~D~%" cased)
  (check "no uppercase symbol names" mixed 0))

(let ((bad '()))
  (dolist (package (list-all-packages))
    (let ((name (package-name package)))
      (when (and name (some #'upper-case-p name))
        (push name bad)))
    (dolist (name (package-nicknames package))
      (when (some #'upper-case-p name)
        (push name bad))))
  (check "no uppercase package names" (nreverse bad) nil))

;; Hash slots agree with the target's case-sensitive name hash.
(let ((checked 0)
      (bad 0))
  (do-all-symbols (symbol)
    (incf checked)
    (let ((name (symbol-name symbol)))
      (unless (= (sb-kernel::symbol-name-hash symbol)
                 (sb-impl::calc-symbol-name-hash name (length name)))
        (incf bad)
        (when (< bad 5)
          (format t "~&  hash mismatch: ~S~%" symbol)))))
  (format t "  symbols hash-checked: ~D~%" checked)
  (check "symbol name hashes match calc" bad 0))

(check "NIL name hash" (sb-kernel::symbol-name-hash nil) 0)
(check "NIL calc hash (lowercase)"
       (sb-impl::calc-symbol-name-hash "nil" 3)
       0)
(check "NIL calc hash (uppercase)"
       (sb-impl::calc-symbol-name-hash "NIL" 3)
       0)
(check "case-sensitive name hash"
       (not (= (sb-impl::calc-symbol-name-hash "car" 3)
               (sb-impl::calc-symbol-name-hash "CAR" 3)))
       t)

;; Legacy package designators still resolve through the runtime fallback,
;; without reintroducing uppercase package names or symbol names.
(check "legacy CL package lookup"
       (eq (find-package "COMMON-LISP") (find-package "common-lisp"))
       t)
(check "legacy SB-IMPL package lookup"
       (eq (find-package "SB-IMPL") (find-package "sb-impl"))
       t)

;; The final reader must preserve escaped case, unlike the build-time
;; folding reader.  This intentionally interns a mixed-case symbol in
;; CL-USER for this verification run only.
(defun native-qq-probe (x) `(a ,x))
(check "quasiquote read/eval"
       (native-qq-probe 'b)
       '(a b))
(let ((fun (compile nil '(lambda (x) `(a ,x)))))
  (check "quasiquote compilation"
         (funcall fun 'c)
         '(a c)))

(check "final reader preserves escaped case"
       (symbol-name (read-from-string "|AbC|"))
       "AbC")

(format t "All native modern image verifications passed.~%")
(sb-ext:exit :code 0)
