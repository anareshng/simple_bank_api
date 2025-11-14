defmodule BankApi.Banking.Account do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "accounts" do
    field :owner_name, :string
    field :balance, :decimal
    field :withdraw_secret_hash, :string
    field :closed, :boolean, default: false

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(account, attrs) do
    account
    |> cast(attrs, [:owner_name, :balance, :withdraw_secret_hash, :closed])
    |> validate_required([:owner_name, :balance, :withdraw_secret_hash, :closed])
    |> validate_number(:balance, greater_than_or_equal_to: 0)
  end
end
