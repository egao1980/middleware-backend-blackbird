(defpackage #:middleware-backend-blackbird
  (:use #:cl #:middleware-protocol)
  (:nicknames #:stack-middleware-blackbird)
  (:documentation "middleware-protocol adapter for blackbird promises: a method on
MAP-RESPONSE, no exports (file header of blackbird.lisp)."))
