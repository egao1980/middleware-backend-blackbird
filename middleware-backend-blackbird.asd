(defsystem "middleware-backend-blackbird"
  :version "0.1.0"
  :description "middleware-protocol adapter for blackbird promises: MAP-RESPONSE on asynchronous responses"
  :author "egao1980"
  :license "MIT"
  :depends-on ((:version "middleware-protocol" "0.3.0") "blackbird")
  :pathname "src"
  :serial t
  :components ((:file "package")
               (:file "blackbird"))
  :in-order-to ((test-op (test-op "middleware-backend-blackbird/tests"))))

(defsystem "middleware-backend-blackbird/tests"
  :depends-on ("middleware-backend-blackbird"
               "middleware-backend-clack"
               "rove"
               "blackbird")
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "support")
               (:file "response-test")
               (:file "request-test"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "tests failed for ~A" (component-name c)))))
