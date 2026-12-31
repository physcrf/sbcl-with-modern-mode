;;;; Finalization of a modern-mode image.
;;;;
;;;; The build itself is performed in the normal ANSI mode.  This file is
;;;; compiled into the image and called by make-target-2.sh immediately
;;;; before the final core is saved.

(in-package "SB-IMPL")

#+modern
(progn
  (defun cased-name-p (name)
    (declare (string name))
    (some #'alpha-char-p name))

  (defun modernizable-symbol-p (symbol)
    (let ((name (symbol-name symbol)))
      (or (not (cased-name-p name))
          (string= name (string-upcase name)))))

  (defun check-modernizable-image ()
    ;; Package symbol tables have hashes based on the old names.  The
    ;; finalization below makes name lookup hash case-insensitively while
    ;; still comparing names exactly, which is only sound if every cased
    ;; symbol name is currently uppercase.  A lowercase-origin name would
    ;; have a hash which is not the case-folded hash of the new name.
    (let ((bad-symbols '())
          (bad-roundtrips '()))
      (dolist (package (list-all-packages))
        (when (package-name package)
          (do-symbols (symbol package)
            (when (eq (symbol-package symbol) package)
              (let ((name (symbol-name symbol)))
                (unless (modernizable-symbol-p symbol)
                  (push (list (package-name package) name) bad-symbols))
                ;; Concatenating the case conversions must recover the old
                ;; name, or the old hash slot will not match the case-folded
                ;; query hash after finalization.
                (unless (string= name
                                 (string-upcase (string-downcase name)))
                  (push (list (package-name package) name) bad-roundtrips)))))))
      (when bad-symbols
        (error "Modern mode: these symbols have cased names which are not all-uppercase:~%  ~S"
               (nreverse bad-symbols)))
      (when bad-roundtrips
        (error "Modern mode: these symbol names do not round-trip through case conversion:~%  ~S"
               (nreverse bad-roundtrips))))
    t)

  (defun package-name-aliases (package)
    (let* ((name (package-name package))
           (nicknames (package-nicknames package))
           (all-names (cons name nicknames))
           (lower-name (possibly-base-stringize (string-downcase name))))
      (values lower-name
              (remove-duplicates
               (remove lower-name
                       (append all-names
                               (mapcar (lambda (name)
                                         (possibly-base-stringize
                                          (string-downcase name)))
                                       all-names))
                       :test #'string=)
               :test #'string=))))

  (defun modernize-package-names ()
    (let ((new-names (make-hash-table :test 'equal)))
      ;; Compute everything first, so that a collision doesn't leave a
      ;; half-renamed package graph.
      (dolist (package (list-all-packages))
        (when (package-name package)
          (multiple-value-bind (name aliases)
              (package-name-aliases package)
            (dolist (candidate (cons name aliases))
              (let ((other (gethash candidate new-names)))
                (when (and other (not (eq other package)))
                  (error "Modern mode: package name ~S would be claimed by both ~S and ~S"
                         candidate (package-name other) (package-name package))))
              (setf (gethash candidate new-names) package)))))
      (sb-ext:without-package-locks
        (dolist (package (list-all-packages))
          (when (package-name package)
            (multiple-value-bind (name aliases)
                (package-name-aliases package)
              (rename-package package name aliases)))))
      t))

  (defun modernize-symbol-names ()
    (sb-ext:without-package-locks
      (dolist (package (list-all-packages))
        (when (package-name package)
          (do-symbols (symbol package)
            (when (eq (symbol-package symbol) package)
              (sb-vm::%set-symbol-name symbol
                                       (logically-readonlyize
                                        (possibly-base-stringize
                                         (string-downcase (symbol-name symbol))))))))))
    t)

  (defun install-case-folded-name-hash ()
    ;; CALC-SYMBOL-NAME-HASH is compiled with NOTINLINE, so changing
    ;; the function definition is sufficient.  The old hash slot of each
    ;; symbol is left untouched; queries compute the case-folded hash.
    (sb-ext:without-package-locks
      (let ((original (symbol-function 'calc-symbol-name-hash)))
        (setf (symbol-function 'calc-symbol-name-hash)
              (lambda (string length)
                (declare (simple-string string) (index length))
                (let ((upcased (string-upcase (subseq string 0 length))))
                  (funcall original upcased (length upcased)))))))
    t)

  (defun modernize-image ()
    "Turn the current ANSI image into a modern-mode image.
     Must be called after all of the system has been built, but before
     SAVE-LISP-AND-DIE."
    #+modern-native
    (error "MODERNIZE-IMAGE must not be called in a native modern build")
    (check-modernizable-image)
    ;; From now on FIND-SYMBOL/INTERN hash names case-insensitively, while
    ;; still comparing the names exactly.  Do this before renaming so that
    ;; any incidental name lookup during finalization keeps working.
    (install-case-folded-name-hash)
    (modernize-symbol-names)
    (modernize-package-names)
    ;; The standard readtable is immutable through the public setter.
    (setf (%readtable-case *standard-readtable*) :preserve)
    (unless (eq *readtable* *standard-readtable*)
      (setf (%readtable-case *readtable*) :preserve))
    (setf *modernized* t)
    ;; Modern names are conventionally printed in lowercase.  This also
    ;; makes FORMAT-based name construction in legacy macros agree with
    ;; the lowercase symbols they refer to.
    (setf *print-case* :downcase)
    t))
