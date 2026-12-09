(defsystem "middleware-backend-blackbird"
  :version "0.2.0"
  :description "middleware-protocol adapter for blackbird promises: MAP-RESPONSE and MAP-RESPONSE-ERRORS on asynchronous responses"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "middleware-protocol" "0.4.0") "blackbird")
  :pathname "src"
  :serial t
  :components ((:file "package")
               (:file "blackbird"))
  :in-order-to ((test-op (test-op "middleware-backend-blackbird/tests"))))

(defsystem "middleware-backend-blackbird/tests"
  :depends-on ("middleware-backend-blackbird"
               (:version "middleware-backend-clack" "0.2.0")
               "rove"
               "blackbird")
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "support")
               (:file "response-test")
               (:file "request-test")
               (:file "error-test"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "tests failed for ~A" (component-name c)))))
