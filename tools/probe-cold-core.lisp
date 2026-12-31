;;; Probe a core file for named target symbols and print their raw value slots.
;;; Usage (from the SBCL source dir):
;;;   ../../stage0/run.sh --noinform --no-sysinit --no-userinit \
;;;       --non-interactive --load ../tools/probe-cold-core.lisp

(load (merge-pathnames "tools-for-build/editcore.lisp" *default-pathname-defaults*))
(in-package sb-editcore)

(defun probe-symbols (corefile &rest names)
  (with-open-file (input corefile :element-type '(unsigned-byte 8))
    (let* ((core-header (make-array +backend-page-bytes+
                                    :element-type '(unsigned-byte 8)))
           (core-offset (read-core-header input core-header))
           (parsed-header (parse-core-header input core-header core-offset))
           (space-list (core-header-space-list parsed-header)))
      (with-mapped-core (sap core-offset
                             (core-header-total-npages parsed-header)
                             input)
        (let* ((spacemap (cons sap (sort (copy-list space-list)
                                         #'> :key #'space-addr))))
          (dolist (name names)
            (let ((found 0))
              (dolist (space space-list)
                (binding* ((start (translate-ptr (space-addr space) spacemap))
                           (end (+ start (space-size space)))
                           (physaddr start))
                  (loop
                    (when (>= physaddr end) (return))
                    (let* ((word (sap-ref-word (int-sap physaddr) 0))
                           (size
                            (if (= (logand word widetag-mask) filler-widetag)
                                (ash (ash word -32) word-shift)
                                (let ((obj (reconstitute-object
                                            (ash physaddr (- n-fixnum-tag-bits)))))
                                  (when (and (symbolp obj)
                                             (string= name
                                                      (translate (symbol-name obj)
                                                                 spacemap)))
                                    (incf found)
                                    (format t "~&~A: space=~S phys=#x~X pkgid=~D~%"
                                            name (space-id space) physaddr
                                            (symbol-package-id obj))
                                    ;; print the first 8 raw words
                                    (dotimes (i 8)
                                      (format t "  word ~D = #x~X~%"
                                              i
                                              (sap-ref-word (int-sap physaddr)
                                                            (* i n-word-bytes)))))
                                  (primitive-object-size obj)))))
                      (incf physaddr size)))))
              (unless (plusp found)
                (format t "~&~A: not found~%" name)))))))))

(probe-symbols "output/cold-sbcl.core"
              "*!cold-toplevels*"
              "*!xc-covg-instrumented*"
              "*!load-time-values*"
              "*features*")
