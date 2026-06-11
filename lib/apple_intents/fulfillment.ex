defmodule AppleIntents.Fulfillment do
  @moduledoc """
  Main entry point for App Intents server-side fulfillment.
  """

  alias AppleIntents.Approval
  alias AppleIntents.Context
  alias AppleIntents.Error
  alias AppleIntents.JWS
  alias AppleIntents.Orchestration
  alias AppleIntents.Payload
  alias AppleIntents.Response
  alias AppleIntents.Router

  @type router :: %{String.t() => module()} | module()

  @spec verify_and_handle(String.t(), router(), keyword()) :: {:ok, map()} | {:error, Error.t()}
  def verify_and_handle(raw_body, router, opts \\ []) do
    with {:ok, compact} <- JWS.extract_compact(raw_body),
         {:ok, claims} <- JWS.verify(compact, opts),
         {:ok, payload} <- Payload.from_claims(claims),
         context <- Context.build(payload, opts),
         {:ok, response} <-
           Router.dispatch(payload.intent_id, payload.parameters, context, router, opts) do
      {:ok, response}
    else
      {:error, %Error{} = error} -> {:error, error}
      {:error, reason} -> {:error, Error.from_reason(reason)}
    end
  end

  @spec verify_only(String.t(), keyword()) :: {:ok, Payload.t()} | {:error, Error.t()}
  def verify_only(raw_body, opts \\ []) do
    with {:ok, compact} <- JWS.extract_compact(raw_body),
         {:ok, claims} <- JWS.verify(compact, opts),
         {:ok, payload} <- Payload.from_claims(claims) do
      {:ok, payload}
    else
      {:error, %Error{} = error} -> {:error, error}
      {:error, reason} -> {:error, Error.from_reason(reason)}
    end
  end

  @doc """
  Resume a delegated intent after human approval.

  Expects webhook params with `intent_id`, `request_id`, `approved`, and
  optional `parameters` (from the original `approval_required` response).
  """
  @spec approve(map(), router(), keyword()) :: {:ok, map()} | {:error, Error.t()}
  def approve(params, router, opts \\ []) when is_map(params) do
    with {:ok, approval} <- Approval.parse(params),
         {:ok, handler} <- Router.lookup(router, approval.intent_id) do
      dispatch_approval(handler, approval, router, opts)
    else
      {:error, %Error{} = error} -> {:error, error}
      {:error, reason} -> {:error, Error.from_reason(reason)}
    end
  end

  @spec encode_response({:ok, map()} | {:error, Error.t()}) :: map()
  def encode_response({:ok, response}) when is_map(response), do: response

  def encode_response({:error, %Error{} = error}) do
    Response.error(error)
  end

  def encode_response({:error, reason}) do
    Response.error(reason)
  end

  defp dispatch_approval(handler, %{approved: false} = approval, _router, opts) do
    {:ok,
     Response.rejected(
       %{
         "intent_id" => approval.intent_id,
         "request_id" => approval.request_id,
         "parameters" => approval.parameters
       },
       approval_metadata(approval, handler, opts)
     )}
  end

  defp dispatch_approval(handler, %{approved: true} = approval, router, opts) do
    payload = approval_payload(approval)
    context = Context.build(payload, Keyword.merge(opts, approved: true))

    orchestrator_opts =
      opts
      |> Keyword.put_new(:orchestrator, orchestrator_module(router))
      |> Keyword.put(:require_approval, require_approval?(handler))

    Orchestration.run_from_handler(handler, approval.parameters, context, orchestrator_opts)
  end

  defp approval_payload(%{intent_id: intent_id, request_id: request_id, parameters: parameters}) do
    %Payload{
      intent_id: intent_id,
      request_id: request_id,
      parameters: parameters,
      raw: %{
        "intentId" => intent_id,
        "requestId" => request_id,
        "parameters" => parameters
      }
    }
  end

  defp approval_metadata(approval, handler, opts) do
    [
      request_id: approval.request_id,
      intent_id: approval.intent_id,
      handler: handler
    ] ++ opts
  end

  defp orchestrator_module(router) when is_atom(router) do
    if function_exported?(router, :orchestrator, 0), do: router.orchestrator(), else: nil
  end

  defp orchestrator_module(_), do: nil

  defp require_approval?(handler) do
    if function_exported?(handler, :require_approval?, 0),
      do: handler.require_approval?(),
      else: false
  end
end
