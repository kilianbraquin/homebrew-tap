class Hopla < Formula
  desc "Personal task tracker driven by coding agents through an MCP server"
  homepage "https://github.com/kilianbraquin/hopla"
  url "https://github.com/kilianbraquin/hopla/releases/download/v1.10.0/hopla-1.10.0.tar.gz"
  sha256 "8d42ddf3e433bdab3d0645ea96bee81675d642f4391157458217b6f407cc2fb7"
  license "MIT"

  depends_on :macos
  depends_on "node"

  def install
    libexec.install Dir["*"]

    # The backend runs as TypeScript sources, which Node refuses under node_modules: it is
    # started from libexec, not installed as a package.
    (bin/"hopla").write <<~SH
      #!/bin/sh
      export HOPLA_PORT="${HOPLA_PORT:-2282}"
      export HOPLA_DATABASE_PATH="${HOPLA_DATABASE_PATH:-$HOME/Library/Application Support/Hopla/hopla.db}"
      export HOPLA_BACKUP_FOLDER="${HOPLA_BACKUP_FOLDER:-$HOME/Library/Application Support/Hopla/backups}"
      exec "#{formula_opt_bin("node")}/node" "#{libexec}/packages/backend/src/index.ts" "$@"
    SH
  end

  def caveats
    <<~EOS
      Start the service, which serves Hopla on http://127.0.0.1:2282:
        brew services start hopla

      Open it in a browser:
        hopla open

      Declare its MCP server to Claude Code:
        claude mcp add --transport http --scope user hopla http://127.0.0.1:2282/mcp

      The GitHub integration needs the gh CLI, signed in, in the PATH of your login shell.

      The database is ~/Library/Application Support/Hopla/hopla.db.
      Logs are located at #{var}/log/hopla.log and #{var}/log/hopla.err.log.
    EOS
  end

  service do
    run opt_bin/"hopla"
    keep_alive true
    # The GitHub integration looks for the gh CLI in the PATH of the service before the one of
    # the login shell.
    environment_variables PATH: std_service_path_env
    log_path var/"log/hopla.log"
    error_log_path var/"log/hopla.err.log"
  end

  test do
    port = free_port
    environment = {
      "HOPLA_PORT"          => port.to_s,
      "HOPLA_DATABASE_PATH" => (testpath/"hopla.db").to_s,
      "HOPLA_BACKUP_FOLDER" => (testpath/"backups").to_s,
    }
    pid = spawn(environment, bin/"hopla")
    health_address = "http://127.0.0.1:#{port}/health"
    health = shell_output("curl --silent --retry 10 --retry-connrefused --retry-delay 1 #{health_address}")
    assert_match version.to_s, health
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
