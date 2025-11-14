defmodule BankApi.Banking.AccountTransaction do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "account_transactions" do
    field :type, :string
    field :amount, :decimal
    field :metadata, :map
    belongs_to :account, BankApi.Banking.Account

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(account_transaction, attrs) do
    account_transaction
    |> cast(attrs, [:type, :amount, :metadata])
    |> validate_required([:type, :amount])
  end
end
