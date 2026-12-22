defmodule Faker.Blockchain.NanoTest do
  use ExUnit.Case, async: true

  import Faker.Blockchain.Nano

  doctest Faker.Blockchain.Nano

  @iterations 1000

  test "address/0 has the Nano account shape" do
    Stream.repeatedly(&address/0)
    |> Enum.take(@iterations)
    |> Enum.each(fn generated ->
      assert generated =~ ~r/\Anano_[13][13456789abcdefghijkmnopqrstuwxyz]{59}\z/
    end)
  end
end
