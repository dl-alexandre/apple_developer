defmodule AppleDeveloper.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [AppleDeveloper.TokenCache]
    Supervisor.start_link(children, strategy: :one_for_one, name: AppleDeveloper.Supervisor)
  end
end
