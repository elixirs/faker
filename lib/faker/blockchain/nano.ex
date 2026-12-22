defmodule Faker.Blockchain.Nano do
  @moduledoc """
  Functions for generate Nano (XNO) addresses.
  """

  import Bitwise

  @alphabet ~c"13456789abcdefghijkmnopqrstuwxyz"

  @doc """
  Return a Nano (XNO) address: `nano_` followed by a random 32-byte public key
  and its 5-byte Blake2b checksum, both in Nano's base32 alphabet, so the
  address passes the checksum check a wallet or a validator runs.

  ## Examples

      iex> Faker.Blockchain.Nano.address()
      "nano_3opsjg6eisqnkufxbqmunk8iynjbzbxzk3sapbs8hh4uhkd6yesf3xu8yppq"
      iex> Faker.Blockchain.Nano.address()
      "nano_3khft1pemww3uuwxkao3atzrcn6cdw3zy85o3hsp9x7gy6m6wgyebas6dzs4"
      iex> Faker.Blockchain.Nano.address()
      "nano_38tw7d8dm8jtb8bttooqh5g4fuguhr84wkg6wrwgedh576surfb7d7awai6w"
      iex> Faker.Blockchain.Nano.address()
      "nano_3gt7kkit8y8w79un5qdi9uysbqbufn6hxckmo8mhq9qcescoapbk6j9a8z4w"
  """
  @spec address() :: binary
  def address do
    public_key = Faker.random_bytes(32)

    checksum =
      public_key
      |> blake2b(5)
      |> :binary.bin_to_list()
      |> Enum.reverse()
      |> :binary.list_to_bin()

    "nano_" <> encode(<<0::4, public_key::binary>>) <> encode(checksum)
  end

  defp encode(bits) do
    for <<chunk::5 <- bits>>, into: "", do: <<Enum.at(@alphabet, chunk)>>
  end

  # Blake2b (RFC 7693) with a short digest, unkeyed, for one message of at
  # most 128 bytes: Erlang's :crypto only offers the 64-byte digest, and a
  # short Blake2b digest is not a prefix of the long one.
  @mask 0xFFFFFFFFFFFFFFFF
  @iv {0x6A09E667F3BCC908, 0xBB67AE8584CAA73B, 0x3C6EF372FE94F82B, 0xA54FF53A5F1D36F1,
       0x510E527FADE682D1, 0x9B05688C2B3E6C1F, 0x1F83D9ABFB41BD6B, 0x5BE0CD19137E2179}
  @sigma [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3],
    [11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4],
    [7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8],
    [9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13],
    [2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9],
    [12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11],
    [13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10],
    [6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5],
    [10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0]
  ]

  defp blake2b(message, size) when byte_size(message) <= 128 do
    block = message <> :binary.copy(<<0>>, 128 - byte_size(message))
    m = List.to_tuple(for <<word::little-64 <- block>>, do: word)
    h = put_elem(@iv, 0, bxor(elem(@iv, 0), bxor(0x01010000, size)))

    v =
      Tuple.to_list(h) ++
        [
          elem(@iv, 0),
          elem(@iv, 1),
          elem(@iv, 2),
          elem(@iv, 3),
          bxor(elem(@iv, 4), byte_size(message)),
          elem(@iv, 5),
          bxor(elem(@iv, 6), @mask),
          elem(@iv, 7)
        ]

    v =
      Enum.reduce(0..11, List.to_tuple(v), fn round, v ->
        s = Enum.at(@sigma, rem(round, 10))
        x = fn i -> elem(m, Enum.at(s, i)) end

        v
        |> mix(0, 4, 8, 12, x.(0), x.(1))
        |> mix(1, 5, 9, 13, x.(2), x.(3))
        |> mix(2, 6, 10, 14, x.(4), x.(5))
        |> mix(3, 7, 11, 15, x.(6), x.(7))
        |> mix(0, 5, 10, 15, x.(8), x.(9))
        |> mix(1, 6, 11, 12, x.(10), x.(11))
        |> mix(2, 7, 8, 13, x.(12), x.(13))
        |> mix(3, 4, 9, 14, x.(14), x.(15))
      end)

    digest =
      for i <- 0..7, into: <<>> do
        <<bxor(bxor(elem(h, i), elem(v, i)), elem(v, i + 8))::little-64>>
      end

    binary_part(digest, 0, size)
  end

  defp mix(v, a, b, c, d, x, y) do
    va = elem(v, a) + elem(v, b) + x &&& @mask
    vd = rotr(bxor(elem(v, d), va), 32)
    vc = elem(v, c) + vd &&& @mask
    vb = rotr(bxor(elem(v, b), vc), 24)
    va = va + vb + y &&& @mask
    vd = rotr(bxor(vd, va), 16)
    vc = vc + vd &&& @mask
    vb = rotr(bxor(vb, vc), 63)

    v |> put_elem(a, va) |> put_elem(b, vb) |> put_elem(c, vc) |> put_elem(d, vd)
  end

  defp rotr(x, n), do: (x >>> n ||| x <<< (64 - n)) &&& @mask
end
