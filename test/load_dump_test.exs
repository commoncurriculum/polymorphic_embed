defmodule PolymorphicEmbed.LoadDumpTest do
  use ExUnit.Case, async: true

  defmodule Status do
    use Ecto.Type
    def type, do: :string
    def cast("on"), do: {:ok, :cast}
    def load("on"), do: {:ok, :loaded}
    def dump(:loaded), do: {:ok, "on"}
    def embed_as(_format), do: :self
  end

  defmodule Light do
    use Ecto.Schema

    @primary_key false
    embedded_schema do
      field(:status, Status)
      field(:name, :string)
    end
  end

  defmodule Holder do
    use Ecto.Schema
    import PolymorphicEmbed

    embedded_schema do
      polymorphic_embeds_one(:thing, types: [light: Light], on_replace: :update)
      polymorphic_embeds_many(:things, types: [light: Light], on_replace: :delete)
      embeds_one(:light, Light)
    end
  end

  test "loads each field through the adapter's loader, like embeds_one" do
    data = %{"__type__" => "light", "status" => "on", "name" => "porch"}

    assert {:ok, native} = Ecto.Type.load(Holder.__schema__(:type, :light), data)
    assert native == %Light{status: :loaded, name: "porch"}
    assert Ecto.Type.load(Holder.__schema__(:type, :thing), data) == {:ok, native}
    assert Ecto.Type.load(Holder.__schema__(:type, :things), [data]) == {:ok, [native]}
  end

  test "dumps each field through the adapter's dumper, with string keys at every depth" do
    light = %Light{status: :loaded, name: "porch"}

    assert Ecto.Type.dump(Holder.__schema__(:type, :thing), light) ==
             {:ok, %{"__type__" => :light, "status" => "on", "name" => "porch"}}

    assert Ecto.Type.dump(Holder.__schema__(:type, :things), [light]) ==
             {:ok, [%{"__type__" => :light, "status" => "on", "name" => "porch"}]}
  end
end
