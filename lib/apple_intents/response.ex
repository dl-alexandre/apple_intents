defmodule AppleIntents.Response do
  @moduledoc """
  Structured responses returned to Apple / Siri.
  """

  alias AppleIntents.Error

  @type result :: map()

  @doc "Encode a successful handler result."
  @spec ok(result(), keyword()) :: map()
  def ok(result, opts \\ []) when is_map(result) or is_list(result) do
    body =
      result
      |> List.wrap()
      |> then(fn
        [single] when is_map(single) -> stringify_keys(single)
        list -> Map.new(list)
      end)

    %{
      "status" => "success",
      "result" => body,
      "metadata" => metadata(opts)
    }
  end

  @doc "Encode a handler or verification failure."
  @spec error(Error.t() | term(), keyword()) :: map()
  def error(reason, opts \\ [])

  def error(%Error{} = error, opts) do
    Error.to_response(error)
    |> Map.put("metadata", metadata(opts))
  end

  def error(reason, opts) do
    error(Error.from_reason(reason), opts)
  end

  @doc "Encode a dry-run preview response."
  @spec dry_run(map(), keyword()) :: map()
  def dry_run(preview, opts \\ []) when is_map(preview) do
    %{
      "status" => "dry_run",
      "preview" => stringify_keys(preview),
      "metadata" => metadata(opts)
    }
  end

  @doc "Encode an approval gate response."
  @spec approval_required(map(), keyword()) :: map()
  def approval_required(details, opts \\ []) when is_map(details) do
    %{
      "status" => "approval_required",
      "approval" => stringify_keys(details),
      "metadata" => metadata(opts)
    }
  end

  @doc "Encode a rejected approval callback."
  @spec rejected(map(), keyword()) :: map()
  def rejected(details, opts \\ []) when is_map(details) do
    %{
      "status" => "rejected",
      "approval" => stringify_keys(details),
      "metadata" => metadata(opts)
    }
  end

  defp stringify_keys(map) when is_map(map) do
    Map.new(map, fn
      {key, value} when is_atom(key) -> {Atom.to_string(key), stringify_keys(value)}
      {key, value} when is_map(value) -> {key, stringify_keys(value)}
      {key, value} -> {key, value}
    end)
  end

  defp stringify_keys(value), do: value

  defp metadata(opts) do
    opts
    |> Keyword.take([:request_id, :intent_id, :handler])
    |> Enum.into(%{}, fn
      {key, value} when is_atom(value) -> {Atom.to_string(key), Atom.to_string(value)}
      {key, value} -> {Atom.to_string(key), value}
    end)
  end
end
