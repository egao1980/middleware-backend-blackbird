# middleware-backend-blackbird

blackbird adapter for [middleware-protocol](https://github.com/egao1980/middleware-protocol): `map-response` on `blackbird:promise`, so every middleware that maps responses also works for handlers that answer with a promise.

- One method, no exports. Package `middleware-backend-blackbird`, nickname `stack-middleware-blackbird`.
- The file header of `src/blackbird.lisp` is the specification.

```lisp
(asdf:load-system "middleware-backend-blackbird")
```

From [middleware-protocol 0.2.0](https://github.com/egao1980/middleware-protocol/tree/3b89e54373479b28f43eba09bcf05bcc4db93d9e) (`middleware-protocol/blackbird`), moved with no behaviour change. The tests also load [middleware-backend-clack](https://github.com/egao1980/middleware-backend-clack) for a promise of a streaming response.

```sh
cl-repo test --system middleware-backend-blackbird
```

## License

MIT, see [LICENSE](LICENSE).
