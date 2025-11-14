defmodule BankApiWeb.AccountControllerTest do
  use BankApiWeb.ConnCase, async: true

  alias BankApiWeb.AccountController
  alias BankApi.Banking

  describe "create/3" do
    test "creates account and returns id and balance", %{conn: conn} do
      params = %{
        "owner_name" => "Alice",
        "initial_amount" => "100.00",
        "withdraw_secret" => "secret123"
      }

      conn = AccountController.create(conn, params)
      resp = json_response(conn, 200)

      assert is_binary(resp["id"])
      assert resp["balance"] == "100.00"
    end

    test "returns 400 when initial_amount is invalid", %{conn: conn} do
      params = %{
        "owner_name" => "Bob",
        "initial_amount" => "not_a_number",
        "withdraw_secret" => "secret123"
      }

      conn = AccountController.create(conn, params)
      assert json_response(conn, 400) == %{"error" => "amount must be a positive number"}
    end

    test "returns 400 when owner_name is empty", %{conn: conn} do
      params = %{
        "owner_name" => "",
        "initial_amount" => "10.00",
        "withdraw_secret" => "secret123"
      }

      conn = AccountController.create(conn, params)
      assert json_response(conn, 400) == %{"error" => "owner_name must be a non-empty string"}
    end

    test "returns 400 when withdraw_secret is too short", %{conn: conn} do
      params = %{
        "owner_name" => "Eve",
        "initial_amount" => "10.00",
        "withdraw_secret" => "123"
      }

      conn = AccountController.create(conn, params)

      assert json_response(conn, 400) ==
               %{"error" => "withdraw_secret must be at least 6 characters string"}
    end
  end

  describe "show/2 (balance)" do
    test "returns balance for existing account", %{conn: conn} do
      {:ok, account} = Banking.open_account("Charlie", "50.00", "mysecret")

      conn = AccountController.show(conn, %{"id" => account.id})
      assert json_response(conn, 200) == %{"balance" => "50.00"}
    end

    test "returns 404 for non-existing account", %{conn: conn} do
      conn = AccountController.show(conn, %{"id" => Ecto.UUID.generate()})
      assert json_response(conn, 404) == %{"error" => "not found"}
    end

    test "returns 400 for non-UUID id", %{conn: conn} do
      conn = AccountController.show(conn, %{"id" => "123"})
      assert json_response(conn, 400) == %{"error" => "invalid account_id"}
    end
  end

  describe "deposit/2" do
    test "deposits amount and returns new balance", %{conn: conn} do
      {:ok, account} = Banking.open_account("Dave", "20.00", "depositsecret")

      conn = AccountController.deposit(conn, %{"id" => account.id, "amount" => "30.00"})
      assert json_response(conn, 200) == %{"balance" => "50.00"}
    end

    test "returns 400 for non-UUID id", %{conn: conn} do
      conn = AccountController.deposit(conn, %{"id" => "123", "amount" => "10.00"})
      assert json_response(conn, 400) == %{"error" => "invalid account_id"}
    end

    test "returns 400 when amount is invalid format", %{conn: conn} do
      conn = AccountController.deposit(conn, %{"id" => Ecto.UUID.generate(), "amount" => "bad"})
      assert json_response(conn, 400) == %{"error" => "amount must be a positive number"}
    end
  end

  describe "withdraw/3" do
    test "withdraws amount and returns new balance", %{conn: conn} do
      {:ok, account} = Banking.open_account("Ellen", "100.00", "withdrawsecret")

      conn =
        AccountController.withdraw(conn, %{
          "id" => account.id,
          "amount" => "40.00",
          "secret" => "withdrawsecret"
        })

      assert json_response(conn, 200) == %{"balance" => "60.00"}
    end

    test "returns 400 for non-UUID id (invalid account_id)", %{conn: conn} do
      conn =
        AccountController.withdraw(conn, %{
          "id" => "123",
          "amount" => "5.00",
          "secret" => "doesntmatter"
        })

      assert json_response(conn, 400) == %{"error" => "invalid account_id"}
    end

    test "returns 400 when amount invalid", %{conn: conn} do
      conn =
        AccountController.withdraw(conn, %{
          "id" => Ecto.UUID.generate(),
          "amount" => "not_a_number",
          "secret" => "secret123"
        })

      assert json_response(conn, 400) == %{"error" => "amount must be a positive number"}
    end
  end

  describe "close/1" do
    test "returns 400 for non-UUID id (invalid account_id)", %{conn: conn} do
      conn = AccountController.close(conn, %{"id" => "123"})
      assert json_response(conn, 400) == %{"error" => "invalid account_id"}
    end

    test "close an existing account via controller returns 200 and status closed", %{conn: conn} do
      {:ok, account} = Banking.open_account("ControllerClose", "12.34", "closesecret")
      conn = AccountController.close(conn, %{"id" => account.id})
      assert json_response(conn, 200) == %{"status" => "closed"}
    end
  end
end
