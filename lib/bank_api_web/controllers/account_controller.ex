defmodule BankApiWeb.AccountController do
  use BankApiWeb, :controller
  alias BankApi.Banking

  def create(conn, %{
        "owner_name" => owner_name,
        "initial_amount" => initial,
        "withdraw_secret" => secret
      }) do
    case Banking.open_account(owner_name, initial, secret) do
      {:ok, {:ok, account}} -> json(conn, %{id: account.id, balance: account.balance})
      {:ok, account} -> json(conn, %{id: account.id, balance: account.balance})
      {:error, reason} -> handle_error(conn, reason)
    end
  end

  def show(conn, %{"id" => id}) do
    case Banking.get_balance(id) do
      {:ok, balance} -> json(conn, %{balance: balance})
      {:error, reason} -> handle_error(conn, reason)
    end
  end

  def deposit(conn, %{"id" => id, "amount" => amount}) do
    case Banking.deposit(id, amount) do
      {:ok, new_balance} -> json(conn, %{balance: new_balance})
      {:error, reason} -> handle_error(conn, reason)
    end
  end

  def withdraw(conn, %{"id" => id, "amount" => amount, "secret" => secret}) do
    case Banking.withdraw(id, amount, secret) do
      {:ok, new_balance} -> json(conn, %{balance: new_balance})
      {:error, reason} -> handle_error(conn, reason)
    end
  end

  def close(conn, %{"id" => id}) do
    case Banking.close_account(id) do
      {:ok, :closed} -> json(conn, %{status: "closed"})
      {:error, reason} -> handle_error(conn, reason)
    end
  end

  defp handle_error(conn, reason) do
    conn
    |> put_status_code(reason)
    |> json(%{error: put_error(reason)})
  end

  defp put_status_code(conn, reason) when reason in [:account_not_found, :not_found] do
    put_status(conn, 404)
  end

  defp put_status_code(conn, reason) when reason == :invalid_secret do
    put_status(conn, 403)
  end

  defp put_status_code(conn, _reason) do
    put_status(conn, 400)
  end

  defp put_error(:account_not_found), do: "account not found"
  defp put_error(:not_found), do: "not found"
  defp put_error(:invalid_secret), do: "invalid secret"
  defp put_error(:insufficient_funds), do: "insufficient funds"
  defp put_error(:already_closed), do: "account already closed"
  defp put_error(:account_closed), do: "account is closed"
  defp put_error(reason), do: to_string(reason)
end
