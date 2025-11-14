defmodule BankApi.Repo.Migrations.CreateAccountTransactions do
  use Ecto.Migration

  def change do
    create table(:account_transactions, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :type, :string
      add :amount, :decimal
      add :metadata, :map
      add :account_id, references(:accounts, on_delete: :nothing, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:account_transactions, [:account_id])
  end
end
