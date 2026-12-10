#!/usr/bin/env bash
# Starts Sculta's MCP server, the program that lets Claude Code build and inspect
# models directly (tools: eval, inspect, tx, export). Claude Code starts this itself;
# you do not normally run it by hand.
#
# It finds and installs Sculta exactly like tools/sculta.sh does. The server talks to
# its client over standard input and output, so this script prints nothing of its own
# there: setup messages go to the error stream.
#
# The first start on a new machine may have to build Sculta (about 2 minutes). Run
# tools/setup_sculta.sh or tools/build_assets.sh once beforehand to avoid that wait.
SCULTA_PROGRAM=sculta-mcp exec bash "$(dirname "${BASH_SOURCE[0]}")/sculta.sh" "$@"
