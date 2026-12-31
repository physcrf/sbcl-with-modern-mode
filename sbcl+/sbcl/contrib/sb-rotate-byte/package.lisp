(defpackage "sb-rotate-byte"
  (:use "cl" "sb-c" "sb-vm" "sb-int" "sb-kernel" "sb-assem"
        "sb-bignum")
  (:export "rotate-byte"))
(eval-when (:compile-toplevel :load-toplevel :execute)
  (setf (sb-int:system-package-p (find-package "sb-rotate-byte")) t))
