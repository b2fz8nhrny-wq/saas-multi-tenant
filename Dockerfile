# ── BUILDER ───────────────────────────────────────────────────────
FROM hexpm/elixir:1.15.7-erlang-26.1.2-alpine-3.18 AS builder
WORKDIR /app
ENV MIX_ENV=prod

RUN mix local.hex --force && mix local.rebar --force
COPY mix.exs mix.lock ./
RUN mix deps.get --only prod
COPY . .
RUN mix compile
RUN mix assets.deploy
RUN mix release

# ── RUNNER ────────────────────────────────────────────────────────
FROM alpine:3.18 AS runner
RUN apk add --no-cache openssl ncurses-libs libstdc++
WORKDIR /app
COPY --from=builder /app/_build/prod/rel/saas .
ENV HOME=/app PHX_SERVER=true
EXPOSE 4000
CMD ["bin/saas", "start"]
