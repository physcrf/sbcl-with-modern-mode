;;;; -*-  Lisp -*-
;;;;
;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; This software is derived from the CMUCL system, which was
;;;; written at Carnegie Mellon University and released into the
;;;; public domain. The software is in the public domain and is
;;;; provided with absolutely no warranty. See the COPYING and CREDITS
;;;; files for more information.

(defpackage :sb-concurrency
  (:use :cl :sb-thread :sb-int :sb-ext :sb-sys)
  (:export
   ;; MAILBOX
   "list-mailbox-messages"
   "mailbox"
   "mailbox-count"
   "mailbox-empty-p"
   "mailbox-name"
   "mailboxp"
   "make-mailbox"
   "receive-message"
   "receive-message-no-hang"
   "receive-pending-messages"
   "send-message"

   ;; QUEUE
   "dequeue"
   "enqueue"
   "list-queue-contents"
   "make-queue"
   "queue"
   "queue-count"
   "queue-empty-p"
   "queue-name"
   "queuep"

   ;; GATE
   "close-gate"
   "gate"
   "gate-name"
   "gate-open-p"
   "gatep"
   "make-gate"
   "open-gate"
   "wait-on-gate"

   ;; FRLOCK
   "make-frlock"
   "frlock"
   "frlock-name"
   "frlock-write"
   "frlock-read"
   "frlock-read-begin"
   "frlock-read-end"
   "grab-frlock-write-lock"
   "release-frlock-write-lock"
   ))
(eval-when (:compile-toplevel :load-toplevel :execute)
  (setf (sb-int:system-package-p (find-package "sb-concurrency")) t))
