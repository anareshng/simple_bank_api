# BankApi

To start your Phoenix server:

* Run `mix setup` to install and setup dependencies
* Start Phoenix endpoint with `mix phx.server` or inside IEx with `iex -S mix phx.server`

Now you can visit [`localhost:4000`](http://localhost:4000) from your browser.

Ready to run in production? Please [check our deployment guides](https://hexdocs.pm/phoenix/deployment.html).

## Learn more

* Official website: https://www.phoenixframework.org/
* Guides: https://hexdocs.pm/phoenix/overview.html
* Docs: https://hexdocs.pm/phoenix
* Forum: https://elixirforum.com/c/phoenix-forum
* Source: https://github.com/phoenixframework/phoenix

## Testing the API with curl

Start the server:

  mix phx.server
  # or
  iex -S mix phx.server

Base URL (local): http://localhost:4000

Note: the example paths assume your router exposes the AccountController under `/api/accounts`. Adjust paths to match your router if different.

Create account (POST)
  curl -s -X POST http://localhost:4000/api/accounts \
    -H "Content-Type: application/json" \
    -d '{"owner_name":"Alice","initial_amount":"100.00","withdraw_secret":"secret123"}' | jq

Expected success response:
  {"id":"<uuid>","balance":"100.00"}

Get balance (GET)
  curl -s http://localhost:4000/api/accounts/<id> | jq

Expected success response:
  {"balance":"100.00"}

Deposit (POST)
  curl -s -X POST http://localhost:4000/api/accounts/<id>/deposit \
    -H "Content-Type: application/json" \
    -d '{"amount":"25.00"}' | jq

Expected success response:
  {"balance":"125.00"}

Withdraw (POST)
  curl -s -X POST http://localhost:4000/api/accounts/<id>/withdraw \
    -H "Content-Type: application/json" \
    -d '{"amount":"10.00","secret":"secret123"}' | jq

Expected success response:
  {"balance":"115.00"}

Close account (POST)
  curl -s -X POST http://localhost:4000/api/accounts/<id>/close | jq

Expected success response:
  {"status":"closed"}

Error responses use JSON with an "error" key, for example:
  {"error":"invalid account_id"} or {"error":"amount must be a positive number"}

Helpful tips:
* Install jq for pretty JSON: `sudo apt-get install -y jq`
* If your router uses different paths, replace `/api/accounts` with the correct route.
