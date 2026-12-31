# Instructions for coding agents, in every project. Links to the clone that the
# laptop_agents role makes, so a `git pull` there takes effect at once.
{ config, ... }:
let
  agents = "${config.home.homeDirectory}/projets/ed8/agents";
  link = path: { source = config.lib.file.mkOutOfStoreSymlink "${agents}/${path}"; };
in
{
  # AGENTS.md refers to ./instructions, so each agent needs both.
  home.file = {
    ".claude/CLAUDE.md" = link "AGENTS.md";
    ".claude/instructions" = link "instructions";
    ".copilot/copilot-instructions.md" = link "AGENTS.md";
    ".copilot/instructions" = link "instructions";
  };
}
