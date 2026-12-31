;;;; A pure functional red/black tree implementation

;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; This software is derived from the CMUCL system, which was
;;;; written at Carnegie Mellon University and released into the
;;;; public domain. The software is in the public domain and is
;;;; provided with absolutely no warranty. See the COPYING and CREDITS
;;;; files for more information.

;;; For testing
;;; (declaim (optimize sb-c:store-coverage-data))

;;; This file is translated from the Haskell code available at
;;; https://www.seas.upenn.edu/~cis552/13fa/lectures/RedBlack.html
;;;
;;; The insertion algorithm is that of Chris Okasaki
;;; and the deletion algorithm is that of Stefan Kahrs.
;;; An allegedly simpler deletion algorithm is presented in
;;; http://matt.might.net/papers/germane2014deletion.pdf
;;; which I found to be less simple when translated from Haskell.

(defpackage "SB-RBTREE"
  (:use "CL" "SB-INT" "SB-EXT"))
(defpackage "SB-RBTREE.WORD"
  (:use "CL")
  (:shadow "DELETE")
  (:export "INSERT" "DELETE"))
(defpackage "SB-RBTREE.MAP"
  (:use "CL")
  (:shadow "DELETE")
  (:export "INSERT" "DELETE"))

(cl:in-package "SB-RBTREE")

;;; Intern a symbol name that legacy code spells in uppercase.  A modern
;;; image creates lowercase symbols from the start, while the ANSI and
;;; converted-modern builds still use uppercase names while generating code.
(defmacro intern-uc (name)
  `(intern #+modern (sb-impl::modernized-name ,name) #-modern ,name))

(defmacro get-layout (string)
  (sb-kernel:find-layout (intern-uc string)))
(defmacro childless (node)
  `(= (sb-kernel:%instance-length ,node) ,(1+ sb-vm:instance-data-start)))

;;; This gets a 4.5% consing reduction in the bbtrees benchmark,
;;; but redblack trees are still not as good as brothertrees.
(defconstant +fringe-node-storage-optimization+ t)

