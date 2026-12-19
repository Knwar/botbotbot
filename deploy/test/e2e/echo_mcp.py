# A tiny local MCP server (stdio) for integrations_live_test.dart
# (HERMES_MCP_COMMAND / HERMES_MCP_ARGS): the smoke adds, tests and removes it.
from mcp.server.mcpserver import MCPServer

server = MCPServer("e2e-echo")


@server.tool()
def echo(text: str) -> str:
    """Echo the text back."""
    return text


@server.tool()
def shout(text: str) -> str:
    """Echo the text in capitals."""
    return text.upper()


if __name__ == "__main__":
    server.run()
