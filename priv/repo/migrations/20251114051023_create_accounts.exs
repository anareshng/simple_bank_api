defmodule BankApi.Repo.Migrations.CreateAccounts do
  use Ecto.Migration

  def change do
    create table(:accounts, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :owner_name, :string
      add :balance, :decimal
      add :withdraw_secret_hash, :string
      add :closed, :boolean, default: false, null: false

      timestamps(type: :utc_datetime)
    end
  end
end
