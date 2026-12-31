;;; -*- Lisp -*-

("sys/socket.h" "netdb.h")

((:function gethostbyname ("gethostbyname" (* hostent) (name c-string)))
 (:function gethostbyaddr ("gethostbyaddr" (* hostent)
                                           (addr (* t))
                                           (len int)
                                           (af int)))
 (:integer netdb-internal "NETDB_INTERNAL" "See errno.")
 (:integer netdb-success "NETDB_SUCCESS" "No problem.")
 (:integer host-not-found "HOST_NOT_FOUND" "Authoritative Answer Host not found.")
 (:integer try-again "TRY_AGAIN" "Non-Authoritative Host not found, or SERVERFAIL.")
 (:integer no-recovery "NO_RECOVERY" "Non recoverable errors, FORMERR, REFUSED, NOTIMP.")
 (:integer no-data "NO_DATA" "Valid name, no data record of requested type.")
 (:integer no-address "NO_ADDRESS" "No address, look for MX record.")
 #-sunos
 (:function h-strerror ("hstrerror" c-string (errno int))))
