defmodule AppleIntents.Delegated do
  @moduledoc """
  First-class delegation for intent handlers.

  Compose with `AppleIntents.Intent` to set `delegated_task/0` and
  `require_approval?/0` without boilerplate:

      defmodule MyApp.PhotoIntent do
        use AppleIntents.Intent, intent: "OrganizePhotos"
        use AppleIntents.Delegated, task: "organize_photos", require_approval: true
      end

  When `delegated_task/0` is non-nil, `AppleIntents.Router` routes work through
  `AppleIntents.Orchestration` instead of calling `handle/2`.
  """

  defmacro __using__(opts) do
    task = Keyword.fetch!(opts, :task)
    require_approval = Keyword.get(opts, :require_approval, false)

    quote do
      def delegated_task, do: unquote(task)
      def require_approval?, do: unquote(require_approval)
    end
  end
end
