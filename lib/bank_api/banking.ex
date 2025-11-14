defmodule BankApi.Banking do
  @moduledoc """
  The Banking context.
  """

  import Ecto.Query, warn: false
  alias BankApi.Repo

  alias BankApi.Banking.{Account, AccountTransaction}
  require Logger

  defp hash_secret(secret) when is_binary(secret) do
    :crypto.hash(:sha256, secret) |> Base.encode16(case: :lower)
  end

  @doc """
  Open an account with owner_name, initial_balance (Decimal or number), withdraw_secret.
  """
  def open_account(owner_name, initial_amount, withdraw_secret) do
    with {:ok, :valid} <- validate_owner_name(owner_name),
         {:ok, :valid} <- validate_amount(initial_amount),
         {:ok, :valid} <- validate_withdraw_secret(withdraw_secret) do
      do_open_account(String.trim(owner_name), initial_amount, withdraw_secret)
    end
  end

  defp do_open_account(owner_name, initial_amount, withdraw_secret) do
    secret_hash = hash_secret(withdraw_secret)

    Repo.transaction(fn ->
      attrs = %{
        owner_name: owner_name,
        balance: Decimal.new(initial_amount),
        withdraw_secret_hash: secret_hash,
        closed: false
      }

      %Account{}
      |> Account.changeset(attrs)
      |> Repo.insert!()
      |> then(fn account ->
        Repo.insert!(%AccountTransaction{
          account_id: account.id,
          type: "open",
          amount: Decimal.new(initial_amount),
          metadata: %{owner: owner_name}
        })

        account
      end)
    end)
  end

  @doc """
  Returns current balance or {:error, :not_found}
  """
  def get_balance(account_id) do
    with {:ok, :valid} <- validate_account_id(account_id) do
      case Repo.get(Account, account_id) do
        nil -> {:error, :not_found}
        acc -> {:ok, acc.balance}
      end
    end
  end

  @doc """
  Deposit amount into account. Concurrency-safe via FOR UPDATE.
  """
  def deposit(account_id, amount, meta \\ %{}) do
    with {:ok, :valid} <- validate_account_id(account_id),
         {:ok, :valid} <- validate_amount(amount) do
      do_deposit(account_id, amount, meta)
    end
  end

  defp do_deposit(account_id, amount, meta) do
    Repo.transaction(fn ->
      # lock row
      account = Repo.get(Account, account_id, lock: "FOR UPDATE")

      cond do
        account == nil ->
          Repo.rollback(:account_not_found)

        account.closed ->
          Repo.rollback(:account_closed)

        true ->
          new_balance = Decimal.add(account.balance, Decimal.new(amount))

          account
          |> Ecto.Changeset.change(balance: new_balance)
          |> Repo.update!()

          Repo.insert!(%AccountTransaction{
            account_id: account.id,
            type: "deposit",
            amount: Decimal.new(amount),
            metadata: Map.put(meta, :previous_balance, account.balance)
          })

          {:ok, new_balance}
      end
    end)
    |> case do
      {:ok, {:ok, new_balance}} -> {:ok, new_balance}
      {:error, reason} -> {:error, reason}
      other -> other
    end
  end

  @doc """
  Withdraw amount using provided secret. Concurrency-safe via FOR UPDATE.
  """
  def withdraw(account_id, amount, withdraw_secret, meta \\ %{}) do
    with {:ok, :valid} <- validate_account_id(account_id),
         {:ok, :valid} <- validate_amount(amount),
         {:ok, :valid} <- validate_withdraw_secret(withdraw_secret) do
      do_withdraw(account_id, amount, withdraw_secret, meta)
    end
  end

  defp do_withdraw(account_id, amount, withdraw_secret, meta) do
    Repo.transaction(fn ->
      account = Repo.get(Account, account_id, lock: "FOR UPDATE")

      cond do
        account == nil ->
          Repo.rollback(:account_not_found)

        account.closed ->
          Repo.rollback(:account_closed)

        hash_secret(withdraw_secret) != account.withdraw_secret_hash ->
          Repo.rollback(:invalid_secret)

        Decimal.compare(account.balance, Decimal.new(amount)) == :lt ->
          Repo.rollback(:insufficient_funds)

        true ->
          new_balance = Decimal.sub(account.balance, Decimal.new(amount))

          account
          |> Ecto.Changeset.change(balance: new_balance)
          |> Repo.update!()

          Repo.insert!(%AccountTransaction{
            account_id: account.id,
            type: "withdraw",
            amount: Decimal.new(amount),
            metadata: Map.put(meta, :previous_balance, account.balance)
          })

          {:ok, new_balance}
      end
    end)
    |> case do
      {:ok, {:ok, new_balance}} -> {:ok, new_balance}
      {:error, reason} -> {:error, reason}
      other -> other
    end
  end

  @doc """
  Close the account. After this, operations fail.
  """
  def close_account(account_id) do
    with {:ok, :valid} <- validate_account_id(account_id) do
      Repo.transaction(fn ->
        account = Repo.get(Account, account_id, lock: "FOR UPDATE")

        cond do
          account == nil ->
            Repo.rollback(:account_not_found)

          account.closed ->
            Repo.rollback(:already_closed)

          true ->
            account
            |> Ecto.Changeset.change(closed: true)
            |> Repo.update!()

            Repo.insert!(%AccountTransaction{
              account_id: account.id,
              type: "close",
              amount: nil,
              metadata: %{reason: "closed by request"}
            })

            {:ok, :closed}
        end
      end)
      |> case do
        {:ok, {:ok, :closed}} -> {:ok, :closed}
        {:error, reason} -> {:error, reason}
        other -> other
      end
    end
  end

  defp validate_owner_name(nil), do: {:error, "owner_name cannot be empty"}

  defp validate_owner_name(name) do
    cond do
      is_binary(name) and byte_size(String.trim(name)) > 0 ->
        {:ok, :valid}

      true ->
        {:error, "owner_name must be a non-empty string"}
    end
  end

  defp validate_amount(amount)
       when is_integer(amount) and amount > 0,
       do: {:ok, :valid}

  defp validate_amount(amount)
       when is_float(amount) and amount > 0.0,
       do: {:ok, :valid}

  defp validate_amount(amount)
       when is_binary(amount) do
    case Decimal.cast(amount) do
      {:ok, dec} ->
        if Decimal.compare(dec, 0) == :gt do
          {:ok, :valid}
        else
          {:error, "amount must be a positive number"}
        end

      _ ->
        {:error, "amount must be a positive number"}
    end
  end

  defp validate_amount(_),
    do: {:error, "invalid amount format"}

  defp validate_withdraw_secret(secret)
       when is_binary(secret) and byte_size(secret) >= 6,
       do: {:ok, :valid}

  defp validate_withdraw_secret(_),
    do: {:error, "withdraw_secret must be at least 6 characters string"}

  defp validate_account_id(account_id) when is_binary(account_id) and byte_size(account_id) > 0 do
    case Ecto.UUID.cast(account_id) do
      {:ok, _uuid} -> {:ok, :valid}
      :error -> {:error, "invalid account_id"}
    end
  end

  defp validate_account_id(_), do: {:error, "invalid account_id"}
end
