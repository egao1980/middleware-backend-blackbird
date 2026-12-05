;;;; Request properties and a promise response (request.lisp, D6).

(in-package #:middleware-backend-blackbird/tests)

(deftest properties-reach-an-asynchronous-response
  (multiple-value-bind (promise resolve) (pending-promise)
    (let* ((*observed* '())
           (request (make-instance 'request))
           (handler (make-handler '(m-context function-handler) :function (constantly promise)))
           (response (handle handler request)))
      (ok (null *observed*))
      (setf (request-property request :from-inner) :set-before-resolving)
      (funcall resolve :value)
      (ok (equal '(:resolved :value) (multiple-value-list (settle response))))
      (ok (equal '(:set-before-resolving) *observed*)))))
