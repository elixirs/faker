defmodule Faker.PersonTest do
  use ExUnit.Case, async: true

  doctest Faker.Person
  doctest Faker.Person.En
  doctest Faker.Person.Es
  doctest Faker.Person.Fr
  doctest Faker.Person.Hy
  doctest Faker.Person.It
  doctest Faker.Person.PtBr

  test "Italian first names include the exact spelling of Sergio" do
    source = File.read!("lib/faker/person/it.ex")

    {_, matches} =
      Macro.prewalk(Code.string_to_quoted!(source), [], fn
        value, acc when is_binary(value) ->
          {value, if(String.starts_with?(value, "Sergio"), do: [value | acc], else: acc)}

        node, acc ->
          {node, acc}
      end)

    assert matches == ["Sergio"]
  end
end
