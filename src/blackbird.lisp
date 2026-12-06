;;;; middleware-backend-blackbird: MAP-RESPONSE and MAP-RESPONSE-ERRORS on
;;;; blackbird promises.
;;;;
;;;; For handlers that answer asynchronously with a BLACKBIRD:PROMISE. This
;;;; system adds two methods and a package with no exports: the core stays
;;;; free of blackbird.
;;;;
;;;; MAP-RESPONSE on BLACKBIRD:PROMISE
;;;;   Returns a NEW promise; RESPONSE is not changed. When RESPONSE resolves,
;;;;   the new promise resolves with (map-response value function), VALUE being
;;;;   the first value RESPONSE resolved with. So a promise of an immediate
;;;;   response resolves with FUNCTION's value, and a promise of another deferred
;;;;   response (a Clack streaming function, a promise) resolves with that
;;;;   response mapped in turn. FUNCTION is not called before RESPONSE resolves.
;;;;   When RESPONSE is rejected, FUNCTION is not called and the new promise is
;;;;   rejected with the same condition. A condition FUNCTION signals rejects
;;;;   the new promise (blackbird's callback rule).
;;;;
;;;; MAP-RESPONSE-ERRORS on BLACKBIRD:PROMISE (0.2.0, middleware-protocol 0.4.0 M2)
;;;;   Returns a NEW promise; RESPONSE is not changed. When RESPONSE resolves,
;;;;   the new promise resolves with (map-response-errors value function), so
;;;;   a promise of a Clack streaming response gets that shape's error path
;;;;   too. When RESPONSE is rejected with a condition, FUNCTION is called with
;;;;   it (after blackbird caught it, in the thread that rejected):
;;;;     - handled: the new promise resolves with the replacement (a promise
;;;;       replacement is followed, as blackbird does);
;;;;     - not handled: the new promise is rejected with the same condition.
;;;;   A condition FUNCTION signals rejects the new promise. The replacement
;;;;   is not passed to FUNCTION again.
;;;;
;;;; Moved from middleware-protocol 0.2.0 (system middleware-protocol/blackbird,
;;;; src/blackbird.lisp) with no behaviour change.

(in-package #:middleware-backend-blackbird)

(defmethod map-response ((response blackbird:promise) transform)
  "A new promise of RESPONSE's first value mapped in turn (file header). ATTACH
forwards a rejection without calling the callback, and rejects the new promise
when the callback signals."
  (blackbird:attach response
                    (lambda (&rest values)
                      (map-response (first values) transform))))

(defun %rejected (condition)
  "A promise rejected with CONDITION."
  (blackbird:with-promise (resolve reject)
    (reject condition)))

(defmethod map-response-errors ((response blackbird:promise) function)
  "A new promise of RESPONSE's value with its error path, and of FUNCTION's
replacement when RESPONSE is rejected (file header). CATCHER rejects the new
promise when FUNCTION signals."
  (blackbird:catcher
   (blackbird:attach response
                     (lambda (&rest values)
                       (map-response-errors (first values) function)))
   (condition (condition)
     (multiple-value-bind (replacement handled-p) (funcall function condition)
       (if handled-p
           replacement
           (%rejected condition))))))
