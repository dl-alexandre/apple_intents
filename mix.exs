defmodule AppleIntents.MixProject do
  use Mix.Project

  @version "0.1.2"
  @source_url "https://github.com/dl-alexandre/apple_intents"

  def project do
    [
      app: :apple_intents,
      version: @version,
      elixir: "~> 1.19",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      docs: docs(),
      source_url: @source_url
    ]
  end

  def application do
    [
      extra_applications: [:logger, :crypto, :public_key]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:ecto, ">= 3.14.3 and < 4.0.0"},
      {:jason, "~> 1.4"},
      {:jose, ">= 1.11.13 and < 2.0.0"},
      {:plug, ">= 1.20.4 and < 2.0.0"},
      {:req, ">= 0.6.1 and < 1.0.0"},
      {:x509, "~> 0.9"},
      # Keep host lockfiles from retaining affected versions through Req, Ecto and Plug.
      {:mint, "~> 1.12", runtime: false},
      {:hpax, ">= 1.1.1 and < 2.0.0", runtime: false},
      {:decimal, ">= 3.1.2 and < 4.0.0", runtime: false},
      {:plug_crypto, ">= 2.2.1 and < 3.0.0", runtime: false},
      {:bypass, "~> 2.1", only: :test},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false},
      {:plug_cowboy, ">= 2.8.1 and < 3.0.0", only: :test},
      {:stream_data, "~> 1.1", only: :test}
    ]
  end

  defp description do
    "Server-side App Intents fulfillment — JWS verification, typed handlers, orchestration"
  end

  defp package do
    [
      name: "apple_intents",
      files: ~w(lib priv mix.exs README.md LICENSE CHANGELOG.md),
      licenses: ["MIT"],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      extras: ["README.md", "CHANGELOG.md"],
      source_ref: "v#{@version}",
      groups_for_modules: [
        Core: [
          AppleIntents.Fulfillment,
          AppleIntents.Intent,
          AppleIntents.Delegated,
          AppleIntents.Approval,
          AppleIntents.Plug,
          AppleIntents.ApprovalPlug,
          AppleIntents.Response,
          AppleIntents.Orchestration,
          AppleIntents.Orchestrator
        ],
        Security: [AppleIntents.JWS, AppleIntents.PublicKeys],
        Types: [AppleIntents.Payload, AppleIntents.Context, AppleIntents.Schema],
        Privacy: [AppleIntents.Privacy],
        HTTP: [AppleIntents.HTTP],
        Config: [AppleIntents.Config],
        Errors: [AppleIntents.Error]
      ]
    ]
  end
end
