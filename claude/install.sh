#!/bin/bash
# Claude Code user-level setup: settings, plugins, rules.
set -u
cd "$(dirname "$0")"
export PATH="$HOME/.local/bin:$PATH"
command -v claude >/dev/null || curl -fsSL https://claude.ai/install.sh | bash
mkdir -p ~/.claude
[ -f ~/.claude/settings.json ] && cp ~/.claude/settings.json ~/.claude/settings.json.bak
cp settings.json ~/.claude/
# skills: claude.ai skills sync by themselves after /login

for m in anthropics/claude-plugins-official https://github.com/affaan-m/ECC.git \
  DietrichGebert/ponytail JuliusBrussee/caveman pbakaus/impeccable warpdotdev/claude-code-warp; do
  claude plugin marketplace add "$m"
done
for p in {frontend-design,superpowers,code-review,context7,github,playwright,ralph-loop}@claude-plugins-official \
  ecc@ecc ponytail@ponytail caveman@caveman impeccable@impeccable warp@claude-code-warp; do
  claude plugin install "$p" || echo "FAILED: $p"
done
# language rules, copied from the ECC marketplace cloned above
mkdir -p ~/.claude/rules/ecc
for l in python typescript vue; do cp -R ~/.claude/plugins/marketplaces/ecc/rules/$l ~/.claude/rules/ecc/; done
echo "Done. Run 'claude' and /login."
