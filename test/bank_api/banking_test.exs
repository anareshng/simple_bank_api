defmodule BankApi.BankingTest do
  use BankApi.DataCase

  alias BankApi.Banking
  alias BankApi.Repo
  alias BankApi.Banking.{Account, AccountTransaction}
  import Ecto.Query
  import BankApi.BankingFixtures

  describe "open_account/3 and get_balance/1" do
    test "opens account and creates open transaction; get_balance returns balance" do
      {:ok, account} =
        Banking.open_account("Alice", "100.00", "secret123")

      assert account.owner_name == "Alice"
      assert Decimal.eq?(account.balance, Decimal.new("100.00"))
      refute account.closed

      tx =
        Repo.one(
          from t in AccountTransaction,
            where: t.account_id == ^account.id and t.type == "open"
        )

      assert tx != nil
      assert Decimal.eq?(tx.amount, Decimal.new("100.00"))
      assert tx.metadata["owner"] == "Alice"

      assert Banking.get_balance(account.id) == {:ok, Decimal.new("100.00")}
    end

    test "open_account creates account with zero balance when initial amount is 0" do
      {:error, "amount must be a positive number"} =
        Banking.open_account("Zero", "0.00", "nopassword")
    end

    test "open_account with negative initial amount" do
      {:error, "amount must be a positive number"} =
        Banking.open_account("Negative", "-50.00", "negpass")
    end

    test "open_account with non-numeric initial amount returns error" do
      {:error, "amount must be a positive number"} =
        Banking.open_account("Invalid", "notanumber", "badpass")
    end

    test "open_account trims owner name" do
      {:ok, account} = Banking.open_account("  Trimmed Name  ", "10.00", "trimsecret")
      assert account.owner_name == "Trimmed Name"
    end

    test "open_account with empty owner name" do
      {:error, "owner_name must be a non-empty string"} =
        Banking.open_account("", "10.00", "emptyname")
    end

    test "open_account with integer initial amount" do
      {:ok, account} = Banking.open_account("Integer Initial", 150, "intpass")
      assert Decimal.eq?(account.balance, Decimal.new("150"))
    end

    test "open_account with integer secret" do
      {:error, "withdraw_secret must be at least 6 characters string"} =
        Banking.open_account("Int Secret", "20.00", 123_456)
    end

    test "get_balance returns error for missing account" do
      assert Banking.get_balance(-9999) == {:error, "invalid account_id"}
    end
  end

  describe "deposit/2" do
    test "deposits money and records transaction" do
      account_details = %{owner_name: "Bob", balance: "50.00", withdraw_secret: "s3cr3t"}
      account = account_fixture(account_details)
      assert {:ok, new_balance} = Banking.deposit(account.id, "25.00")
      assert Decimal.eq?(new_balance, Decimal.new("75.00"))

      tx =
        Repo.one(
          from t in AccountTransaction,
            where: t.account_id == ^account.id and t.type == "deposit"
        )

      assert tx != nil
      assert Decimal.eq?(tx.amount, Decimal.new("25.00"))
    end

    test "deposit returns account_not_found for missing account" do
      assert Banking.deposit(-9999, "10.00") == {:error, "invalid account_id"}
    end

    test "deposit with invalid amount format" do
      account = account_fixture()

      assert Banking.deposit(account.id, "invalid") ==
               {:error, "amount must be a positive number"}
    end

    test "deposit with negative amount" do
      account = account_fixture()
      assert Banking.deposit(account.id, "-5.00") == {:error, "amount must be a positive number"}
    end

    test "deposit with invalid account_id" do
      assert Banking.deposit("invalid_id", "10.00") == {:error, "invalid account_id"}
    end

    test "deposit with non existing account_id" do
      assert Banking.deposit("8c2509b2-77aa-49a4-a2da-c5dcfcfbd8d2", "10.00") ==
               {:error, :account_not_found}
    end

    test "deposit returns account_closed when account is closed" do
      {:ok, account} = Banking.open_account("Carol", "10.00", "pwsecret")
      assert {:ok, :closed} = Banking.close_account(account.id)
      assert Banking.deposit(account.id, "1.00") == {:error, :account_closed}
    end
  end

  describe "withdraw/4" do
    test "withdraws with valid secret and records transaction" do
      account_details = %{owner_name: "Dave", balance: "200.00", withdraw_secret: "topsecret"}
      account = account_fixture(account_details)
      assert {:ok, new_balance} = Banking.withdraw(account.id, "50.00", "topsecret")
      assert Decimal.eq?(new_balance, Decimal.new("150.00"))

      tx =
        Repo.one(
          from t in AccountTransaction,
            where: t.account_id == ^account.id and t.type == "withdraw",
            order_by: [desc: t.inserted_at]
        )

      assert tx != nil
      assert Decimal.eq?(tx.amount, Decimal.new("50.00"))
    end

    test "withdraw returns account_not_found for missing account" do
      assert Banking.withdraw(-9999, "1.00", "x") == {:error, "invalid account_id"}
    end

    test "withdraw returns invalid_secret for wrong secret" do
      account = account_fixture()
      assert Banking.withdraw(account.id, "5.00", "wrongSecret") == {:error, :invalid_secret}
    end

    test "withdraw returns insufficient_funds when balance too low" do
      {:ok, account} = Banking.open_account("Frank", "5.00", "pinNumber")
      assert Banking.withdraw(account.id, "10.00", "pinNumber") == {:error, :insufficient_funds}
    end

    test "withdraw returns account_closed when account is closed" do
      {:ok, account} = Banking.open_account("Gina", "20.00", "closepw")
      assert {:ok, :closed} = Banking.close_account(account.id)
      assert Banking.withdraw(account.id, "1.00", "closepw") == {:error, :account_closed}
    end
  end

  describe "close_account/1" do
    test "closes an open account and records close transaction" do
      account = account_fixture()
      assert Banking.close_account(account.id) == {:ok, :closed}

      acc = Repo.get(Account, account.id)
      assert acc.closed

      tx =
        Repo.one(
          from t in AccountTransaction,
            where: t.account_id == ^account.id and t.type == "close"
        )

      assert tx != nil
    end

    test "close_account returns account_not_found for missing account" do
      assert Banking.close_account("8c2509b2-77aa-49a4-a2da-c5dcfcfbd8d2") ==
               {:error, :account_not_found}
    end

    test "close_account returns already_closed if called twice" do
      account = account_fixture()
      assert Banking.close_account(account.id) == {:ok, :closed}
      assert Banking.close_account(account.id) == {:error, :already_closed}
    end
  end
end
