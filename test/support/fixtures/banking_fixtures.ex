defmodule BankApi.BankingFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `BankApi.Banking` context.
  """

  @doc """
  Generate a account.
  """
  def account_fixture(attrs \\ %{}) do
    owner = Map.get(attrs, :owner_name, "test owner")
    balance = Map.get(attrs, :balance, "100.0")
    withdraw_secret = Map.get(attrs, :withdraw_secret, "secret")
    {:ok, account} = BankApi.Banking.open_account(owner, balance, withdraw_secret)

    account
  end
end
