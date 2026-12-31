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

(defparameter test-case
  #x7304b903e707e5686c03cd03a7029310850ca8049801b601a7028c6d028302d002d801d9018707880ac0059c06847805af6d018c04d802c005f401d405db7103df03fd03bc2d01d402c303c078018102a602a106e509eb1f018208f307ae315104e801cd5a2501f03c02f703af01ad079b0ad303f903ab7501a50ffd7313d70cc000002d0186664c720503ac61018a01886607c40c0c051c01c90eb20c8101f301f002830c0829054708260505af03a901b57202d004d86672706e6068028a700198667060727801ce6001d868028203e875436420058470079102856802b86805f272018401c003a4130c2205550c2205028c0c0509b36601fa07e702f1018201f405b60d1f02bd6108160c0c084c038655400e0e1402af2a3b02cb018003f50d0194131301e96401d05e028a01f949350194018209576331130505c002851313130c165c02f102c201f97301f50394566a7302ea0e0190411201860f1f1140532d02a301d301cb6a101010100916018801d15001fa2b4e69441005d801b41d0502a201c50504ca6e413801b96f0e0e0e36039203c31969018201fc307c0c610e0e2701d9)

(with-test (:name :bignum-unpacker-no-consing :skipped-on :interpreter)
  (flet ((try ()
           (let ((result 0)
                 (b test-case))
             (sb-int:do-packed-varints (int b)
               (setq result (logxor result int)))
             result)))
    (ctu:assert-no-consing (try))))