(defmacro define-tree-class (&key key-type value-type (lessp '<)
                             &aux (data-type (if value-type 'cons key-type))
                                  (name (intern-uc "RBNODE"))
                                  (red-ctor (intern-uc "RED-NODE"))
                                  (balance (intern-uc "BALANCE"))
                                  (key (if value-type 'car 'identity)))

;; remap accessors/constructors/predicates as written in this package
;; to the corresponding symbols in the specialization package.
`(macrolet ((rb-node (&rest r) `(,(intern-uc "RB-NODE") ,@r))
            (red-node (&rest r) `(,(intern-uc "RED-NODE") ,@r))
            (black-node (&rest r) `(,(intern-uc "BLACK-NODE") ,@r))
            (balance (&rest r) `(,(intern-uc "BALANCE") ,@r))
            (color-of (x) `(,(intern-uc "COLOR-OF") ,x))
            (left (x) `(,(intern-uc "LEFT") ,x))
            (data (x) `(,(intern-uc "DATA") ,x))
            (right (x) `(,(intern-uc "RIGHT") ,x))
            (redp (x) `(,(intern-uc "REDP") ,x))
            (blackp (x) `(,(intern-uc "BLACKP") ,x))
            (redden (x) `(,(intern-uc "REDDEN") ,x))
            (blacken (x) `(,(intern-uc "BLACKEN") ,x)))

;;; This structure is exactly 4 words with #+compact-instance-header
;;; I really wanted one variant of this structure to have a raw slot (SB-VM:WORD)
;;; for DATA, and one not to, but that wasn't working, only because of unintended
;;; consing and not for any real reason.
;;; But that doesn't mean I want to merge these definitions back together -
;;; I still want to figure out why there was excess consing.
(defstruct (,name (:conc-name "") (:constructor nil)
                  (:copier nil) (:predicate nil))
  (data  nil :read-only t :type ,data-type)
  (%left nil :read-only t :type (or ,name null))
  (%right nil :read-only t :type (or ,name null)))

(declaim (inline ,(intern-uc "LEFT") ,(intern-uc "RIGHT")))
(defun ,(intern-uc "LEFT") (x) (if (childless x) nil (,(intern-uc "%LEFT") x)))
(defun ,(intern-uc "RIGHT") (x) (if (childless x) nil (,(intern-uc  "%RIGHT") x)))

(defstruct (,(intern-uc "RED-NODE") (:include ,name) (:copier nil)
            (:predicate ,(intern-uc "REDP"))
            (:constructor ,(intern-uc "%RED-NODE") (%left data %right))
            (:conc-name "")))

(defstruct (,(intern-uc "BLACK-NODE") (:include ,name) (:copier nil)
            (:predicate ,(intern-uc "BLACKP"))
            (:constructor ,(intern-uc "%BLACK-NODE") (%left data %right))
            (:conc-name "")))

(declaim (inline ,(intern-uc "RED-NODE") ,(intern-uc "BLACK-NODE")))
(defun ,(intern-uc "RED-NODE") (left data right)
  (if (or (not +fringe-node-storage-optimization+) left right)
      (,(intern-uc "%RED-NODE") left data right)
      (let ((node (sb-kernel:%make-instance/mixed (1+ sb-vm:instance-data-start))))
        (sb-kernel:%set-instance-layout node (get-layout "RED-NODE"))
        ;; Nodes are immutable, hence no setf'er exists.
        (sb-kernel:%instance-set node sb-vm:instance-data-start data)
        (truly-the ,(intern-uc "RED-NODE") node))))

(defun ,(intern-uc "BLACK-NODE") (left data right)
  (if (or (not +fringe-node-storage-optimization+) left right)
      (,(intern-uc "%BLACK-NODE") left data right)
      (let ((node (sb-kernel:%make-instance/mixed (1+ sb-vm:instance-data-start))))
        (sb-kernel:%set-instance-layout node (get-layout "BLACK-NODE"))
        ;; Nodes are immutable, hence no setf'er exists.
        (sb-kernel:%instance-set node sb-vm:instance-data-start data)
        (truly-the ,(intern-uc "BLACK-NODE") node))))

(defmethod print-object ((self ,name) stream)
  (declare (optimize (speed 1) (safety 1)))
  (print-unreadable-object (self stream :type t :identity t)
    (format stream "~s" (data self))))

(defun ,(intern-uc "RB-NODE") (color left data right)
  (ecase color
    (red   (red-node left data right))
    (black (black-node left data right))))

(defun ,(intern-uc "BLACKEN") (tree)
  ;; FIXME: should blackp return T of NIL?
  (cond ((not tree) nil)
        ((blackp tree) tree)
        (t (black-node (left tree) (data tree) (right tree)))))

(defun ,(intern-uc "REDDEN") (tree)
  (if (redp tree)
      tree
      (red-node (left tree) (data tree) (right tree))))

(defun ,(intern-uc "COLOR-OF") (node)
  (etypecase node
    (,(intern-uc "RED-NODE") 'red)
    (,(intern-uc "BLACK-NODE") 'black)))

(declaim (inline ,(intern-uc "RED-NODE") ,(intern-uc "BLACK-NODE")))
(declaim (optimize (sb-c::insert-step-conditions 0)
                   (sb-c::instrument-consing 0)))

;;; This implementation of BALANCE differs from the reference algorithm
;;; only in that by passing 4 arguments rather than an object we can
;;; sometimes avoid consing and immediately discarding one node.
(flet ((,balance (color l data r)
  (when (eq color 'red)
    (return-from ,balance (red-node l data r)))
  (macrolet ((values* (&rest args)
               `(values ,@(mapcan (lambda (arg)
                                    (if (typep arg '(cons (eql node-slots)))
                                        (let ((node (cadr arg)))
                                          `((left ,node) (data ,node) (right ,node)))
                                        (list arg)))
                                  args))))
    (multiple-value-bind (a x b y c z d)
        (cond ((and (redp l) (redp (left l)))
               (let ((ll (left l)))
                 (values* (node-slots ll) (data l) (right l) data r)))
              ((and (redp l) (redp (right l)))
               (let ((rl (right l)))
                 (values* (left l) (data l) (node-slots rl) data r)))
              ((and (redp r) (redp (left r)))
               (let ((lr (left r)))
                 (values* l data (node-slots lr) (data r) (right r))))
              ((and (redp r) (redp (right r)))
               (let ((rr (right r)))
                 (values* l data (left r) (data r) (node-slots rr))))
              (t
               (return-from ,balance (rb-node color l data r))))
      (red-node (black-node a x b) y (black-node c z d))))))

(defun ,(intern-uc "INSERT") (tree key ,@(when value-type '(value)))
  (declare (type ,key-type key))
  (let ((data ,(if value-type '(cons key value) 'key)))
    (labels ((ins (tree)
               (cond (tree
                      (let ((c (color-of tree))
                            (a (left tree))
                            (x (data tree))
                            (b (right tree)))
                        (cond ((,lessp key (the ,key-type (,key x)))
                               (balance c (ins a) x b))
                              ((,lessp (the ,key-type (,key x)) key)
                               (balance c a x (ins b)))
                              (t (rb-node c a data b)))))
                     (t
                      (red-node nil data nil)))))
      (blacken (ins tree)))))

(defun ,(intern-uc "DELETE") (key tree)
  (declare (type ,key-type key))
  (declare (notinline ,(intern-uc "RED-NODE") ,(intern-uc "BLACK-NODE")))
  (labels ((del (tree)
             (when tree
               (binding* (((a y b) (node-slots tree)))
                 (cond ((,lessp key (the ,key-type (,key y))) (delete-left a y b))
                       ((,lessp (the ,key-type (,key y)) key) (delete-right a y b))
                       (t (rb-merge a b))))))
           (delete-left (a y b)
             (funcall (if (blackp a) #'balance-left #',red-ctor) (del a) y b))
           (delete-right (a y b)
             (funcall (if (blackp b) #'balance-right #',red-ctor) a y (del b)))
           (sub1 (tree) ; decrease the black height by 1
             (aver (blackp tree))
             (redden tree))
           (balance-left (l data r)
             (cond ((redp l) (red-node (blacken l) data r))
                   ((blackp r) (balance 'black l data (redden r)))
                   (t
                    (aver (and (redp r) (blackp (left r))))
                    (binding* (((a y b) (node-slots (left r)))
                               (z (data r))
                               (c (right r)))
                      (red-node (black-node l data a) y (balance 'black b z (sub1 c)))))))
           (balance-right (l data r)
             (cond ((redp r) (red-node l data (blacken r)))
                   ((blackp l) (balance 'black (redden l) data r))
                   (t
                    (aver (and (redp l) (blackp (right l))))
                    (binding* ((a (left l))
                               (x (data l))
                               ((b y c) (node-slots (right l))))
                      (red-node (balance 'black (sub1 a) x b) y (black-node c data r))))))
           (rb-merge (l r)
             (cond ((null l) r)
                   ((null r) l)
                   ((eq (color-of l) (color-of r))
                    (binding* (((a x b) (node-slots l))
                               ((c y d) (node-slots r))
                               (bc (rb-merge b c)))
                      (if (redp l)
                          (if (redp bc)
                              (red-node (red-node a x (left bc)) (data bc)
                                        (red-node (right bc) y d))
                              (red-node a x (red-node bc y d)))
                          (if (redp bc)
                              (red-node (black-node a x (left bc)) (data bc)
                                        (black-node (right bc) y d))
                              (balance-left a x (black-node bc y d))))))
                   ((redp r)
                    (red-node (rb-merge l (left r)) (data r) (right r)))
                   (t
                    (aver (redp l))
                    (red-node (left l) (data l) (rb-merge (right l) r)))))
           (node-slots (x) (values (left x) (data x) (right x))))
    (declare (inline node-slots))
    (blacken (del tree))))
) ; end (FLET BALANCE)
) ; end MACROLET
) ; end DEFMACRO

(defmacro define-search-methods (lessp methods)
  `(macrolet ; remap symbols to the specialization package
       ((node-key (x) `(,(intern-uc "NODE-KEY") ,x))
        (left (x) `(,(intern-uc "LEFT") ,x))
        (right (x) `(,(intern-uc "RIGHT") ,x)))

     ,@(when (member '= methods)
         `((defun ,(intern-uc "FIND=") (key tree)
             (loop
              (cond ((null tree) (return nil))
                    ((,lessp key (node-key tree)) (setq tree (left tree)))
                    ((,lessp (node-key tree) key) (setq tree (right tree)))
                    (t (return tree)))))))

     ;; Find a node with key less than or equal to KEY and as near it as possible.
     ,@(when (member '<= methods)
         `((defun ,(intern-uc "FIND<=") (key tree)
             (named-let recurse ((node tree) (best nil))
               (cond ((null node) best)
                     ((,lessp key (node-key node)) (recurse (left node) best))
                     ((,lessp (node-key node) key) (recurse (right node) node))
                     (t node))))))

     ;; Find a node with key greater than or equal to KEY and as near it as possible.
     ,@(when (member '>= methods)
         `((defun ,(intern-uc "FIND>=") (key tree)
             (named-let recurse ((node tree) (best nil))
               (cond ((null node) best)
                     ((,lessp key (node-key node)) (recurse (left node) node))
                     ((,lessp (node-key node) key) (recurse (right node) best))
                     (t node))))))))

;;; Each specialization of the structure is in its own package.
;;; This may not be the best way to do it.
;;; I was hoping that the FLET of BALANCE would eliminate consing when passing
;;; the arg, but it didn't. Block compilation might.
;;; So maybe I will need to rename the two structure types as something like
;;;  SB-RBTREE::|TREE<SET<WORD>>|
;;;  SB-RBTREE::|TREE<TABLE<FIXNUM,T>>|
;;; where the C++-template-like syntax indicates firstly whether the tree
;;; is used as a set versus k,v pairs, and secondly the element types,
;;; and devise a similar naming scheme for the insert/delete operators.
;;; Packages seemed like the natural choice. What are packages for if not this?
;;; (Anyway, I thought we only generate a warning about DEFPACKAGE and not also
;;; when changing the package. Maybe I was holding it wrong)

(in-package "SB-RBTREE.WORD")
;; WORD trees will be used to find a code blob base address from an interior pointer,
;; both in the debugger and in stack scanning.
;; I'd like the type of the DATA slot to be SB-EXT:WORD, but I saw an excessive number
;; of compiler notes about consing from that. FIXNUM is ok as long as we use *untagged*
;; base pointers, and a specified comparator and not just "<" which would do the wrong
;; thing (because "negative" fixnums are large positive adddresses)
(declaim (inline addr<))
(defun addr< (a b)
  (< (sb-kernel:get-lisp-obj-address a) (sb-kernel:get-lisp-obj-address b)))
(sb-rbtree::define-tree-class
    :key-type fixnum :value-type nil
    :lessp addr<)
(declaim (inline node-key node-value))
(defun node-key (node) (data node))
(defun node-value (node) node)
(sb-rbtree::define-search-methods addr< (= <=))
(export '(find= find<=))

(in-package "SB-RBTREE.MAP")
;; MAP trees can have any data associated with the key, which is an ordinary fixnum.
;; It would be conventional to store key and value as two slots,
;; but using a cons is actually better - the table operations
;; create new RBNODEs, but we can share the cons cells and/or update
;; the CDR (the user data) of any node while tree operations are in progress.
(sb-rbtree::define-tree-class :key-type fixnum :value-type t)
(declaim (inline node-key node-value))
(defun node-key (node) (sb-ext:truly-the fixnum (car (data node))))
(defun node-value (node) (cdr (data node)))
(sb-rbtree::define-search-methods < (= <= >=))
(export '(find= find>= find<=))
